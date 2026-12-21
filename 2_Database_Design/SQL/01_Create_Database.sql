-- 01_Create_Database.sql | Food factory | Use RUN_ALL.ps1 with a fresh database.
:ON ERROR EXIT
USE master;
GO
IF DB_ID(N'$(FactoryDB)') IS NOT NULL THROW 52002,'Database already exists.',1;
GO
CREATE DATABASE [$(FactoryDB)];
GO
