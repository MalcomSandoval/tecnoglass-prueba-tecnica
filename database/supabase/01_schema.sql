-- GlassFlow MES — Esquema PostgreSQL para Supabase
-- Ejecutar en: Supabase Dashboard → SQL Editor

-- Roles de aplicación (metadata; el login es Supabase Auth)
CREATE TABLE IF NOT EXISTS public.roles (
    id          SERIAL PRIMARY KEY,
    name        TEXT NOT NULL UNIQUE,
    description TEXT
);

CREATE TABLE IF NOT EXISTS public.stations (
    id              SERIAL PRIMARY KEY,
    name            TEXT NOT NULL UNIQUE,
    sequence_order  INT NOT NULL UNIQUE CHECK (sequence_order BETWEEN 1 AND 4),
    is_active       BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS public.batches (
    id              SERIAL PRIMARY KEY,
    batch_number    TEXT NOT NULL UNIQUE,
    total_windows   INT NOT NULL CHECK (total_windows > 0 AND total_windows <= 10000),
    status          TEXT NOT NULL DEFAULT 'Pending'
                    CHECK (status IN ('Pending', 'InProgress', 'Completed', 'Cancelled')),
    created_by      UUID REFERENCES auth.users(id),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at    TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS public.windows (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    batch_id            INT NOT NULL REFERENCES public.batches(id) ON DELETE CASCADE,
    current_station_id  INT REFERENCES public.stations(id),
    status              TEXT NOT NULL DEFAULT 'Pending'
                        CHECK (status IN ('Pending', 'InProcess', 'Completed', 'Rejected')),
    qr_code_text        TEXT NOT NULL UNIQUE,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at        TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS public.window_traceability (
    id               BIGSERIAL PRIMARY KEY,
    window_id        UUID NOT NULL REFERENCES public.windows(id) ON DELETE CASCADE,
    from_station_id  INT REFERENCES public.stations(id),
    to_station_id    INT NOT NULL REFERENCES public.stations(id),
    operator_id      UUID REFERENCES auth.users(id),
    action           TEXT NOT NULL DEFAULT 'MOVE',
    moved_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    comments         TEXT
);

CREATE TABLE IF NOT EXISTS public.audit_log (
    id          BIGSERIAL PRIMARY KEY,
    user_id     UUID REFERENCES auth.users(id),
    entity_type TEXT NOT NULL,
    entity_id   TEXT,
    action      TEXT NOT NULL,
    station_id  INT REFERENCES public.stations(id),
    details     TEXT,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_batches_status ON public.batches(status);
CREATE INDEX IF NOT EXISTS idx_windows_batch_id ON public.windows(batch_id);
CREATE INDEX IF NOT EXISTS idx_windows_qr ON public.windows(qr_code_text);
CREATE INDEX IF NOT EXISTS idx_trace_window ON public.window_traceability(window_id, moved_at DESC);

-- Módulo financiero (optimización SQL)
CREATE TABLE IF NOT EXISTS public.cliente (
    id     SERIAL PRIMARY KEY,
    nombre TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS public.factura (
    id            SERIAL PRIMARY KEY,
    cliente_id    INT NOT NULL REFERENCES public.cliente(id),
    numero        TEXT NOT NULL,
    monto         DECIMAL(18,2) NOT NULL,
    fecha_emision DATE NOT NULL
);

CREATE TABLE IF NOT EXISTS public.historial_factura (
    id               BIGSERIAL PRIMARY KEY,
    factura_id       INT NOT NULL REFERENCES public.factura(id),
    estado           TEXT NOT NULL,
    fecha_movimiento TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_historial_factura ON public.historial_factura(factura_id, fecha_movimiento DESC);
