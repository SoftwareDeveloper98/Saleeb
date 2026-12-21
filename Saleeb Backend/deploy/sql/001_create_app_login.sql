-- Creates the application database and a least-privilege login for the API.  Idempotent; run by the `db-init` compose service as `sa`.
-- sqlcmd variables: APP_DB, APP_USER, APP_PASSWORD   (the password must not contain a single quote)
SET NOCOUNT ON;
IF DB_ID(N'$(APP_DB)') IS NULL EXEC(N'CREATE DATABASE [$(APP_DB)]');
GO
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = N'$(APP_USER)')
    EXEC(N'CREATE LOGIN [$(APP_USER)] WITH PASSWORD = N''$(APP_PASSWORD)'', CHECK_POLICY = ON, DEFAULT_DATABASE = [$(APP_DB)]');
ELSE
    EXEC(N'ALTER LOGIN [$(APP_USER)] WITH PASSWORD = N''$(APP_PASSWORD)''');   -- keeps the login in step with .env
GO
USE [$(APP_DB)];
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'$(APP_USER)')
    EXEC(N'CREATE USER [$(APP_USER)] FOR LOGIN [$(APP_USER)]');
-- Data access only: no CREATE/ALTER/DROP, no db_owner, no server roles. Schema changes are done by the `migrate` service as sa.
ALTER ROLE db_datareader ADD MEMBER [$(APP_USER)];
ALTER ROLE db_datawriter ADD MEMBER [$(APP_USER)];
GO
