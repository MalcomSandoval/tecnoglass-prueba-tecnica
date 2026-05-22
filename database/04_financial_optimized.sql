USE GlassFlow;
GO

-- ============================================================
-- ANÁLISIS Y OPTIMIZACIÓN: sp_ResumenCarteraClientes
-- ============================================================
-- PROBLEMAS DEL SP ORIGINAL:
-- 1. Cursores anidados (Cliente + Factura): O(n*m) round-trips, bloqueo prolongado
-- 2. SELECT TOP 1 por cada factura en HistorialFactura: patrón N+1 extremo
-- 3. COUNT(*) redundante cuando ya se itera facturas
-- 4. Tabla temporal innecesaria si se puede agregar en un solo SELECT
-- 5. Sin índice covering en HistorialFactura(FacturaId, FechaMovimiento DESC)
--
-- ESTRATEGIA OPTIMIZADA:
-- - Último estado por factura con ROW_NUMBER() o APPLY
-- - Agregación set-based con GROUP BY ClienteId
-- - Un solo scan de tablas con JOINs

CREATE OR ALTER PROCEDURE dbo.sp_ResumenCarteraClientes
AS
BEGIN
    SET NOCOUNT ON;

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
    SELECT
        c.Id AS ClienteId,
        COUNT(f.Id) AS TotalFacturas,
        SUM(f.EsVencida) AS FacturasVencidas,
        CAST(
            CASE WHEN COUNT(f.Id) = 0 THEN 0
                 ELSE 100.0 * SUM(f.EsVencida) / COUNT(f.Id)
            END AS DECIMAL(10,2)
        ) AS PorcentajeMora
    FROM dbo.Cliente c
    LEFT JOIN FacturasConEstado f ON f.ClienteId = c.Id
    GROUP BY c.Id
    ORDER BY c.Id;
END
GO

-- Versión alternativa con CROSS APPLY (útil si HistorialFactura es muy grande por factura)
/*
CREATE OR ALTER PROCEDURE dbo.sp_ResumenCarteraClientes_Apply
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        c.Id AS ClienteId,
        COUNT(f.Id) AS TotalFacturas,
        SUM(CASE WHEN h.Estado = N'VENCIDA' THEN 1 ELSE 0 END) AS FacturasVencidas,
        CAST(CASE WHEN COUNT(f.Id) = 0 THEN 0
             ELSE 100.0 * SUM(CASE WHEN h.Estado = N'VENCIDA' THEN 1 ELSE 0 END) / COUNT(f.Id)
        END AS DECIMAL(10,2)) AS PorcentajeMora
    FROM dbo.Cliente c
    LEFT JOIN dbo.Factura f ON f.ClienteId = c.Id
    OUTER APPLY (
        SELECT TOP 1 Estado FROM dbo.HistorialFactura
        WHERE FacturaId = f.Id ORDER BY FechaMovimiento DESC
    ) h
    GROUP BY c.Id;
END
*/
GO
