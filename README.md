# GlassFlow MES — Tecnoglass

Sistema de trazabilidad industrial (MES) para líneas de producción de ventanería, con módulo de análisis financiero SQL optimizado.

## Stack (solo Python + Angular + Supabase)

| Capa | Tecnología |
|------|------------|
| Frontend | Angular 17+, Material, Signals |
| Backend | Python 3, FastAPI |
| Datos + Auth | **Supabase** (PostgreSQL + Auth JWT) |

Ver detalle: [STACK.md](STACK.md)

## Estructura del repositorio

```
Tecnoglass/
├── database/           # Scripts SQL Server (schema, seed, SPs)
├── backend/            # API FastAPI
├── frontend/           # SPA Angular
├── docs/               # Análisis SQL y documentación
└── GlassFlow_MES_Architecture.md
```

## Requisitos previos

- SQL Server 2019+ (o LocalDB / Docker)
- ODBC Driver 17 for SQL Server
- Python 3.11+
- Node.js 18+ y npm

## Instalación

### 1. Supabase (base de datos + auth)

1. Crea el proyecto en [Supabase](https://supabase.com)
2. En **SQL Editor**, ejecuta en orden los scripts de `database/supabase/`:
   - `01_schema.sql`
   - `02_seed.sql`
   - `03_rpc.sql`
3. Configura `.env` en la raíz del proyecto:

```env
SUPABASE_URL=https://TU_PROYECTO.supabase.co
SUPABASE_SERVICE_ROLE_KEY=tu_service_role_secret
```

4. Crea usuarios en **Authentication → Users** con metadata `{"role": "Admin"}`  
   Ver guía: `database/supabase/04_auth_setup.md`

> Los scripts SQL Server en `database/` son solo referencia; el sistema activo usa `database/supabase/`.

### 2. Backend

```bash
cd backend
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt
# Las variables SUPABASE_* se leen desde ../.env
uvicorn main:app --reload --host 127.0.0.1 --port 8000
```

Swagger: http://127.0.0.1:8000/docs

### 3. Frontend

```bash
cd frontend
npm install
npm start
```

App: http://localhost:4200

## Usuarios (Supabase Auth)

El login usa **correo electrónico** y contraseña definidos en el Dashboard de Supabase.  
En **User Metadata** agrega `"role": "Admin"` (o `Supervisor`, `Operador`).

## Stored Procedures (lógica crítica en SQL)

- `sp_CreateBatch` — Crear lote
- `sp_GenerateWindows` — Generar ventanas con UUID y QR
- `sp_MoveWindowToStation` — Movimiento con validación de secuencia (Corte→Troquel→Ensamble→Empaque)
- `sp_GetDashboardMetrics` — KPIs en tiempo real
- `sp_GetWindowHistory` — Historial completo
- `sp_ResumenCarteraClientes` — Cartera optimizada (set-based)

## API principal

| Método | Ruta | Descripción |
|--------|------|-------------|
| POST | `/api/v1/auth/login` | Login JWT |
| GET | `/api/v1/auth/me` | Usuario actual |
| GET/POST | `/api/v1/batches` | Lotes |
| POST | `/api/v1/windows/scan` | Escanear QR y mover estación |
| GET | `/api/v1/windows/{id}/history` | Historial |
| GET | `/api/v1/dashboard/metrics` | Dashboard |
| GET | `/api/v1/financial/portfolio-summary` | Resumen cartera (Admin) |

## Flujo de trazabilidad

1. Supervisor crea lote → `sp_CreateBatch` + `sp_GenerateWindows`
2. Operador escanea QR en estación destino → `sp_MoveWindowToStation`
3. El SP valida: primera estación solo desde `Pending`; siguientes requieren estación anterior + 1
4. Al completar Empaque, ventana y lote actualizan progreso automáticamente

## Documentación adicional

- [Arquitectura](GlassFlow_MES_Architecture.md)
- [Optimización SQL](docs/SQL_OPTIMIZATION_ANALYSIS.md)
