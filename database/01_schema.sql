-- GlassFlow MES - SQL Server Schema
-- Ejecutar en orden: 01_schema.sql -> 02_seed.sql -> 03_stored_procedures.sql -> 04_financial_optimized.sql

USE GlassFlow;
GO

IF NOT EXISTS (SELECT 1 FROM sys.databases WHERE name = N'GlassFlow')
BEGIN
    CREATE DATABASE GlassFlow;
END
GO

USE GlassFlow;
GO

-- Roles de usuario
IF OBJECT_ID('dbo.Roles', 'U') IS NULL
CREATE TABLE dbo.Roles (
    Id          INT IDENTITY(1,1) PRIMARY KEY,
    Name        NVARCHAR(50) NOT NULL UNIQUE,
    Description NVARCHAR(200) NULL
);

-- Usuarios
IF OBJECT_ID('dbo.Users', 'U') IS NULL
CREATE TABLE dbo.Users (
    Id           INT IDENTITY(1,1) PRIMARY KEY,
    Username     NVARCHAR(100) NOT NULL UNIQUE,
    PasswordHash NVARCHAR(255) NOT NULL,
    FullName     NVARCHAR(150) NOT NULL,
    RoleId       INT NOT NULL REFERENCES dbo.Roles(Id),
    IsActive     BIT NOT NULL DEFAULT 1,
    CreatedAt    DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
);

-- Estaciones de producción (secuencia obligatoria 1-4)
IF OBJECT_ID('dbo.Stations', 'U') IS NULL
CREATE TABLE dbo.Stations (
    Id             INT IDENTITY(1,1) PRIMARY KEY,
    Name           NVARCHAR(50) NOT NULL UNIQUE,
    SequenceOrder  INT NOT NULL UNIQUE CHECK (SequenceOrder BETWEEN 1 AND 4),
    IsActive       BIT NOT NULL DEFAULT 1
);

-- Lotes de producción
IF OBJECT_ID('dbo.Batches', 'U') IS NULL
CREATE TABLE dbo.Batches (
    Id            INT IDENTITY(1,1) PRIMARY KEY,
    BatchNumber   NVARCHAR(50) NOT NULL UNIQUE,
    TotalWindows  INT NOT NULL CHECK (TotalWindows > 0 AND TotalWindows <= 10000),
    Status        NVARCHAR(30) NOT NULL DEFAULT N'Pending'
                  CHECK (Status IN (N'Pending', N'InProgress', N'Completed', N'Cancelled')),
    CreatedById   INT NOT NULL REFERENCES dbo.Users(Id),
    CreatedAt     DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    CompletedAt   DATETIME2 NULL
);

CREATE INDEX IX_Batches_Status ON dbo.Batches(Status);
CREATE INDEX IX_Batches_CreatedAt ON dbo.Batches(CreatedAt DESC);

-- Ventanas (unidad trazable)
IF OBJECT_ID('dbo.Windows', 'U') IS NULL
CREATE TABLE dbo.Windows (
    Id                 UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID() PRIMARY KEY,
    BatchId            INT NOT NULL REFERENCES dbo.Batches(Id),
    CurrentStationId   INT NULL REFERENCES dbo.Stations(Id),
    Status             NVARCHAR(30) NOT NULL DEFAULT N'Pending'
                       CHECK (Status IN (N'Pending', N'InProcess', N'Completed', N'Rejected')),
    QrCodeText         NVARCHAR(100) NOT NULL UNIQUE,
    CreatedAt          DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    CompletedAt        DATETIME2 NULL
);

CREATE INDEX IX_Windows_BatchId ON dbo.Windows(BatchId);
CREATE INDEX IX_Windows_CurrentStationId ON dbo.Windows(CurrentStationId);
CREATE INDEX IX_Windows_Status ON dbo.Windows(Status);
CREATE INDEX IX_Windows_QrCodeText ON dbo.Windows(QrCodeText);

-- Historial de movimientos / trazabilidad
IF OBJECT_ID('dbo.WindowTraceability', 'U') IS NULL
CREATE TABLE dbo.WindowTraceability (
    Id             BIGINT IDENTITY(1,1) PRIMARY KEY,
    WindowId       UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.Windows(Id),
    FromStationId  INT NULL REFERENCES dbo.Stations(Id),
    ToStationId    INT NOT NULL REFERENCES dbo.Stations(Id),
    OperatorId     INT NOT NULL REFERENCES dbo.Users(Id),
    Action         NVARCHAR(50) NOT NULL DEFAULT N'MOVE',
    MovedAt        DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    Comments       NVARCHAR(500) NULL
);

CREATE INDEX IX_WindowTraceability_WindowId ON dbo.WindowTraceability(WindowId, MovedAt DESC);

-- Auditoría general
IF OBJECT_ID('dbo.AuditLog', 'U') IS NULL
CREATE TABLE dbo.AuditLog (
    Id         BIGINT IDENTITY(1,1) PRIMARY KEY,
    UserId     INT NULL REFERENCES dbo.Users(Id),
    EntityType NVARCHAR(50) NOT NULL,
    EntityId   NVARCHAR(100) NULL,
    Action     NVARCHAR(100) NOT NULL,
    StationId  INT NULL REFERENCES dbo.Stations(Id),
    Details    NVARCHAR(MAX) NULL,
    CreatedAt  DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
);

CREATE INDEX IX_AuditLog_CreatedAt ON dbo.AuditLog(CreatedAt DESC);

-- Módulo financiero (análisis de cartera)
IF OBJECT_ID('dbo.Cliente', 'U') IS NULL
CREATE TABLE dbo.Cliente (
    Id     INT IDENTITY(1,1) PRIMARY KEY,
    Nombre NVARCHAR(200) NOT NULL
);

IF OBJECT_ID('dbo.Factura', 'U') IS NULL
CREATE TABLE dbo.Factura (
    Id        INT IDENTITY(1,1) PRIMARY KEY,
    ClienteId INT NOT NULL REFERENCES dbo.Cliente(Id),
    Numero    NVARCHAR(50) NOT NULL,
    Monto     DECIMAL(18,2) NOT NULL,
    FechaEmision DATE NOT NULL
);

CREATE INDEX IX_Factura_ClienteId ON dbo.Factura(ClienteId);

IF OBJECT_ID('dbo.HistorialFactura', 'U') IS NULL
CREATE TABLE dbo.HistorialFactura (
    Id              BIGINT IDENTITY(1,1) PRIMARY KEY,
    FacturaId       INT NOT NULL REFERENCES dbo.Factura(Id),
    Estado          NVARCHAR(50) NOT NULL,
    FechaMovimiento DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
);

CREATE INDEX IX_HistorialFactura_FacturaId_Fecha
    ON dbo.HistorialFactura(FacturaId, FechaMovimiento DESC);
GO
