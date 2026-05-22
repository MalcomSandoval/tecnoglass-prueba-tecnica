-- Datos iniciales GlassFlow MES (Supabase)

INSERT INTO public.roles (name, description) VALUES
    ('Admin', 'Administrador del sistema'),
    ('Supervisor', 'Supervisor de producción'),
    ('Operador', 'Operador de planta')
ON CONFLICT (name) DO NOTHING;

INSERT INTO public.stations (name, sequence_order) VALUES
    ('Corte', 1),
    ('Troquel', 2),
    ('Ensamble', 3),
    ('Empaque', 4)
ON CONFLICT (name) DO NOTHING;
