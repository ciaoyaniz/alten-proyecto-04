# PASO 2: Crear base y tablas

Todo este paso lo hago en `vm-win-sql01` desde SSMS. Los scripts T-SQL están en la carpeta compartida y los abro desde ahí con **Archivo > Abrir > Archivo...** en `\\vmware-host\Shared Folders\alten-proyecto-04\sql\`. Los ejecuto con **Ejecutar** (`F5`) y con la conexión a `vm-win-sql01`.

## Crear la base de datos

Creo la base `TiendaVentas` desde cero con [01-crear-base.sql](../solucion/sql/01-crear-base.sql). Uso `CREATE DATABASE` sin opciones porque los archivos van a la ruta por defecto del servidor y el resto sale de la base `model`. El script comprueba antes si la base existe y por eso se puede repetir.

La consulta final tiene que enseñar `TiendaVentas` en estado `ONLINE`. El modelo de recuperación sale como `FULL` porque lo hereda de `model` y lo dejo así a propósito, ya que lo necesitan las copias de log del [PASO 4](04-vistas-procedimientos-respaldos.md) y el grupo de disponibilidad del [PASO 5](05-montar-alwayson.md).

## Diseñar las tablas

La base guarda seis cosas y cada una tiene su tabla: categorías, productos, clientes, usuarios del sistema, ventas y el detalle de cada venta.

![Modelo entidad-relación de TiendaVentas con seis tablas: clientes, ventas, usuarios, detalle_ventas, productos y categorias](../img/modelo-er-tiendaventas.svg)

> ***Diagrama 02:*** una venta es de un cliente y la registra un usuario, y el detalle une cada venta con los productos que lleva. Cada producto pertenece a una categoría.

Copio [02-crear-tablas.sql](../solucion/sql/02-crear-tablas.sql) y lo ejecuto. Borra las tablas si existen en orden inverso a sus claves y las vuelve a crear, así que se puede repetir mientras la base esté vacía.

Estas son las decisiones de diseño:

| Decisión | Motivo |
|---|---|
| Claves `INT IDENTITY(1,1)` | El motor numera solo y no hace falta que la aplicación invente ids |
| `NVARCHAR` en los textos | Admite tildes y cualquier idioma |
| `DECIMAL(10,2)` para el dinero | Es exacto y `FLOAT` redondea |
| `UNIQUE` en `email`, `usuario` y `categorias.nombre` | No se repiten |
| `CHECK` en precio, stock y cantidad | No se aceptan importes ni cantidades negativas |
| `detalle_ventas` con clave compuesta `(id_venta, id_producto)` | Un producto sale una sola vez por venta |

Una cosa distinta de lo habitual es la tabla `usuarios`. La contraseña nunca se guarda: se guarda su **hash** y ese hash es el resultado de pasar la contraseña por una función que no se puede deshacer. Delante de la contraseña pongo una **sal** aleatoria de 16 bytes para que dos usuarios con la misma contraseña no tengan el mismo hash. Calculo el hash con `HASHBYTES('SHA2_256', ...)` de la documentación de Microsoft. La sal se guarda en una columna propia porque hace falta para comprobar la contraseña después.

## Relacionar las tablas

Las relaciones ya van en el mismo script como claves foráneas con nombre (`FK_ventas_clientes`, `FK_detalle_ventas_productos`...). Les pongo nombre porque el mensaje de error de una clave foránea lo cita y así sé qué relación se ha roto en el [PASO 3](03-trabajar-registros.md).

Compruebo que están las cinco relaciones del diagrama y la clave primaria de cada tabla:

```sql
SELECT fk.name AS clave_foranea, OBJECT_NAME(fk.parent_object_id) AS tabla, OBJECT_NAME(fk.referenced_object_id) AS apunta_a
FROM sys.foreign_keys AS fk
ORDER BY tabla;
-- Tienen que salir cinco claves foráneas en productos, ventas (dos) y detalle_ventas (dos)
```

La última consulta del propio script también lista cada tabla con su número de columnas, y tienen que salir seis tablas.

Siguiente: [PASO 3: Trabajar con registros](03-trabajar-registros.md)
