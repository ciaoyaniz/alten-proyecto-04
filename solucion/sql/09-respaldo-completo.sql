USE master;
GO

ALTER DATABASE TiendaVentas SET RECOVERY FULL;
GO

BACKUP DATABASE TiendaVentas
TO DISK = N'C:\SQLBackup\TiendaVentas_completo.bak'
WITH INIT, CHECKSUM, COMPRESSION, STATS = 25, NAME = N'TiendaVentas completo';
GO

RESTORE VERIFYONLY
FROM DISK = N'C:\SQLBackup\TiendaVentas_completo.bak'
WITH CHECKSUM;
GO

-- Opciones configuradas:
-- ----------------------
-- SET RECOVERY FULL -> sin el no hay copias de log ni grupo de disponibilidad
-- INIT -> sobrescribe el archivo en lugar de apilar copias
-- CHECKSUM -> detecta paginas danadas al copiar y al verificar
-- COMPRESSION -> copia mas pequena; Developer la admite
-- RESTORE VERIFYONLY -> comprueba que el archivo se puede leer, no lo restaura
