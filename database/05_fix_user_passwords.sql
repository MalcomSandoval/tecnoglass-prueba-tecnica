-- Ejecutar si el login falla con Admin123!
-- Actualiza hashes bcrypt válidos para usuarios demo

USE GlassFlow;
GO

DECLARE @Hash NVARCHAR(255) = N'$2b$12$KQ17PL.h2Ba4ImdsgOMkQ.fMGF.BwIGJrfLqgKM.19C1cTPA.VLpC';

UPDATE dbo.Users
SET PasswordHash = @Hash
WHERE Username IN (N'admin', N'supervisor', N'operador');

-- Si creaste un usuario con correo, actualízalo así (ajusta el username):
-- UPDATE dbo.Users SET PasswordHash = @Hash WHERE Username = N'admin@tecnoglass.com';

SELECT Username, LEFT(PasswordHash, 20) AS HashPreview, IsActive FROM dbo.Users;
GO
