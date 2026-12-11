USE TiendaVentas;
GO

CREATE OR ALTER PROCEDURE dbo.usp_crear_usuario
    @usuario NVARCHAR(40),
    @contrasena NVARCHAR(100),
    @rol NVARCHAR(20) = N'vendedor'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @sal VARBINARY(16) = CRYPT_GEN_RANDOM(16);
    INSERT INTO dbo.usuarios (usuario, sal, clave_hash, rol)
    VALUES (@usuario, @sal,
            HASHBYTES('SHA2_256', @sal + CONVERT(VARBINARY(400), @contrasena)),
            @rol);
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_cambiar_contrasena
    @usuario NVARCHAR(40),
    @contrasena NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @sal VARBINARY(16) = CRYPT_GEN_RANDOM(16);
    UPDATE dbo.usuarios
    SET sal = @sal,
        clave_hash = HASHBYTES('SHA2_256', @sal + CONVERT(VARBINARY(400), @contrasena))
    WHERE usuario = @usuario;
    IF @@ROWCOUNT = 0
        THROW 50002, N'El usuario no existe', 1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_verificar_usuario
    @usuario NVARCHAR(40),
    @contrasena NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CASE WHEN EXISTS (
        SELECT 1 FROM dbo.usuarios
        WHERE usuario = @usuario
          AND activo = 1
          AND clave_hash = HASHBYTES('SHA2_256', sal + CONVERT(VARBINARY(400), @contrasena))
    ) THEN 1 ELSE 0 END AS acceso;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_registrar_venta
    @id_cliente INT,
    @id_usuario INT,
    @id_producto INT,
    @cantidad INT,
    @id_venta INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;

        UPDATE dbo.productos
        SET stock = stock - @cantidad
        WHERE id_producto = @id_producto AND stock >= @cantidad;
        IF @@ROWCOUNT = 0
            THROW 50001, N'Stock insuficiente o producto inexistente', 1;

        INSERT INTO dbo.ventas (id_cliente, id_usuario) VALUES (@id_cliente, @id_usuario);
        SET @id_venta = SCOPE_IDENTITY();

        INSERT INTO dbo.detalle_ventas (id_venta, id_producto, cantidad, precio_unit)
        SELECT @id_venta, id_producto, @cantidad, precio
        FROM dbo.productos
        WHERE id_producto = @id_producto;

        UPDATE dbo.ventas
        SET total = (SELECT SUM(cantidad * precio_unit) FROM dbo.detalle_ventas WHERE id_venta = @id_venta)
        WHERE id_venta = @id_venta;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_ventas_por_cliente
    @id_cliente INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT id_venta, fecha, producto, cantidad, precio_unit, importe
    FROM dbo.vw_detalle_ventas
    WHERE id_venta IN (SELECT id_venta FROM dbo.ventas WHERE id_cliente = @id_cliente)
    ORDER BY fecha, producto;
END;
GO

-- Opciones configuradas:
-- ----------------------
-- CREATE OR ALTER PROCEDURE -> crea o sustituye; se puede repetir
-- sal aleatoria y SHA2_256 -> la clave se guarda como hash con sal propia
-- CONVERT a VARBINARY(400) -> los mismos bytes al crear y al comprobar el hash
-- SET XACT_ABORT ON y TRY/CATCH -> un fallo deshace la venta entera
-- UPDATE ... AND stock >= @cantidad -> descuenta stock solo si hay
-- THROW 50001 y 50002 -> errores propios con numero mayor que 50000
-- SCOPE_IDENTITY() -> el id de la venta recien insertada
-- OUTPUT en @id_venta -> devuelve el id al que llama
