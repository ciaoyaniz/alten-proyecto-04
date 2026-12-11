# PASO 8: Comprobar el proyecto

Este paso lo hago en `vm-win-sql01`. Cierro el proyecto con la comprobación final: dónde está cada secreto, el script de comprobación y los criterios de la consigna.

## Comprobación final

### Dónde está cada secreto

| Secreto | Dónde está | Dónde NO está |
|---|---|---|
| Contraseña de `LAB\svc-sql` | Active Directory y las dos instalaciones de SQL Server | En ningún archivo |
| Contraseña de `sa` | La instalación de cada nodo | En ningún archivo |
| Contraseña de `zbx_monitor` | El login de cada nodo y la macro secreta de Zabbix | En ningún archivo ni en el MSI |
| Contraseñas de los usuarios de `TiendaVentas` | Solo su hash con sal en `usuarios` | En ninguna tabla ni script |

### El script de comprobación

En `vm-win-sql01` lanzo [comprobar-proyecto.ps1](../solucion/scripts/comprobar-proyecto.ps1):

```powershell
powershell -ExecutionPolicy Bypass -File "\\vmware-host\Shared Folders\alten-proyecto-04\scripts\comprobar-proyecto.ps1"
# Escribe OK o FALLO por cada punto y termina con código 1 si alguno falla
```

Comprueba el servicio de SQL Server, los dos nodos del clúster y el tipo de quórum. También prueba el puerto `1433` del listener y que lleva a la principal. Además mira que las dos réplicas están sanas y que `TiendaVentas` responde por el listener.

### Resiliencia

Las tres pruebas del [PASO 6](06-probar-failover.md) demuestran que la base sigue disponible por el mismo nombre y el bucle del usuario de Ventas mide cuántos segundos dura el corte para un cliente. Las copias del [PASO 4](04-vistas-procedimientos-respaldos.md) cubren lo que el grupo no cubre: un `DELETE` mal hecho se replica a la secundaria y solo se arregla con una restauración.

### Resultado final

La base `TiendaVentas` está en `ag-ventas` con dos nodos sincronizados y se entra siempre por `pro04-ventas-lsn`. Cuando cae el servidor principal el otro toma el relevo y las ventas siguen ahí.

### README de la solución

La carpeta `solucion/` lleva su [README.md](../solucion/README.md) con la tabla de los archivos y el orden de ejecución.

### Criterios de aceptación

| Criterio del enunciado | Cómo lo comprobé |
|---|---|
| SQL Server 2019 y SSMS instalados y configurados | `SELECT @@VERSION` en cada nodo y SSMS conectado, [PASO 1](01-instalar-sql-server.md) |
| Base de datos creada desde cero | Estado `ONLINE` de `TiendaVentas`, [PASO 2](02-crear-base-tablas.md) |
| Tablas con sus campos y tipos | Las seis tablas del diagrama 02, [PASO 2](02-crear-base-tablas.md) |
| Relaciones con claves primarias y foráneas | Consulta a `sys.foreign_keys` con cinco claves, [PASO 2](02-crear-base-tablas.md) |
| Insertar, consultar, actualizar y eliminar | Los scripts 03 a 06, [PASO 3](03-trabajar-registros.md) |
| Vistas, procedimientos y respaldos | Scripts 07 a 12 y los tres archivos de `C:\SQLBackup`, [PASO 4](04-vistas-procedimientos-respaldos.md) |
| AlwaysOn instalado | Script 17 con `PRIMARY` y `SECONDARY` sanas, [PASO 5](05-montar-alwayson.md) |
| Pruebas de failover hechas | Las tres pruebas del [PASO 6](06-probar-failover.md) con el listener respondiendo y un usuario de Ventas conectado sin tocar nada |
| Los dos nodos vigilados en Zabbix (añadido al laboratorio) | El dashboard `LAB P4 · SQL Server Always On` en verde, [PASO 7](07-vigilar-zabbix.md) |
| Trabajo documentado | Estos archivos de `docs/` |
