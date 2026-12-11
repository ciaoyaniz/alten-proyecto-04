USE TiendaVentas;
GO

SELECT p.id_producto, p.nombre, c.nombre AS categoria, p.precio, p.stock
FROM dbo.productos AS p
JOIN dbo.categorias AS c ON c.id_categoria = p.id_categoria
ORDER BY c.nombre, p.nombre;
GO

SELECT v.id_venta, v.fecha, cl.nombre AS cliente, u.usuario AS vendedor, v.total
FROM dbo.ventas AS v
JOIN dbo.clientes AS cl ON cl.id_cliente = v.id_cliente
JOIN dbo.usuarios AS u ON u.id_usuario = v.id_usuario
WHERE v.fecha >= '2026-10-05T00:00:00'
ORDER BY v.fecha;
GO

SELECT cl.nombre AS cliente, COUNT(v.id_venta) AS ventas, SUM(v.total) AS importe
FROM dbo.clientes AS cl
JOIN dbo.ventas AS v ON v.id_cliente = cl.id_cliente
GROUP BY cl.nombre
HAVING SUM(v.total) > 5
ORDER BY importe DESC;
GO

SELECT TOP (3) p.nombre, SUM(d.cantidad) AS unidades
FROM dbo.detalle_ventas AS d
JOIN dbo.productos AS p ON p.id_producto = d.id_producto
GROUP BY p.nombre
ORDER BY unidades DESC;
GO

SELECT cl.id_cliente, cl.nombre
FROM dbo.clientes AS cl
LEFT JOIN dbo.ventas AS v ON v.id_cliente = cl.id_cliente
WHERE v.id_venta IS NULL;
GO

-- Opciones configuradas:
-- ----------------------
-- JOIN -> cruza tablas por la clave foranea
-- WHERE sobre fecha con formato T -> literal ISO que no depende del idioma
-- GROUP BY y HAVING -> agrupa por cliente y filtra por el total del grupo
-- TOP (3) con ORDER BY -> los tres productos mas vendidos
-- LEFT JOIN y IS NULL -> clientes que nunca han comprado
