# Stack tecnológico — GlassFlow MES

| Capa | Tecnología | Rol |
|------|------------|-----|
| **Frontend** | Angular 17+ | UI industrial, guards, interceptors |
| **Backend** | Python 3 + FastAPI | API REST, lógica de negocio |
| **Datos + Auth** | Supabase | PostgreSQL, Auth (JWT), funciones RPC |

## Lo que NO usa este proyecto

- C / C++ (ni código ni compilación propia)
- SQL Server / pyodbc / SQLAlchemy
- .NET

> El error previo de "Microsoft Visual C++" fue solo una dependencia transitiva de `pip` al instalar una versión reciente de `supabase`. Se fijó `supabase==2.9.1` para evitar compilación nativa.

## Flujo de datos

```
Angular → FastAPI (Python) → Supabase Client → PostgreSQL + Auth
```
