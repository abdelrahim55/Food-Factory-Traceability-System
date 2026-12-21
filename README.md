# Recall in four hours
## Biscuit factory lot genealogy
See the [evidence register](Evidence/Evidence_Register.md) for the earlier 15-batch fixture and [Results](4_Data_and_Queries/Results/) for the current run.


Start with the solution report and the two A3 diagrams. The implementation runs in one SQL Server database. The five services describe a proposed deployment. The included grids and log come from a local SQL Server 2025 Developer run on 20 December 2026 (Cairo).

## Reproduce in five steps

1. Extract the ZIP and open PowerShell in FoodFactoryTraceability_Final. Keep the numbered directories together.
2. Check that SQL Server is running, sqlcmd is on PATH and the Windows account can create a database. The runner uses Windows authentication and trusts the local server certificate.
3. Run `powershell -NoProfile -ExecutionPolicy Bypass -File .\4_Data_and_Queries\RUN_ALL.ps1 -Server localhost`. Substitute your instance name if necessary.
4. Open [the execution log](4_Data_and_Queries/Results/RUN_LOG.txt) and check the database name, 25 row totals and the last line. The included run completed 86 checks with zero failures. A new run creates another uniquely named database and replaces the local exports and log.
5. Use [the results index](4_Data_and_Queries/Results/QUERY_RESULTS.md) to compare Q01 with Q05. Skip the parameter comment line when importing CSV. Q01 has a separate loose-pack grid.

## Run order

| Step | File |
| --- | --- |
| 1 | [2_Database_Design/SQL/01_Create_Database.sql](2_Database_Design/SQL/01_Create_Database.sql) |
| 2 | [2_Database_Design/SQL/02_Create_Tables.sql](2_Database_Design/SQL/02_Create_Tables.sql) |
| 3 | [2_Database_Design/SQL/03_Integrity_Procedures_Triggers.sql](2_Database_Design/SQL/03_Integrity_Procedures_Triggers.sql) |
| 4 | [2_Database_Design/SQL/04_Verify_Schema.sql](2_Database_Design/SQL/04_Verify_Schema.sql) |
| 5 | [4_Data_and_Queries/SQL/05_Load_Sample_Data.sql](4_Data_and_Queries/SQL/05_Load_Sample_Data.sql) |
| 6 | [4_Data_and_Queries/SQL/06_Validate_Sample_Data.sql](4_Data_and_Queries/SQL/06_Validate_Sample_Data.sql) |
| 7 | [4_Data_and_Queries/SQL/07_Integrity_Tests.sql](4_Data_and_Queries/SQL/07_Integrity_Tests.sql) |
| 8 | [4_Data_and_Queries/SQL/08_Queries.sql](4_Data_and_Queries/SQL/08_Queries.sql) |
| 9 | [4_Data_and_Queries/SQL/09_Readiness_Check.sql](4_Data_and_Queries/SQL/09_Readiness_Check.sql) |
| 10 | [4_Data_and_Queries/SQL/10_Smoke_Tests.sql](4_Data_and_Queries/SQL/10_Smoke_Tests.sql) |
| 11 | [4_Data_and_Queries/SQL/11_Demo_All_In_One.sql](4_Data_and_Queries/SQL/11_Demo_All_In_One.sql) |

The runner executes 01 through 10. It uses sqlcmd for setup and checks and the Windows .NET SQL client for typed result grids in 08. Script 11 is a separate classroom shortcut. It includes the same ten sources and prints the grids. From 4_Data_and_Queries/SQL use `sqlcmd -S localhost -E -C -I -b -d master -v FactoryDB=FoodFactoryTraceability_Demo01 -i 11_Demo_All_In_One.sql` with an unused name. Existing databases are refused. Use only isolated teaching databases. Rollback tests can advance identity counters.

## Requirement map

| Requirement | Location |
| --- | --- |
| Business story and 18 assumed answers | [1_Solution_Document/Solution_Document.pdf](1_Solution_Document/Solution_Document.pdf) |
| 18 definitions | [1_Solution_Document/Entity_Definitions.md](1_Solution_Document/Entity_Definitions.md) |
| 24 two-way relationships | [1_Solution_Document/Relationships.md](1_Solution_Document/Relationships.md) |
| Decisions and alternatives | [1_Solution_Document/Solution_Document.docx](1_Solution_Document/Solution_Document.docx) |
| Yield rule and controls | [1_Solution_Document/Business_Rules.md](1_Solution_Document/Business_Rules.md) |
| Conceptual model | [2_Database_Design/Diagrams/Conceptual_ERD.pdf](2_Database_Design/Diagrams/Conceptual_ERD.pdf) |
| Logical model | [2_Database_Design/Diagrams/Logical_ERD.pdf](2_Database_Design/Diagrams/Logical_ERD.pdf) |
| Relational notation | [2_Database_Design/Relational_Schema.pdf](2_Database_Design/Relational_Schema.pdf) |
| Column dictionary | [2_Database_Design/Data_Dictionary.csv](2_Database_Design/Data_Dictionary.csv) |
| Two worked normalizations | [2_Database_Design/Normalization.pdf](2_Database_Design/Normalization.pdf) |
| Schema and keys | [2_Database_Design/SQL/02_Create_Tables.sql](2_Database_Design/SQL/02_Create_Tables.sql) |
| Triggers and procedure | [2_Database_Design/SQL/03_Integrity_Procedures_Triggers.sql](2_Database_Design/SQL/03_Integrity_Procedures_Triggers.sql) |
| Problems and evidence | [3_Problems_Faced/Problems_Faced.pdf](3_Problems_Faced/Problems_Faced.pdf) |
| Sample cases | [4_Data_and_Queries/Sample_Data_Manifest.md](4_Data_and_Queries/Sample_Data_Manifest.md) |
| 15 main tables and chronology | [4_Data_and_Queries/SQL/06_Validate_Sample_Data.sql](4_Data_and_Queries/SQL/06_Validate_Sample_Data.sql) |
| Integrity and cycle tests | [4_Data_and_Queries/SQL/07_Integrity_Tests.sql](4_Data_and_Queries/SQL/07_Integrity_Tests.sql) |
| Eight traceability queries | [4_Data_and_Queries/SQL/08_Queries.sql](4_Data_and_Queries/SQL/08_Queries.sql) |
| Complete results | [4_Data_and_Queries/Results/QUERY_RESULTS.md](4_Data_and_Queries/Results/QUERY_RESULTS.md) |
| Object counts and test log | [4_Data_and_Queries/Results/RUN_LOG.txt](4_Data_and_Queries/Results/RUN_LOG.txt) |
| Five-service design and critical flow | [5_Bonus_System_Design/Bonus_System_Design.pdf](5_Bonus_System_Design/Bonus_System_Design.pdf) |
| Individual discussion | [6_Defence_Prep/Discussion_Guide.md](6_Defence_Prep/Discussion_Guide.md) |
| Rule changes | [6_Defence_Prep/Surprise_Change_Playbook.md](6_Defence_Prep/Surprise_Change_Playbook.md) |
| Roles | [6_Defence_Prep/Team_Roles.md](6_Defence_Prep/Team_Roles.md) |
| Historical captures | [Evidence/Evidence_Register.md](Evidence/Evidence_Register.md) |

The editable diagrams sit beside the PDFs. Detail_Views contains the original partial drawings for historical context. See [the change log](CHANGELOG.md) and [coverage table](REQUIREMENTS_TRACEABILITY.md).
