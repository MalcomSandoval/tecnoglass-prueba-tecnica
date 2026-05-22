-- Si guardaste el usuario como correo (ej: admin@tecnoglass.com)
-- Ejecuta esto para crear/actualizar con hash bcrypt válido para Admin123!

USE GlassFlow;
GO

DECLARE @Hash NVARCHAR(255) = N'$2b$12$KQ17PL.h2Ba4ImdsgOMkQ.fMGF.BwIGJrfLqgKM.19C1cTPA.VLpC';
DECLARE @AdminRoleId INT = (SELECT Id FROM dbo.Roles WHERE Name = N'Admin');

IF EXISTS (SELECT 1 FROM dbo.Users WHERE Username = N'admin@tecnoglass.com')
    UPDATE dbo.Users
    SET PasswordHash = @Hash, IsActive = 1
    WHERE Username = N'admin@tecnoglass.com';
ELSE
    INSERT INTO dbo.Users (Username, PasswordHash, FullName, RoleId)
    VALUES (N'admin@tecnoglass.com', @Hash, N'Admin Tecnoglass', @AdminRoleId);

SELECT Username, IsActive FROM dbo.Users WHERE Username LIKE N'%admin%';
GO
