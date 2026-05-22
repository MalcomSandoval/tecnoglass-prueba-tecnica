# Análisis y Optimización: sp_ResumenCarteraClientes

## Diagnóstico del procedimiento original

| Problema | Impacto |
|----------|---------|
| **Cursor sobre Cliente** | Procesamiento fila a fila; el optimizador no puede paralelizar |
| **Cursor anidado sobre Factura** | Complejidad O(clientes × facturas); múltiples round-trips |
| **SELECT TOP 1 por factura** | Patrón N+1: una consulta a `HistorialFactura` por cada factura |
| **COUNT(*) + cursor** | El conteo ya podría obtenerse en la misma agregación |
| **Tabla temporal #Resumen** | Innecesaria si el resultado es un único SELECT set-based |
| **Sin índice covering** | Escaneos completos en tablas grandes |

### Estimación de operaciones (ejemplo)

- 1.000 clientes × 50 facturas = **50.000** ejecuciones de `SELECT TOP 1` en historial
- Bloqueos prolongados por cursores `FAST_FORWARD` o `STATIC`
- Planes de ejecución no reutilizables a escala

## Solución optimizada (implementada)

Archivo: `database/04_financial_optimized.sql`

```sql
;WITH UltimoEstado AS (
    SELECT FacturaId, Estado,
           ROW_NUMBER() OVER (PARTITION BY FacturaId ORDER BY FechaMovimiento DESC) AS rn
    FROM dbo.HistorialFactura
),
FacturasConEstado AS (
    SELECT f.Id, f.ClienteId,
           CASE WHEN ue.Estado = N'VENCIDA' THEN 1 ELSE 0 END AS EsVencida
    FROM dbo.Factura f
    LEFT JOIN UltimoEstado ue ON ue.FacturaId = f.Id AND ue.rn = 1
)
SELECT c.Id, COUNT(f.Id), SUM(f.EsVencida), ...
FROM dbo.Cliente c
LEFT JOIN FacturasConEstado f ON f.ClienteId = c.Id
GROUP BY c.Id;
```

### Ventajas

1. **Un solo paso set-based** — el motor optimiza joins y agregaciones
2. **ROW_NUMBER** reemplaza N consultas `TOP 1` — un scan particionado de historial
3. **GROUP BY** calcula totales y mora en la misma operación
4. **Índice recomendado**: `IX_HistorialFactura_FacturaId_Fecha ON (FacturaId, FechaMovimiento DESC) INCLUDE (Estado)`

### Comparativa de rendimiento (conceptual)

| Métrica | Original (cursores) | Optimizado (CTE) |
|---------|---------------------|------------------|
| Lecturas lógicas | Muy altas (N+1) | ~3 scans principales |
| Paralelismo | Limitado | Habilitado por el optimizador |
| Mantenibilidad | Baja | Alta |
| Escalabilidad | Lineal negativa | Cercana a O(n) con índices |

## Recomendaciones adicionales

- Materializar vista indexada `vw_UltimoEstadoFactura` si el reporte se ejecuta muy frecuentemente
- Filtrar clientes inactivos en el `WHERE` si aplica negocio
- Usar `SET NOCOUNT ON` (ya incluido)
- Monitorear con `SET STATISTICS IO, TIME ON` en ambiente de prueba

## Endpoint API

`GET /api/v1/financial/portfolio-summary` (rol Admin) ejecuta la versión optimizada.
