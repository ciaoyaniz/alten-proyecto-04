# PASO 4: Vistas, procedimientos y respaldos

Todo este paso lo hago en SSMS sobre `vm-win-sql01`. Añade a `TiendaVentas` las vistas y los procedimientos de la aplicación y las tres copias de seguridad básicas con su restauración.

## Crear las vistas

Una **vista** es una consulta guardada con nombre que se usa como si fuera una tabla. Abro y ejecuto [07-vistas.sql](../solucion/sql/07-vistas.sql) y crea tres:

| Vista | Qué devuelve |
|---|---|
| `vw_detalle_ventas` | Cada línea de venta con el cliente, el producto y el importe |
| `vw_ventas_por_cliente` | El número de ventas y el importe total de cada cliente, con 0 para los que no han comprado |
| `vw_stock_bajo` | Los productos con menos de 10 unidades |

Usa `CREATE OR ALTER VIEW` y un `GO` antes de cada una porque `CREATE VIEW` tiene que ser la primera sentencia del lote. Los tres `SELECT` del final comprueban que responden y `vw_stock_bajo` tiene que salir vacía porque el [PASO 3](03-trabajar-registros.md) repuso el stock.

## Crear los procedimientos

Un **procedimiento almacenado** es código T-SQL guardado en la base que la aplicación llama por su nombre. Ejecuto [08-procedimientos.sql](../solucion/sql/08-procedimientos.sql) con cinco:

| Procedimiento | Para qué |
|---|---|
| `usp_crear_usuario` | Da de alta un usuario con la contraseña ya convertida en hash con su sal |
| `usp_cambiar_contrasena` | Cambia la contraseña con una sal nueva |
| `usp_verificar_usuario` | Devuelve 1 si el usuario está activo y la contraseña coincide con el hash |
| `usp_registrar_venta` | Descuenta el stock, crea la venta y su línea y calcula el total, todo en una transacción |
| `usp_ventas_por_cliente` | Lista las líneas de las ventas de un cliente |

`usp_registrar_venta` hace el `UPDATE` del stock con `AND stock >= @cantidad` y si no toca ninguna fila lanza un error propio. Así nunca se vende más de lo que hay. El `TRY/CATCH` con `XACT_ABORT` deshace todo si algo falla.

Pongo contraseña a `vendedor1` del PASO 3 tecleándola en la ventana de consulta y no en un archivo:

```sql
EXEC dbo.usp_cambiar_contrasena @usuario = N'vendedor1', @contrasena = N'ESCRIBO-AQUI-LA-CLAVE';
-- Cambia la clave de vendedor1: la clave solo existe en esta ventana
EXEC dbo.usp_verificar_usuario @usuario = N'vendedor1', @contrasena = N'ESCRIBO-AQUI-LA-CLAVE';
-- Tiene que devolver acceso = 1 y con otra clave acceso = 0
```

> [!warning] La contraseña no se guarda en ningún archivo
> Después de probar cierro la ventana sin guardarla y sin copiar la clave a ningún sitio.

## Respaldos de la base

> [!info] Cómo encadena SQL Server las copias
> El motor escribe cada cambio primero en el **log de transacciones** y después en el archivo de datos. En modelo de recuperación `FULL` el log no se vacía hasta que se hace una copia de él. La **copia completa** guarda toda la base. La **diferencial** guarda solo lo que cambió desde la última completa y la **de log** guarda las transacciones desde la copia de log anterior. Para restaurar se aplica la completa y la diferencial más reciente y después los logs que haya, y por eso las dos primeras se restauran con `NORECOVERY`: dejan la base abierta a más copias hasta que la última se restaura con `RECOVERY`.

Las copias van a `C:\SQLBackup` de `vm-win-sql01`. Creo la carpeta y le doy permisos de modificar a `LAB\svc-sql` porque es la cuenta que escribe:

```powershell
icacls C:\SQLBackup /grant "LAB\svc-sql:(OI)(CI)M"
# Deja que la cuenta del motor escriba y borre en la carpeta y en lo que contiene
```

Ejecuto en orden:

1. [09-respaldo-completo.sql](../solucion/sql/09-respaldo-completo.sql) pone el modelo `FULL`, hace la copia con `CHECKSUM` y `COMPRESSION` y la comprueba con `RESTORE VERIFYONLY` y esa comprobación lee el archivo sin restaurarlo.
2. [10-respaldo-diferencial.sql](../solucion/sql/10-respaldo-diferencial.sql) registra antes una venta con el procedimiento para tener un cambio que guardar y hace la copia con `DIFFERENTIAL`.
3. [11-respaldo-log.sql](../solucion/sql/11-respaldo-log.sql) registra otra venta y hace la copia de log. Después no hago ninguna venta más para que la restauración coincida con el origen.

Tienen que aparecer `TiendaVentas_completo.bak`, `TiendaVentas_diferencial.bak` y `TiendaVentas_log.trn` en la carpeta.

## Restaurar la copia

Una copia que no se ha restaurado no vale. No restauro sobre la propia `TiendaVentas` porque SQL Server pide copiar antes el final del log para no perder lo último que se hizo, y forzarlo con `WITH REPLACE` sobrescribiría la base que más adelante va a formar el grupo de disponibilidad. Por eso restauro la cadena en una base con otro nombre.

El script [12-restaurar.sql](../solucion/sql/12-restaurar.sql) la restaura en `TiendaVentas_restaurada`. Los archivos nuevos van a la ruta por defecto con `MOVE` para no pisar los originales.

![Orden de restauración de TiendaVentas con la completa y la diferencial en NORECOVERY y el log en RECOVERY](../img/restaurar-cadena.svg)

> ***Diagrama 03:*** la completa y la diferencial se restauran con `NORECOVERY` y solo el log cierra la cadena con `RECOVERY`. Si se cierra antes ya no se pueden aplicar más copias.

La consulta final compara las ventas de la base original y las de la restaurada y tienen que dar el mismo número. Después el script borra la base de prueba para no dejar una copia sobrando.

Siguiente: [PASO 5: Montar AlwaysOn](05-montar-alwayson.md)
