-- Funciones RPC (equivalente a Stored Procedures en SQL Server)

-- sp_create_batch
CREATE OR REPLACE FUNCTION public.sp_create_batch(
    p_batch_number TEXT,
    p_total_windows INT,
    p_created_by UUID DEFAULT NULL
)
RETURNS INT
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_id INT;
BEGIN
    IF EXISTS (SELECT 1 FROM public.batches WHERE batch_number = p_batch_number) THEN
        RAISE EXCEPTION 'El número de lote ya existe.';
    END IF;

    INSERT INTO public.batches (batch_number, total_windows, status, created_by)
    VALUES (p_batch_number, p_total_windows, 'Pending', p_created_by)
    RETURNING id INTO v_id;

    INSERT INTO public.audit_log (user_id, entity_type, entity_id, action, details)
    VALUES (p_created_by, 'Batch', v_id::TEXT, 'CREATE',
            'Lote ' || p_batch_number || ' creado con ' || p_total_windows || ' ventanas');

    RETURN v_id;
END;
$$;

-- sp_generate_windows
CREATE OR REPLACE FUNCTION public.sp_generate_windows(p_batch_id INT)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_total INT;
    v_batch_number TEXT;
    i INT := 1;
    v_window_id UUID;
    v_qr TEXT;
BEGIN
    SELECT total_windows, batch_number INTO v_total, v_batch_number
    FROM public.batches WHERE id = p_batch_id FOR UPDATE;

    IF v_total IS NULL THEN
        RAISE EXCEPTION 'Lote no encontrado.';
    END IF;

    IF EXISTS (SELECT 1 FROM public.windows WHERE batch_id = p_batch_id) THEN
        RAISE EXCEPTION 'Las ventanas ya fueron generadas para este lote.';
    END IF;

    WHILE i <= v_total LOOP
        v_window_id := gen_random_uuid();
        v_qr := 'GF-' || v_batch_number || '-' || LPAD(i::TEXT, 4, '0') || '-' || LEFT(v_window_id::TEXT, 8);
        INSERT INTO public.windows (id, batch_id, status, qr_code_text)
        VALUES (v_window_id, p_batch_id, 'Pending', v_qr);
        i := i + 1;
    END LOOP;

    UPDATE public.batches SET status = 'InProgress' WHERE id = p_batch_id;
END;
$$;

-- sp_move_window_to_station
CREATE OR REPLACE FUNCTION public.sp_move_window_to_station(
    p_window_id UUID,
    p_target_station_id INT,
    p_operator_id UUID,
    p_comments TEXT DEFAULT NULL
)
RETURNS TABLE(return_code INT, message TEXT)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_current_station_id INT;
    v_status TEXT;
    v_batch_id INT;
    v_target_order INT;
    v_current_order INT := 0;
    v_completed_count INT;
    v_total_count INT;
BEGIN
    SELECT current_station_id, status, batch_id
    INTO v_current_station_id, v_status, v_batch_id
    FROM public.windows WHERE id = p_window_id FOR UPDATE;

    IF v_status IS NULL THEN
        return_code := 1; message := 'Ventana no encontrada.'; RETURN NEXT; RETURN;
    END IF;

    IF v_status = 'Completed' THEN
        return_code := 3; message := 'La ventana ya completó el proceso.'; RETURN NEXT; RETURN;
    END IF;

    SELECT sequence_order INTO v_target_order
    FROM public.stations WHERE id = p_target_station_id AND is_active = TRUE;

    IF v_target_order IS NULL THEN
        return_code := 2; message := 'Estación destino inválida.'; RETURN NEXT; RETURN;
    END IF;

    IF v_current_station_id IS NOT NULL THEN
        SELECT sequence_order INTO v_current_order FROM public.stations WHERE id = v_current_station_id;
    END IF;

    IF (v_current_station_id IS NULL AND v_target_order <> 1)
       OR (v_current_station_id IS NOT NULL AND v_target_order <> v_current_order + 1) THEN
        return_code := 2;
        message := 'Violación de secuencia: no puede avanzar sin completar la estación anterior.';
        RETURN NEXT; RETURN;
    END IF;

    UPDATE public.windows SET
        current_station_id = p_target_station_id,
        status = CASE WHEN v_target_order = 4 THEN 'Completed' ELSE 'InProcess' END,
        completed_at = CASE WHEN v_target_order = 4 THEN NOW() ELSE NULL END
    WHERE id = p_window_id;

    INSERT INTO public.window_traceability (window_id, from_station_id, to_station_id, operator_id, action, comments)
    VALUES (p_window_id, v_current_station_id, p_target_station_id, p_operator_id, 'MOVE', p_comments);

    SELECT COUNT(*) INTO v_completed_count FROM public.windows
    WHERE batch_id = v_batch_id AND status = 'Completed';
    SELECT total_windows INTO v_total_count FROM public.batches WHERE id = v_batch_id;

    IF v_completed_count = v_total_count THEN
        UPDATE public.batches SET status = 'Completed', completed_at = NOW() WHERE id = v_batch_id;
    ELSE
        UPDATE public.batches SET status = 'InProgress' WHERE id = v_batch_id AND status <> 'Completed';
    END IF;

    return_code := 0; message := 'OK'; RETURN NEXT;
END;
$$;

-- sp_get_batch_progress
CREATE OR REPLACE FUNCTION public.sp_get_batch_progress(p_batch_id INT)
RETURNS TABLE(
    id INT, batch_number TEXT, total_windows INT, status TEXT, created_at TIMESTAMPTZ,
    completed_windows BIGINT, in_process_windows BIGINT, pending_windows BIGINT,
    progress_percent NUMERIC
)
LANGUAGE sql STABLE
AS $$
    SELECT b.id, b.batch_number, b.total_windows, b.status, b.created_at,
           COUNT(*) FILTER (WHERE w.status = 'Completed'),
           COUNT(*) FILTER (WHERE w.status = 'InProcess'),
           COUNT(*) FILTER (WHERE w.status = 'Pending'),
           ROUND(100.0 * COUNT(*) FILTER (WHERE w.status = 'Completed') / NULLIF(b.total_windows, 0), 2)
    FROM public.batches b
    LEFT JOIN public.windows w ON w.batch_id = b.id
    WHERE b.id = p_batch_id
    GROUP BY b.id, b.batch_number, b.total_windows, b.status, b.created_at;
$$;

-- sp_get_dashboard_metrics (JSON simplificado para Supabase client)
CREATE OR REPLACE FUNCTION public.sp_get_dashboard_metrics()
RETURNS JSON
LANGUAGE sql STABLE
AS $$
    SELECT json_build_object(
        'summary', (
            SELECT json_build_object(
                'active_batches', (SELECT COUNT(*) FROM public.batches WHERE status = 'InProgress'),
                'completed_batches_today', (SELECT COUNT(*) FROM public.batches
                    WHERE status = 'Completed' AND completed_at::DATE = CURRENT_DATE),
                'windows_in_process', (SELECT COUNT(*) FROM public.windows WHERE status = 'InProcess'),
                'windows_completed', (SELECT COUNT(*) FROM public.windows WHERE status = 'Completed'),
                'delayed_windows', (SELECT COUNT(*) FROM public.windows
                    WHERE status IN ('Pending','InProcess') AND created_at < NOW() - INTERVAL '24 hours')
            )
        ),
        'stations', (
            SELECT COALESCE(json_agg(json_build_object(
                'station_id', s.id, 'station_name', s.name,
                'sequence_order', s.sequence_order,
                'window_count', COUNT(w.id)
            ) ORDER BY s.sequence_order), '[]'::json)
            FROM public.stations s
            LEFT JOIN public.windows w ON w.current_station_id = s.id AND w.status = 'InProcess'
            GROUP BY s.id, s.name, s.sequence_order
        ),
        'bottleneck', (
            SELECT json_build_object('bottleneck_station', sub.name, 'window_count', sub.cnt)
            FROM (
                SELECT s.name, COUNT(w.id) AS cnt
                FROM public.stations s
                LEFT JOIN public.windows w ON w.current_station_id = s.id AND w.status = 'InProcess'
                GROUP BY s.id, s.name
                ORDER BY cnt DESC LIMIT 1
            ) sub
        ),
        'active_batches', (
            SELECT COALESCE(json_agg(json_build_object(
                'id', b.id, 'batch_number', b.batch_number, 'total_windows', b.total_windows,
                'status', b.status,
                'completed_windows', COUNT(*) FILTER (WHERE w.status = 'Completed'),
                'progress_percent', ROUND(100.0 * COUNT(*) FILTER (WHERE w.status = 'Completed') / NULLIF(b.total_windows,0), 2)
            )), '[]'::json)
            FROM public.batches b
            LEFT JOIN public.windows w ON w.batch_id = b.id
            WHERE b.status IN ('Pending', 'InProgress')
            GROUP BY b.id, b.batch_number, b.total_windows, b.status
        )
    );
$$;

-- sp_resumen_cartera_clientes (optimizado)
CREATE OR REPLACE FUNCTION public.sp_resumen_cartera_clientes()
RETURNS TABLE(
    cliente_id INT, total_facturas BIGINT, facturas_vencidas BIGINT, porcentaje_mora NUMERIC
)
LANGUAGE sql STABLE
AS $$
    WITH ultimo_estado AS (
        SELECT factura_id, estado,
               ROW_NUMBER() OVER (PARTITION BY factura_id ORDER BY fecha_movimiento DESC) AS rn
        FROM public.historial_factura
    ),
    facturas_con_estado AS (
        SELECT f.id, f.cliente_id,
               CASE WHEN ue.estado = 'VENCIDA' THEN 1 ELSE 0 END AS es_vencida
        FROM public.factura f
        LEFT JOIN ultimo_estado ue ON ue.factura_id = f.id AND ue.rn = 1
    )
    SELECT c.id, COUNT(f.id), COALESCE(SUM(f.es_vencida), 0),
           CASE WHEN COUNT(f.id) = 0 THEN 0
                ELSE ROUND(100.0 * SUM(f.es_vencida) / COUNT(f.id), 2) END
    FROM public.cliente c
    LEFT JOIN facturas_con_estado f ON f.cliente_id = c.id
    GROUP BY c.id ORDER BY c.id;
$$;

-- Permisos para API con service_role / authenticated
GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;
GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO service_role;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO service_role, authenticated;
