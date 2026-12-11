# PASO 3: Trabajar con registros

Todo este paso lo hago en SSMS sobre `vm-win-sql01` con los datos de `TiendaVentas`: insertar, consultar, actualizar y eliminar. Cada operación tiene su script y se ejecutan en este orden.

## Insertar registros

Abro [03-insertar-datos.sql](../solucion/sql/03-insertar-datos.sql) y lo ejecuto. Carga 4 categorías, 12 productos, 8 clientes, 3 usuarios, 8 ventas y 17 líneas de detalle. Solo carga los datos si las tablas están vacías y por eso se puede repetir.

El script no escribe los ids porque `IDENTITY` los numera desde 1 en el orden de los `INSERT`. Por eso las ventas se refieren a los clientes y productos por ese número. El precio de cada línea se copia de `productos` en el momento de insertar y así un cambio de precio posterior no altera las ventas antiguas. Los clientes 7 y 8 no tienen ventas a propósito, porque los uso en el borrado.

Las contraseñas de los tres usuarios no existen: se guarda el hash de un valor aleatorio que nadie ve. Las cambio con un procedimiento en el [PASO 4](04-vistas-procedimientos-respaldos.md) y así no escribo ninguna contraseña en un archivo.

La última consulta del script cuenta las filas de cada tabla y tiene que salir `4, 12, 8, 3, 8, 17`.

## Consultar registros

Ejecuto [04-consultar.sql](../solucion/sql/04-consultar.sql) y tiene cinco consultas:

- Los productos con su categoría, con un `JOIN`.
- Las ventas desde el 5 de octubre con su cliente y su vendedor, con tres `JOIN`.
- El importe por cliente con `GROUP BY` y `HAVING` para filtrar por el total del grupo.
- Los tres productos más vendidos con `TOP (3)`.
- Los clientes que nunca han comprado con un `LEFT JOIN` y `IS NULL`.

La última tiene que devolver solo a Irene Campos y a Diego Ramos porque son los clientes 7 y 8.

## Actualizar registros

Ejecuto [05-actualizar.sql](../solucion/sql/05-actualizar.sql). Cambia el precio de la cola, repone el stock de los productos con menos de 10 unidades, cambia un teléfono y desactiva a `vendedor2`. Cada `UPDATE` lleva `OUTPUT` para ver el valor antes y después y un `WHERE` porque sin él cambiaría todas las filas. Los valores son fijos y así repetir el script no vuelve a subir el precio.

## Eliminar registros

Antes de ejecutar el script pruebo lo que no se puede hacer: borrar un cliente con ventas.

```sql
DELETE FROM dbo.clientes WHERE id_cliente = 1;
-- Tiene que fallar con un conflicto con la restricción REFERENCE FK_ventas_clientes
```

SQL Server lo rechaza porque las ventas 1 y 4 apuntan a ese cliente y no deja ventas huérfanas. Por eso el script borra solo lo que no tiene hijos.

Ejecuto [06-eliminar.sql](../solucion/sql/06-eliminar.sql). Borra el cliente 8 porque no tiene ventas y después la venta 8. La venta se borra en dos sentencias dentro de una transacción: primero las líneas de `detalle_ventas` y después la fila de `ventas`, porque la clave foránea obliga a ese orden. Con `SET XACT_ABORT ON` cualquier error deshace las dos y la venta no queda a medias.

La consulta final tiene que dar 7 clientes, 7 ventas y 15 líneas.

Siguiente: [PASO 4: Vistas, procedimientos y respaldos](04-vistas-procedimientos-respaldos.md)
