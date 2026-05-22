# Arquitectura del Sistema: GlassFlow MES

GlassFlow MES es un sistema de ejecución de manufactura (Manufacturing Execution System) diseñado para la trazabilidad industrial en líneas de producción de ventanería. A continuación se presenta el diseño arquitectónico detallado.

## 1. Arquitectura Completa del Proyecto

El sistema está diseñado bajo el paradigma de **Clean Architecture** y una arquitectura de N-Capas, garantizando un alto nivel de escalabilidad, seguridad corporativa (Enterprise-grade) y facilidad de mantenimiento.

*   **Frontend (Angular 17+)**: Aplicación SPA (Single Page Application) utilizando *Standalone Components*, *Lazy Loading* para optimización de carga, y el nuevo sistema de reactividad (*Signals*). Integrará Guards para protección de rutas e Interceptors para la inyección del JWT y manejo global de excepciones http.
*   **Backend (Python FastAPI)**: API REST asíncrona de alto rendimiento. Capas estrictamente separadas: Controladores (Endpoints), Servicios (Lógica de negocio), Repositorios (Acceso a datos) y Modelos/Schemas (DTOs de Pydantic).
*   **Base de Datos (SQL Server)**: Motor relacional transaccional. Implementación del modelo ACID a través de *Stored Procedures* para manejar la lógica de estado (paso entre estaciones), evitando condiciones de carrera en el piso de planta.
*   **Autenticación**: JWT (JSON Web Tokens) asimétrico/simétrico para sesiones seguras *stateless*. Control de acceso basado en roles (RBAC: Admin, Supervisor, Operador).

---

## 2. Estructura de Carpetas Backend (FastAPI)

```text
glassflow-backend/
├── app/
│   ├── api/                 # Capa de Presentación REST
│   │   ├── v1/
│   │   │   ├── endpoints/
│   │   │   │   ├── auth.py
│   │   │   │   ├── batches.py
│   │   │   │   ├── windows.py
│   │   │   │   └── dashboard.py
│   │   │   └── router.py
│   ├── core/                # Configuraciones Globales
│   │   ├── config.py        # Variables de entorno (Pydantic BaseSettings)
│   │   ├── security.py      # Lógica de hashing y JWT
│   │   └── exceptions.py    # Manejadores de excepciones globales (Middlewares)
│   ├── db/                  # Capa de Conexión
│   │   ├── database.py      # Motor de SQLAlchemy y conexión pyodbc
│   │   └── base.py          # Base declarativa
│   ├── models/              # Modelos ORM (Entities de Base de Datos)
│   │   ├── user.py
│   │   ├── batch.py
│   │   ├── window.py
│   │   └── trace_log.py
│   ├── schemas/             # DTOs y validaciones (Pydantic Models)
│   │   ├── user_schema.py
│   │   ├── batch_schema.py
│   │   └── window_schema.py
│   ├── repositories/        # Patrón Repositorio (SQLAlchemy & Stored Procedures)
│   │   ├── batch_repo.py
│   │   └── window_repo.py
│   ├── services/            # Lógica de Negocio Pura
│   │   ├── batch_service.py
│   │   └── window_service.py
│   └── main.py              # Entrypoint de FastAPI (Config Swagger)
├── tests/                   # Unit y E2E Tests (Pytest)
├── requirements.txt
└── .env
```

---

## 3. Estructura de Carpetas Frontend (Angular 17+)

```text
glassflow-frontend/
├── src/
│   ├── app/
│   │   ├── core/                # Core inyectado sólo una vez (Servicios Globales)
│   │   │   ├── auth/
│   │   │   │   ├── auth.guard.ts
│   │   │   │   ├── auth.interceptor.ts
│   │   │   │   └── auth.service.ts
│   │   │   ├── http/
│   │   │   │   └── error.interceptor.ts
│   │   │   └── layout/
│   │   │       ├── sidebar/
│   │   │       └── header/
│   │   ├── features/            # Módulos Funcionales (Standalone Components)
│   │   │   ├── auth/
│   │   │   │   └── login.component.ts
│   │   │   ├── dashboard/
│   │   │   │   └── dashboard.component.ts
│   │   │   ├── batches/         # Módulo de Lotes
│   │   │   │   ├── batch-list/
│   │   │   │   └── batch-create/
│   │   │   └── tracking/        # Trazabilidad
│   │   │       ├── scan-qr/
│   │   │       └── window-history/
│   │   ├── shared/              # Reusables (Pipes, UI Components, Directivas)
│   │   │   ├── components/
│   │   │   └── models/
│   │   ├── app.component.ts
│   │   ├── app.routes.ts        # Enrutamiento principal (Lazy Loading)
│   │   └── app.config.ts        # Configuración Global de Angular (Providers)
│   ├── environments/
│   │   ├── environment.ts
│   │   └── environment.prod.ts
│   ├── assets/
│   ├── styles.scss              # Estilos globales y variables (SCSS)
│   └── index.html
```

---

## 4. Modelo Relacional SQL Server

Las entidades principales garantizan la trazabilidad exhaustiva de la ventana y el lote.

1.  **Users**: `Id` (PK), `Username`, `PasswordHash`, `Role` (Admin, Operator), `IsActive`.
2.  **Stations**: `Id` (PK), `Name` (Corte, Troquel, Ensamble, Empaque), `SequenceOrder` (1, 2, 3, 4).
3.  **Batches** (Lotes): `Id` (PK), `BatchNumber` (Unique), `TotalWindows`, `Status` (Pending, InProgress, Completed), `CreatedAt`.
4.  **Windows**: `Id` (PK, UUID), `BatchId` (FK), `CurrentStationId` (FK, Nullable), `Status` (Pending, InProcess, Completed), `QrCodeText`.
5.  **WindowTraceability** (Histórico de Movimientos): `Id` (PK), `WindowId` (FK), `FromStationId` (FK, Nullable), `ToStationId` (FK), `OperatorId` (FK), `MovedAt`, `Comments`.

---

## 5. Diagrama Lógico de Tablas (ERD)

```mermaid
erDiagram
    USERS ||--o{ BATCHES : creates
    USERS ||--o{ WINDOW_TRACEABILITY : operates
    STATIONS ||--o{ WINDOWS : "current station"
    STATIONS ||--o{ WINDOW_TRACEABILITY : "from/to station"
    BATCHES ||--|{ WINDOWS : contains
    WINDOWS ||--o{ WINDOW_TRACEABILITY : logs
    
    USERS {
        int Id PK
        string Username
        string PasswordHash
        string Role
    }
    STATIONS {
        int Id PK
        string Name
        int SequenceOrder
    }
    BATCHES {
        int Id PK
        string BatchNumber
        int TotalWindows
        string Status
    }
    WINDOWS {
        uniqueidentifier Id PK
        int BatchId FK
        int CurrentStationId FK
        string Status
        string QrCodeText
    }
    WINDOW_TRACEABILITY {
        int Id PK
        uniqueidentifier WindowId FK
        int FromStationId FK
        int ToStationId FK
        int OperatorId FK
        datetime MovedAt
    }
```

---

## 6. Lista Completa de Endpoints REST (Swagger / OpenAPI)

Todos los endpoints usarán el prefijo `/api/v1` y estarán protegidos por JWT (excepto Login).

**Autenticación**
*   `POST /auth/login` - Verifica credenciales y retorna Access Token.
*   `GET /auth/me` - Retorna los datos del usuario en sesión.

**Lotes de Producción (Batches)**
*   `GET /batches` - Lista lotes (soporta filtros de fechas y estado, y paginación).
*   `POST /batches` - Crea un lote (se requiere la cantidad de ventanas; el servicio autogenera las ventanas y los UUIDs).
*   `GET /batches/{id}` - Detalles de un lote, incluyendo % de progreso.
*   `GET /batches/{id}/windows` - Listado de todas las ventanas hijas de un lote.

**Ventanas y Trazabilidad (Tracking)**
*   `GET /windows/{id}` - Estado actual de una ventana.
*   `GET /windows/{id}/history` - Cronología completa de pasos por estaciones.
*   `POST /windows/scan` - Endpoint crítico: Registra la entrada de una ventana a una nueva estación. *Payload: `{ "window_id": "uuid...", "target_station_id": 2 }`*.

**Dashboard**
*   `GET /dashboard/metrics` - KPIs en tiempo real (Lotes completados hoy, Ventanas en proceso por estación, Cuellos de botella).

---

## 7. Flujo de Negocio Explicado

1.  **Planificación**: El Supervisor accede al sistema y mediante la ruta `POST /batches` crea el **Lote #5520** especificando 100 ventanas.
2.  **Autogeneración**: El backend inserta el Batch, itera para generar 100 registros en la tabla `Windows`, asignando a cada uno un `UUID v4` único. Su estación inicial es NULL y estado `Pending`.
3.  **Impresión QR**: En planta, se imprimen las etiquetas QR que contienen el UUID de cada ventana.
4.  **Trazabilidad Continua**:
    *   La ventana llega a **Corte**. El Operador escanea el QR.
    *   La UI envía `POST /windows/scan`.
    *   **Validación Core**: Un Stored Procedure asegura transaccionalmente que si va a "Corte" (Orden 1), su estado previo sea válido (nulo).
    *   Al pasar a **Troquel** (Orden 2), el Stored Procedure verifica que la ventana esté actualmente registrada en la estación de "Corte" (Orden 1). Si no, **rechaza el movimiento y arroja un error 400 - Violación de Secuencia**.
5.  **Historial y Finalización**: Cada movimiento inserta un log en `WindowTraceability`. Al llegar a **Empaque** (Orden 4), la ventana se marca como `Completed`.
6.  **Progreso de Lote**: El Batch calcula dinámicamente su progreso basado en cuántas de sus ventanas llegaron a la última estación.

---

## 8. Plan de Desarrollo por Fases

*   **Fase 1: Core & DB Setup (Semana 1)**
    *   Creación de Modelos SQLAlchemy, Alembic (Migraciones) o Scripts SQL.
    *   Desarrollo de *Stored Procedures* en SQL Server.
    *   Endpoints de Autenticación (FastAPI) e integración inicial UI (Angular Login).
*   **Fase 2: Gestión de Producción (Semana 2)**
    *   Módulo de Lotes y Auto-generación de Ventanas (Backend + Frontend).
    *   Creación del algoritmo generador de QRs.
*   **Fase 3: Operaciones de Planta (Semana 3)**
    *   Implementación de Endpoint Transaccional `POST /windows/scan`.
    *   UI Standalone del escáner para Operadores.
    *   Validaciones de secuencia entre estaciones.
*   **Fase 4: Analítica y QA (Semana 4)**
    *   Desarrollo del Dashboard Corporativo.
    *   Manejo global de excepciones, refactorización de SOLID y Testing.

---

## 9. Estrategia de Autenticación JWT

*   Se usará la especificación **OAuth2** con `PasswordBearer` en FastAPI.
*   El Token JWT contendrá en su Payload: `sub` (Username), `role` (Admin/Operator), y expiración corta (ej. 8 horas por turno de trabajo).
*   En Angular, el `AuthInterceptor` adjuntará el header `Authorization: Bearer <token>` a las peticiones http automáticamente.
*   **Seguridad Frontend**: Angular Router `canActivate` Guards evitarán que Operadores accedan a la creación de lotes, o que usuarios anónimos entren a la app.

---

## 10. Estrategia de Trazabilidad y Stored Procedures

Para asegurar que las reglas del negocio no se rompan ni por condiciones de carrera ni accesos concurrentes:
*   **UUID Obligatorio**: Garantiza unicidad entre millones de ventanas.
*   **El Stored Procedure (`sp_MoveWindowToStation`)**: Toda lógica de movimiento de estaciones **NO** residirá en Python, sino en la base de datos (por requerimiento técnico de confiabilidad). El SP ejecutará:
    1.  `BEGIN TRANSACTION`
    2.  `SELECT CurrentStationId FROM Windows WITH (UPDLOCK) WHERE Id = @WindowId`
    3.  Verificación de secuencia: Si `@TargetStationId` no es igual a `CurrentStationId + 1` -> `ROLLBACK` y retornar Código de Error.
    4.  `UPDATE Windows SET CurrentStationId = @TargetStationId`
    5.  `INSERT INTO WindowTraceability ...`
    6.  `COMMIT TRANSACTION`
*   FastAPI simplemente consumirá el SP, evaluará el código de retorno y enviará una respuesta HTTP estándar (200 OK o 400 Bad Request) de vuelta a Angular.
