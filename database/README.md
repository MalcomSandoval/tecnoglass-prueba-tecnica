# Base de datos — Supabase (PostgreSQL)

GlassFlow MES usa **únicamente Supabase** para datos y autenticación.

## Scripts activos

Ejecutar en **Supabase Dashboard → SQL Editor**, en orden:

1. `supabase/01_schema.sql`
2. `supabase/02_seed.sql`
3. `supabase/03_rpc.sql`

Guía de usuarios Auth: `supabase/04_auth_setup.md`

## Carpeta `legacy-sqlserver/` (opcional)

Los archivos `01_schema.sql` … `06_*.sql` en la raíz de `database/` son **referencia histórica** de la prueba técnica con SQL Server. **No se usan** en el runtime actual.
