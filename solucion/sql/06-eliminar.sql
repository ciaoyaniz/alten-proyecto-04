USE TiendaVentas;
GO

DELETE FROM dbo.clientes
OUTPUT deleted.id_cliente, deleted.nombre
WHERE id_cliente = 8
  AND NOT EXISTS (SELECT 1 FROM dbo.ventas AS v WHERE v.id_cliente = 8);
GO

SET XACT_ABORT ON;
BEGIN TRANSACTION;
    DELETE FROM dbo.detalle_ventas
    OUTPUT deleted.id_venta, deleted.id_producto, deleted.cantidad
    WHERE id_venta = 8;

    DELETE FROM dbo.ventas
    OUTPUT deleted.id_venta, deleted.id_cliente, deleted.total
    WHERE id_venta = 8;
COMMIT TRANSACTION;
GO

SELECT
    (SELECT COUNT(*) FROM dbo.clientes)       AS clientes,
    (SELECT COUNT(*) FROM dbo.ventas)         AS ventas,
    (SELECT COUNT(*) FROM dbo.detalle_ventas) AS lineas;
GO

-- Opciones configuradas:
-- ----------------------
-- NOT EXISTS en el DELETE de clientes -> solo borra si no tiene ventas
-- detalle_ventas antes que ventas -> la clave foranea obliga a ese orden
-- BEGIN TRANSACTION y COMMIT -> la venta se borra entera o no se borra
-- SET XACT_ABORT ON -> un error deshace toda la transaccion
-- OUTPUT deleted -> muestra lo que se ha borrado
