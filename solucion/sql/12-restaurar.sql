USE master;
GO

DROP DATABASE IF EXISTS TiendaVentas_restaurada;
GO

DECLARE @datos NVARCHAR(260) = CONVERT(NVARCHAR(260), SERVERPROPERTY('InstanceDefaultDataPath'));
DECLARE @mdf NVARCHAR(260) = @datos + N'TiendaVentas_restaurada.mdf';
DECLARE @ldf NVARCHAR(260) = @datos + N'TiendaVentas_restaurada_log.ldf';

RESTORE DATABASE TiendaVentas_restaurada
FROM DISK = N'C:\SQLBackup\TiendaVentas_completo.bak'
WITH MOVE N'TiendaVentas' TO @mdf, MOVE N'TiendaVentas_log' TO @ldf, NORECOVERY, STATS = 25;

RESTORE DATABASE TiendaVentas_restaurada
FROM DISK = N'C:\SQLBackup\TiendaVentas_diferencial.bak'
WITH NORECOVERY, STATS = 25;

RESTORE LOG TiendaVentas_restaurada
FROM DISK = N'C:\SQLBackup\TiendaVentas_log.trn'
WITH RECOVERY, STATS = 25;
GO

SELECT
    (SELECT COUNT(*) FROM TiendaVentas.dbo.ventas)           AS ventas_origen,
    (SELECT COUNT(*) FROM TiendaVentas_restaurada.dbo.ventas) AS ventas_restauradas;
GO

DROP DATABASE TiendaVentas_restaurada;
GO

-- Opciones configuradas:
-- ----------------------
-- base con otro nombre -> la restauracion no toca TiendaVentas
-- InstanceDefaultDataPath y MOVE -> los archivos nuevos no pisan los originales
-- NORECOVERY en completa y diferencial -> deja la base abierta a mas copias
-- RESTORE LOG ... RECOVERY -> cierra la cadena y deja la base en uso
-- SELECT de ventas -> origen y restaurada tienen que dar el mismo numero
-- DROP DATABASE final -> no deja una copia sobrando en el servidor
