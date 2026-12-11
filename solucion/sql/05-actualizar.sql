USE TiendaVentas;
GO

UPDATE dbo.productos
SET precio = 1.30
OUTPUT inserted.id_producto, inserted.nombre, deleted.precio AS precio_antes, inserted.precio AS precio_ahora
WHERE nombre = N'Cola 33 cl';
GO

UPDATE dbo.productos
SET stock = 40
OUTPUT inserted.id_producto, inserted.nombre, deleted.stock AS stock_antes, inserted.stock AS stock_ahora
WHERE stock < 10;
GO

UPDATE dbo.clientes
SET telefono = N'600999000'
OUTPUT inserted.id_cliente, inserted.nombre, inserted.telefono
WHERE email = N'elena.ortega@ejemplo.test';
GO

UPDATE dbo.usuarios
SET activo = 0
OUTPUT inserted.id_usuario, inserted.usuario, inserted.activo
WHERE usuario = N'vendedor2';
GO

-- Opciones configuradas:
-- ----------------------
-- SET con valores fijos -> repetir el script deja el mismo resultado
-- OUTPUT inserted y deleted -> muestra el valor antes y despues
-- WHERE en cada UPDATE -> sin el se cambiarian todas las filas
-- stock < 10 -> repone solo lo que esta bajo
