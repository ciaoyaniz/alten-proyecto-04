USE master;
GO

IF DB_ID(N'TiendaVentas') IS NULL
    CREATE DATABASE TiendaVentas;
GO

SELECT name, state_desc, recovery_model_desc, collation_name
FROM sys.databases
WHERE name = N'TiendaVentas';
GO

-- Opciones configuradas:
-- ----------------------
-- IF DB_ID(...) IS NULL -> solo crea la base si no existe; se puede repetir
-- CREATE DATABASE sin opciones -> archivos en la ruta por defecto, copia de model
-- SELECT final -> muestra estado, modelo de recuperacion y collation
