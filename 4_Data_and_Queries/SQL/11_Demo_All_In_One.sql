-- 11_Demo_All_In_One.sql | Food factory | Use RUN_ALL.ps1 with a fresh database.
:ON ERROR EXIT
-- In sqlcmd, from 4_Data_and_Queries/SQL, pass -v FactoryDB=FoodFactoryTraceability_unique
:r ../../2_Database_Design/SQL/01_Create_Database.sql
GO
USE [$(FactoryDB)];
GO
:r ../../2_Database_Design/SQL/02_Create_Tables.sql
GO
:r ../../2_Database_Design/SQL/03_Integrity_Procedures_Triggers.sql
GO
:r ../../2_Database_Design/SQL/04_Verify_Schema.sql
GO
:r 05_Load_Sample_Data.sql
GO
:r 06_Validate_Sample_Data.sql
GO
:r 07_Integrity_Tests.sql
GO
:r 08_Queries.sql
GO
:r 09_Readiness_Check.sql
GO
:r 10_Smoke_Tests.sql
GO
