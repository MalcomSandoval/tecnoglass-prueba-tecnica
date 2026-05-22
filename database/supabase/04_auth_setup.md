# Configurar usuarios en Supabase Auth

El login usa **Supabase Authentication** (correo + contraseña), no la tabla `Users` de SQL Server.

## 1. Crear usuario en Supabase Dashboard

1. Ve a **Authentication → Users → Add user**
2. Email: `admin@tecnoglass.com` (o el que uses)
3. Password: la que definiste
4. En **User Metadata** (JSON), agrega el rol:

```json
{
  "role": "Admin",
  "full_name": "Administrador Sistema"
}
```

Roles válidos: `Admin`, `Supervisor`, `Operador`

## 2. Variables de entorno (`.env` en raíz del proyecto)

```env
SUPABASE_URL=https://jagzuvyyyfaavicvcrqd.supabase.co
SUPABASE_SERVICE_ROLE_KEY=<tu_service_role_key>
```

Obtén la **service_role** en: Project Settings → API → `service_role` (secret).

> La clave `anon` sirve para el frontend; el backend necesita `service_role` para RPC y operaciones de escritura.

## 3. Ejecutar SQL en Supabase

En **SQL Editor**, ejecuta en orden:

1. `01_schema.sql`
2. `02_seed.sql`
3. `03_rpc.sql`

## 4. Login en la app

- **Correo:** el email del usuario en Supabase Auth
- **Contraseña:** la definida en el dashboard
