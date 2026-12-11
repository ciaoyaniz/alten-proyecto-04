USE TiendaVentas;
GO

DROP TABLE IF EXISTS dbo.detalle_ventas;
DROP TABLE IF EXISTS dbo.ventas;
DROP TABLE IF EXISTS dbo.productos;
DROP TABLE IF EXISTS dbo.categorias;
DROP TABLE IF EXISTS dbo.clientes;
DROP TABLE IF EXISTS dbo.usuarios;
GO

CREATE TABLE dbo.categorias (
    id_categoria INT IDENTITY(1,1) NOT NULL
        CONSTRAINT PK_categorias PRIMARY KEY,
    nombre NVARCHAR(40) NOT NULL
        CONSTRAINT UQ_categorias_nombre UNIQUE
);
GO

CREATE TABLE dbo.productos (
    id_producto INT IDENTITY(1,1) NOT NULL
        CONSTRAINT PK_productos PRIMARY KEY,
    id_categoria INT NOT NULL
        CONSTRAINT FK_productos_categorias REFERENCES dbo.categorias (id_categoria),
    nombre NVARCHAR(80) NOT NULL,
    precio DECIMAL(10,2) NOT NULL
        CONSTRAINT CK_productos_precio CHECK (precio >= 0),
    stock INT NOT NULL
        CONSTRAINT DF_productos_stock DEFAULT 0
        CONSTRAINT CK_productos_stock CHECK (stock >= 0)
);
GO

CREATE TABLE dbo.clientes (
    id_cliente INT IDENTITY(1,1) NOT NULL
        CONSTRAINT PK_clientes PRIMARY KEY,
    nombre NVARCHAR(80) NOT NULL,
    email NVARCHAR(120) NOT NULL
        CONSTRAINT UQ_clientes_email UNIQUE,
    telefono NVARCHAR(20) NULL,
    fecha_alta DATE NOT NULL
        CONSTRAINT DF_clientes_fecha_alta DEFAULT (CAST(SYSDATETIME() AS DATE))
);
GO

CREATE TABLE dbo.usuarios (
    id_usuario INT IDENTITY(1,1) NOT NULL
        CONSTRAINT PK_usuarios PRIMARY KEY,
    usuario NVARCHAR(40) NOT NULL
        CONSTRAINT UQ_usuarios_nombre UNIQUE,
    sal VARBINARY(16) NOT NULL
        CONSTRAINT DF_usuarios_sal DEFAULT CRYPT_GEN_RANDOM(16),
    clave_hash VARBINARY(32) NOT NULL,
    rol NVARCHAR(20) NOT NULL
        CONSTRAINT CK_usuarios_rol CHECK (rol IN (N'admin', N'vendedor')),
    activo BIT NOT NULL
        CONSTRAINT DF_usuarios_activo DEFAULT 1
);
GO

CREATE TABLE dbo.ventas (
    id_venta INT IDENTITY(1,1) NOT NULL
        CONSTRAINT PK_ventas PRIMARY KEY,
    id_cliente INT NOT NULL
        CONSTRAINT FK_ventas_clientes REFERENCES dbo.clientes (id_cliente),
    id_usuario INT NOT NULL
        CONSTRAINT FK_ventas_usuarios REFERENCES dbo.usuarios (id_usuario),
    fecha DATETIME2(0) NOT NULL
        CONSTRAINT DF_ventas_fecha DEFAULT SYSDATETIME(),
    total DECIMAL(12,2) NOT NULL
        CONSTRAINT DF_ventas_total DEFAULT 0
);
GO

CREATE TABLE dbo.detalle_ventas (
    id_venta INT NOT NULL
        CONSTRAINT FK_detalle_ventas_ventas REFERENCES dbo.ventas (id_venta),
    id_producto INT NOT NULL
        CONSTRAINT FK_detalle_ventas_productos REFERENCES dbo.productos (id_producto),
    cantidad INT NOT NULL
        CONSTRAINT CK_detalle_ventas_cantidad CHECK (cantidad > 0),
    precio_unit DECIMAL(10,2) NOT NULL,
    CONSTRAINT PK_detalle_ventas PRIMARY KEY (id_venta, id_producto)
);
GO

SELECT t.name AS tabla, COUNT(c.column_id) AS columnas
FROM sys.tables AS t
JOIN sys.columns AS c ON c.object_id = t.object_id
GROUP BY t.name
ORDER BY t.name;
GO

-- Opciones configuradas:
-- ----------------------
-- DROP TABLE IF EXISTS en orden inverso -> se puede repetir sin romper las claves
-- IDENTITY(1,1) -> el motor numera las claves primarias
-- NVARCHAR -> admite tildes y caracteres de cualquier idioma
-- DECIMAL(10,2) -> dinero exacto, sin los redondeos de FLOAT
-- UNIQUE en email y usuario -> no se repiten
-- CHECK en precio, stock y cantidad -> nada de importes negativos
-- sal aleatoria y clave_hash -> la contrasena nunca se guarda en claro
-- PRIMARY KEY (id_venta, id_producto) -> un producto una vez por venta
