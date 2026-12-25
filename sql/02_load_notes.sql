-- =============================================================================
-- Hospital Patient Flow Analysis - Data Load Notes (T-SQL)
-- Replace <project_folder> with your local clone folder path when executing.
-- =============================================================================

BULK INSERT dbo.departments
FROM '<project_folder>\data\processed\departments.csv'
WITH (FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK);
GO

BULK INSERT dbo.time_slots
FROM '<project_folder>\data\processed\time_slots.csv'
WITH (FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK);
GO

BULK INSERT dbo.patients_anon
FROM '<project_folder>\data\processed\patients_anon.csv'
WITH (FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK);
GO

BULK INSERT dbo.appointments
FROM '<project_folder>\data\processed\appointments.csv'
WITH (FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK);
GO

SELECT 'departments' AS table_name, COUNT(*) AS row_count FROM dbo.departments
UNION ALL SELECT 'time_slots', COUNT(*) FROM dbo.time_slots
UNION ALL SELECT 'patients_anon', COUNT(*) FROM dbo.patients_anon
UNION ALL SELECT 'appointments', COUNT(*) FROM dbo.appointments;
GO
