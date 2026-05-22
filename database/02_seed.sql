USE GlassFlow;
GO

-- Roles
MERGE dbo.Roles AS t
USING (VALUES
    (N'Admin', N'Administrador del sistema'),
    (N'Supervisor', N'Supervisor de producción'),
    (N'Operador', N'Operador de planta')
) AS s(Name, Description) ON t.Name = s.Name
WHEN NOT MATCHED THEN INSERT (Name, Description) VALUES (s.Name, s.Description);
GO

-- Estaciones (secuencia fija)
MERGE dbo.Stations AS t
USING (VALUES
    (N'Corte', 1),
    (N'Troquel', 2),
    (N'Ensamble', 3),
    (N'Empaque', 4)
) AS s(Name, SequenceOrder) ON t.Name = s.Name
WHEN NOT MATCHED THEN INSERT (Name, SequenceOrder) VALUES (s.Name, s.SequenceOrder);
GO

-- Usuario demo (password: Admin123!)
-- Hash bcrypt para 'Admin123!' generado con passlib
DECLARE @AdminRoleId INT = (SELECT Id FROM dbo.Roles WHERE Name = N'Admin');
DECLARE @SuperRoleId INT = (SELECT Id FROM dbo.Roles WHERE Name = N'Supervisor');
DECLARE @OpRoleId INT = (SELECT Id FROM dbo.Roles WHERE Name = N'Operador');

IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Username = N'admin')
INSERT INTO dbo.Users (Username, PasswordHash, FullName, RoleId)
VALUES
(N'admin', N'$2b$12$KQ17PL.h2Ba4ImdsgOMkQ.fMGF.BwIGJrfLqgKM.19C1cTPA.VLpC', N'Administrador Sistema', @AdminRoleId),
(N'supervisor', N'$2b$12$KQ17PL.h2Ba4ImdsgOMkQ.fMGF.BwIGJrfLqgKM.19C1cTPA.VLpC', N'Juan Supervisor', @SuperRoleId),
(N'operador', N'$2b$12$KQ17PL.h2Ba4ImdsgOMkQ.fMGF.BwIGJrfLqgKM.19C1cTPA.VLpC', N'María Operadora', @OpRoleId);
GO
