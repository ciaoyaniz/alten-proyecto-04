USE TiendaVentas;
GO

DECLARE @id_venta INT;
EXEC dbo.usp_registrar_venta
    @id_cliente = 2, @id_usuario = 2, @id_producto = 3, @cantidad = 2, @id_venta = @id_venta OUTPUT;
SELECT @id_venta AS venta_nueva;
GO

USE master;
GO

BACKUP DATABASE TiendaVentas
TO DISK = N'C:\SQLBackup\TiendaVentas_diferencial.bak'
WITH DIFFERENTIAL, INIT, CHECKSUM, COMPRESSION, STATS = 25, NAME = N'TiendaVentas diferencial';
GO

-- Opciones configuradas:
-- ----------------------
-- usp_registrar_venta antes de la copia -> deja un cambio que guardar
-- DIFFERENTIAL -> solo lo cambiado desde la ultima copia completa
-- INIT y CHECKSUM -> como en la copia completa
