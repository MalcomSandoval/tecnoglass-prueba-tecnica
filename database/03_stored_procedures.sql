USE GlassFlow;
GO

-- ============================================================
-- sp_CreateBatch: Crea lote y registra auditoría
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.sp_CreateBatch
    @BatchNumber   NVARCHAR(50),
    @TotalWindows  INT,
    @CreatedById   INT,
    @NewBatchId    INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF EXISTS (SELECT 1 FROM dbo.Batches WHERE BatchNumber = @BatchNumber)
        BEGIN
            RAISERROR(N'El número de lote ya existe.', 16, 1);
            RETURN;
        END

        INSERT INTO dbo.Batches (BatchNumber, TotalWindows, Status, CreatedById)
        VALUES (@BatchNumber, @TotalWindows, N'Pending', @CreatedById);

        SET @NewBatchId = SCOPE_IDENTITY();

        INSERT INTO dbo.AuditLog (UserId, EntityType, EntityId, Action, Details)
        VALUES (@CreatedById, N'Batch', CAST(@NewBatchId AS NVARCHAR(20)), N'CREATE',
                CONCAT(N'Lote ', @BatchNumber, N' creado con ', @TotalWindows, N' ventanas'));

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO

-- ============================================================
-- sp_GenerateWindows: Genera ventanas con UUID y QR
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.sp_GenerateWindows
    @BatchId INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Total INT;
    DECLARE @BatchNumber NVARCHAR(50);
    DECLARE @i INT = 1;

    SELECT @Total = TotalWindows, @BatchNumber = BatchNumber
    FROM dbo.Batches WITH (UPDLOCK, ROWLOCK)
    WHERE Id = @BatchId;

    IF @Total IS NULL
    BEGIN
        RAISERROR(N'Lote no encontrado.', 16, 1);
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.Windows WHERE BatchId = @BatchId)
    BEGIN
        RAISERROR(N'Las ventanas ya fueron generadas para este lote.', 16, 1);
        RETURN;
    END

    BEGIN TRY
        BEGIN TRANSACTION;

        WHILE @i <= @Total
        BEGIN
            DECLARE @WindowId UNIQUEIDENTIFIER = NEWID();
            DECLARE @Qr NVARCHAR(100) = CONCAT(N'GF-', @BatchNumber, N'-', FORMAT(@i, '0000'), N'-', LEFT(CAST(@WindowId AS NVARCHAR(36)), 8));

            INSERT INTO dbo.Windows (Id, BatchId, CurrentStationId, Status, QrCodeText)
            VALUES (@WindowId, @BatchId, NULL, N'Pending', @Qr);

            SET @i = @i + 1;
        END

        UPDATE dbo.Batches SET Status = N'InProgress' WHERE Id = @BatchId;

        INSERT INTO dbo.AuditLog (UserId, EntityType, EntityId, Action, Details)
        VALUES (NULL, N'Batch', CAST(@BatchId AS NVARCHAR(20)), N'GENERATE_WINDOWS',
                CONCAT(@Total, N' ventanas generadas'));

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO

-- ============================================================
-- sp_MoveWindowToStation: Validación de secuencia + trazabilidad
-- Retorno: 0=OK, 1=No encontrada, 2=Secuencia inválida, 3=Ya completada
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.sp_MoveWindowToStation
    @WindowId         UNIQUEIDENTIFIER,
    @TargetStationId  INT,
    @OperatorId       INT,
    @Comments         NVARCHAR(500) = NULL,
    @ReturnCode       INT OUTPUT,
    @Message          NVARCHAR(500) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @ReturnCode = 0;
    SET @Message = N'OK';

    DECLARE @CurrentStationId INT;
    DECLARE @Status NVARCHAR(30);
    DECLARE @TargetOrder INT;
    DECLARE @CurrentOrder INT = 0;
    DECLARE @BatchId INT;

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @CurrentStationId = CurrentStationId,
               @Status = Status,
               @BatchId = BatchId
        FROM dbo.Windows WITH (UPDLOCK, ROWLOCK)
        WHERE Id = @WindowId;

        IF @Status IS NULL
        BEGIN
            SET @ReturnCode = 1;
            SET @Message = N'Ventana no encontrada.';
            ROLLBACK TRANSACTION;
            RETURN;
        END

        IF @Status = N'Completed'
        BEGIN
            SET @ReturnCode = 3;
            SET @Message = N'La ventana ya completó el proceso.';
            ROLLBACK TRANSACTION;
            RETURN;
        END

        SELECT @TargetOrder = SequenceOrder FROM dbo.Stations WHERE Id = @TargetStationId AND IsActive = 1;
        IF @TargetOrder IS NULL
        BEGIN
            SET @ReturnCode = 2;
            SET @Message = N'Estación destino inválida.';
            ROLLBACK TRANSACTION;
            RETURN;
        END

        IF @CurrentStationId IS NOT NULL
            SELECT @CurrentOrder = SequenceOrder FROM dbo.Stations WHERE Id = @CurrentStationId;

        -- Primera estación: debe venir de NULL (Pending) -> Corte (1)
        -- Siguientes: orden destino = orden actual + 1
        IF (@CurrentStationId IS NULL AND @TargetOrder <> 1)
           OR (@CurrentStationId IS NOT NULL AND @TargetOrder <> @CurrentOrder + 1)
        BEGIN
            SET @ReturnCode = 2;
            SET @Message = N'Violación de secuencia: no puede avanzar a esta estación sin completar la anterior.';
            ROLLBACK TRANSACTION;
            RETURN;
        END

        UPDATE dbo.Windows
        SET CurrentStationId = @TargetStationId,
            Status = CASE WHEN @TargetOrder = 4 THEN N'Completed' ELSE N'InProcess' END,
            CompletedAt = CASE WHEN @TargetOrder = 4 THEN SYSUTCDATETIME() ELSE NULL END
        WHERE Id = @WindowId;

        INSERT INTO dbo.WindowTraceability (WindowId, FromStationId, ToStationId, OperatorId, Action, Comments)
        VALUES (@WindowId, @CurrentStationId, @TargetStationId, @OperatorId, N'MOVE', @Comments);

        INSERT INTO dbo.AuditLog (UserId, EntityType, EntityId, Action, StationId, Details)
        VALUES (@OperatorId, N'Window', CAST(@WindowId AS NVARCHAR(36)), N'MOVE_STATION',
                @TargetStationId, @Comments);

        -- Actualizar progreso del lote
        DECLARE @CompletedCount INT;
        DECLARE @TotalCount INT;

        SELECT @CompletedCount = COUNT(*) FROM dbo.Windows WHERE BatchId = @BatchId AND Status = N'Completed';
        SELECT @TotalCount = TotalWindows FROM dbo.Batches WHERE Id = @BatchId;

        IF @CompletedCount = @TotalCount
            UPDATE dbo.Batches SET Status = N'Completed', CompletedAt = SYSUTCDATETIME() WHERE Id = @BatchId;
        ELSE
            UPDATE dbo.Batches SET Status = N'InProgress' WHERE Id = @BatchId AND Status <> N'Completed';

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        SET @ReturnCode = -1;
        SET @Message = ERROR_MESSAGE();
    END CATCH
END
GO

-- ============================================================
-- sp_GetDashboardMetrics: KPIs en tiempo real
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.sp_GetDashboardMetrics
AS
BEGIN
    SET NOCOUNT ON;

    -- Result set 1: Resumen general
    SELECT
        (SELECT COUNT(*) FROM dbo.Batches WHERE Status = N'InProgress') AS ActiveBatches,
        (SELECT COUNT(*) FROM dbo.Batches WHERE Status = N'Completed'
            AND CAST(CompletedAt AS DATE) = CAST(SYSUTCDATETIME() AS DATE)) AS CompletedBatchesToday,
        (SELECT COUNT(*) FROM dbo.Windows WHERE Status = N'InProcess') AS WindowsInProcess,
        (SELECT COUNT(*) FROM dbo.Windows WHERE Status = N'Completed') AS WindowsCompleted,
        (SELECT COUNT(*) FROM dbo.Windows WHERE Status IN (N'Pending', N'InProcess')
            AND DATEDIFF(HOUR, CreatedAt, SYSUTCDATETIME()) > 24) AS DelayedWindows;

    -- Result set 2: Ventanas por estación
    SELECT s.Id AS StationId, s.Name AS StationName, s.SequenceOrder,
           COUNT(w.Id) AS WindowCount
    FROM dbo.Stations s
    LEFT JOIN dbo.Windows w ON w.CurrentStationId = s.Id AND w.Status = N'InProcess'
    GROUP BY s.Id, s.Name, s.SequenceOrder
    ORDER BY s.SequenceOrder;

    -- Result set 3: Cuellos de botella (estación con más carga relativa)
    ;WITH StationLoad AS (
        SELECT s.Name, COUNT(w.Id) AS Cnt
        FROM dbo.Stations s
        LEFT JOIN dbo.Windows w ON w.CurrentStationId = s.Id AND w.Status = N'InProcess'
        GROUP BY s.Id, s.Name, s.SequenceOrder
    )
    SELECT TOP 1 Name AS BottleneckStation, Cnt AS WindowCount
    FROM StationLoad
    ORDER BY Cnt DESC;

    -- Result set 4: Lotes activos con progreso
    SELECT b.Id, b.BatchNumber, b.TotalWindows, b.Status,
           COUNT(CASE WHEN w.Status = N'Completed' THEN 1 END) AS CompletedWindows,
           CAST(100.0 * COUNT(CASE WHEN w.Status = N'Completed' THEN 1 END) / NULLIF(b.TotalWindows, 0) AS DECIMAL(5,2)) AS ProgressPercent
    FROM dbo.Batches b
    LEFT JOIN dbo.Windows w ON w.BatchId = b.Id
    WHERE b.Status IN (N'Pending', N'InProgress')
    GROUP BY b.Id, b.BatchNumber, b.TotalWindows, b.Status;
END
GO

-- ============================================================
-- sp_GetWindowHistory: Historial completo de una ventana
-- ============================================================
CREATE OR ALTER PROCEDURE dbo.sp_GetWindowHistory
    @WindowId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;

    SELECT w.Id, w.QrCodeText, w.Status, w.BatchId, b.BatchNumber,
           cs.Name AS CurrentStationName, w.CreatedAt, w.CompletedAt
    FROM dbo.Windows w
    INNER JOIN dbo.Batches b ON b.Id = w.BatchId
    LEFT JOIN dbo.Stations cs ON cs.Id = w.CurrentStationId
    WHERE w.Id = @WindowId;

    SELECT t.Id, fs.Name AS FromStation, ts.Name AS ToStation,
           u.FullName AS OperatorName, t.Action, t.MovedAt, t.Comments
    FROM dbo.WindowTraceability t
    INNER JOIN dbo.Stations ts ON ts.Id = t.ToStationId
    LEFT JOIN dbo.Stations fs ON fs.Id = t.FromStationId
    INNER JOIN dbo.Users u ON u.Id = t.OperatorId
    WHERE t.WindowId = @WindowId
    ORDER BY t.MovedAt ASC;
END
GO

-- Lookup por QR
CREATE OR ALTER PROCEDURE dbo.sp_GetWindowByQr
    @QrCodeText NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT w.Id, w.QrCodeText, w.Status, w.BatchId, b.BatchNumber,
           w.CurrentStationId, s.Name AS CurrentStationName, s.SequenceOrder AS CurrentStationOrder
    FROM dbo.Windows w
    INNER JOIN dbo.Batches b ON b.Id = w.BatchId
    LEFT JOIN dbo.Stations s ON s.Id = w.CurrentStationId
    WHERE w.QrCodeText = @QrCodeText;
END
GO

-- Progreso de lote
CREATE OR ALTER PROCEDURE dbo.sp_GetBatchProgress
    @BatchId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT b.Id, b.BatchNumber, b.TotalWindows, b.Status, b.CreatedAt,
           COUNT(CASE WHEN w.Status = N'Completed' THEN 1 END) AS CompletedWindows,
           COUNT(CASE WHEN w.Status = N'InProcess' THEN 1 END) AS InProcessWindows,
           COUNT(CASE WHEN w.Status = N'Pending' THEN 1 END) AS PendingWindows,
           CAST(100.0 * COUNT(CASE WHEN w.Status = N'Completed' THEN 1 END) / NULLIF(b.TotalWindows, 0) AS DECIMAL(5,2)) AS ProgressPercent
    FROM dbo.Batches b
    LEFT JOIN dbo.Windows w ON w.BatchId = b.Id
    WHERE b.Id = @BatchId
    GROUP BY b.Id, b.BatchNumber, b.TotalWindows, b.Status, b.CreatedAt;
END
GO
