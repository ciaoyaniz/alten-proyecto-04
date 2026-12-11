USE TiendaVentas;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.categorias)
BEGIN
    INSERT INTO dbo.categorias (nombre)
    VALUES (N'Bebidas'), (N'Snacks'), (N'Limpieza'), (N'Papeleria');

    INSERT INTO dbo.productos (id_categoria, nombre, precio, stock)
    VALUES
        (1, N'Agua mineral 1,5 L', 0.60, 120),
        (1, N'Cola 33 cl',         1.20,  90),
        (1, N'Zumo de naranja 1 L', 1.85, 60),
        (1, N'Cerveza sin alcohol', 0.95, 75),
        (2, N'Patatas fritas 150 g', 1.75, 50),
        (2, N'Frutos secos 200 g',   2.90, 40),
        (2, N'Galletas de avena',    1.60, 8),
        (3, N'Lejia 2 L',            1.10, 35),
        (3, N'Detergente 3 L',       6.50, 25),
        (4, N'Cuaderno A4',          2.20, 70),
        (4, N'Boligrafos pack 10',   3.40, 45),
        (4, N'Carpeta archivadora',  2.75, 5);

    INSERT INTO dbo.clientes (nombre, email, telefono)
    VALUES
        (N'Lucia Fernandez', N'lucia.fernandez@ejemplo.test', N'600111222'),
        (N'Marcos Vidal',    N'marcos.vidal@ejemplo.test',    N'600222333'),
        (N'Elena Ortega',    N'elena.ortega@ejemplo.test',    NULL),
        (N'Pablo Navarro',   N'pablo.navarro@ejemplo.test',   N'600444555'),
        (N'Sara Molina',     N'sara.molina@ejemplo.test',     N'600555666'),
        (N'Hugo Prieto',     N'hugo.prieto@ejemplo.test',     NULL),
        (N'Irene Campos',    N'irene.campos@ejemplo.test',    N'600777888'),
        (N'Diego Ramos',     N'diego.ramos@ejemplo.test',     N'600888999');

    INSERT INTO dbo.usuarios (usuario, clave_hash, rol)
    VALUES (N'ciaoyaniz', 0x00, N'admin'),
           (N'vendedor1', 0x00, N'vendedor'),
           (N'vendedor2', 0x00, N'vendedor');

    UPDATE dbo.usuarios
    SET clave_hash = HASHBYTES('SHA2_256', sal + CRYPT_GEN_RANDOM(32));

    INSERT INTO dbo.ventas (id_cliente, id_usuario, fecha)
    VALUES
        (1, 2, '2026-10-01T10:15:00'),
        (2, 2, '2026-10-02T11:40:00'),
        (3, 3, '2026-10-03T09:05:00'),
        (1, 3, '2026-10-05T17:30:00'),
        (4, 2, '2026-10-06T12:10:00'),
        (5, 3, '2026-10-07T18:45:00'),
        (2, 2, '2026-10-08T10:00:00'),
        (6, 3, '2026-10-09T13:20:00');

    INSERT INTO dbo.detalle_ventas (id_venta, id_producto, cantidad, precio_unit)
    SELECT d.id_venta, d.id_producto, d.cantidad, p.precio
    FROM (VALUES
        (1, 1, 6), (1, 5, 2), (1, 10, 1),
        (2, 2, 4), (2, 6, 1),
        (3, 8, 2), (3, 9, 1),
        (4, 3, 3), (4, 5, 1),
        (5, 11, 2), (5, 12, 1),
        (6, 4, 6), (6, 7, 2),
        (7, 1, 12), (7, 2, 6),
        (8, 10, 3), (8, 11, 1)
    ) AS d (id_venta, id_producto, cantidad)
    JOIN dbo.productos AS p ON p.id_producto = d.id_producto;

    UPDATE v
    SET total = s.importe
    FROM dbo.ventas AS v
    JOIN (SELECT id_venta, SUM(cantidad * precio_unit) AS importe
          FROM dbo.detalle_ventas
          GROUP BY id_venta) AS s ON s.id_venta = v.id_venta;
END
ELSE
    PRINT N'Los datos ya estan cargados';
GO

SELECT
    (SELECT COUNT(*) FROM dbo.categorias)     AS categorias,
    (SELECT COUNT(*) FROM dbo.productos)      AS productos,
    (SELECT COUNT(*) FROM dbo.clientes)       AS clientes,
    (SELECT COUNT(*) FROM dbo.usuarios)       AS usuarios,
    (SELECT COUNT(*) FROM dbo.ventas)         AS ventas,
    (SELECT COUNT(*) FROM dbo.detalle_ventas) AS lineas;
GO

-- Opciones configuradas:
-- ----------------------
-- IF NOT EXISTS (...) -> solo carga los datos una vez
-- ids sin escribir en INSERT -> IDENTITY numera desde 1 en el orden del script
-- clave_hash 0x00 y UPDATE -> hash de una clave aleatoria que nadie conoce
-- precio_unit desde productos -> la linea guarda el precio del momento
-- clientes 7 y 8 sin ventas -> sirven para la prueba de DELETE
-- UPDATE con SUM -> calcula total de cada venta
