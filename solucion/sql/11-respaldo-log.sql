USE TiendaVentas;
GO

DECLARE @id_venta INT;
EXEC dbo.usp_registrar_venta
    @id_cliente = 4, @id_usuario = 3, @id_producto = 4, @cantidad = 3, @id_venta = @id_venta OUTPUT;
SELECT @id_venta AS venta_nueva;
GO

USE master;
GO

BACKUP LOG TiendaVentas
TO DISK = N'C:\SQLBackup\TiendaVentas_log.trn'
WITH INIT, CHECKSUM, COMPRESSION, STATS = 25, NAME = N'TiendaVentas log';
GO

-- Opciones configuradas:
-- ----------------------
-- BACKUP LOG -> guarda las transacciones desde la ultima copia de log
-- sin ventas despues de esta copia -> la restauracion de 12 coincide con el origen
-- extension .trn -> convencion para copias de log
-- INIT, CHECKSUM y COMPRESSION -> como en las otras copias
