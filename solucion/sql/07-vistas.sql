USE TiendaVentas;
GO

CREATE OR ALTER VIEW dbo.vw_detalle_ventas
AS
SELECT v.id_venta, v.fecha, cl.nombre AS cliente, p.nombre AS producto,
       d.cantidad, d.precio_unit, d.cantidad * d.precio_unit AS importe
FROM dbo.ventas AS v
JOIN dbo.clientes AS cl ON cl.id_cliente = v.id_cliente
JOIN dbo.detalle_ventas AS d ON d.id_venta = v.id_venta
JOIN dbo.productos AS p ON p.id_producto = d.id_producto;
GO

CREATE OR ALTER VIEW dbo.vw_ventas_por_cliente
AS
SELECT cl.id_cliente, cl.nombre AS cliente,
       COUNT(v.id_venta) AS ventas,
       ISNULL(SUM(v.total), 0) AS importe_total
FROM dbo.clientes AS cl
LEFT JOIN dbo.ventas AS v ON v.id_cliente = cl.id_cliente
GROUP BY cl.id_cliente, cl.nombre;
GO

CREATE OR ALTER VIEW dbo.vw_stock_bajo
AS
SELECT p.id_producto, p.nombre AS producto, c.nombre AS categoria, p.stock
FROM dbo.productos AS p
JOIN dbo.categorias AS c ON c.id_categoria = p.id_categoria
WHERE p.stock < 10;
GO

SELECT TOP (5) * FROM dbo.vw_detalle_ventas ORDER BY id_venta;
SELECT * FROM dbo.vw_ventas_por_cliente ORDER BY importe_total DESC;
SELECT * FROM dbo.vw_stock_bajo;
GO

-- Opciones configuradas:
-- ----------------------
-- CREATE OR ALTER VIEW -> crea la vista o la sustituye; se puede repetir
-- GO antes de cada vista -> CREATE VIEW tiene que ser la primera sentencia del lote
-- LEFT JOIN y ISNULL -> los clientes sin ventas salen con 0
-- vw_stock_bajo con stock < 10 -> avisa de lo que hay que reponer
-- SELECT finales -> comprueban que las tres vistas responden
