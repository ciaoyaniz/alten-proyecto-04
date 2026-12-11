# alten-proyecto-04: SQL Server 2019 con AlwaysOn

Solución de la práctica «Base de datos de ventas en SQL Server 2019 con alta disponibilidad AlwaysOn». La carpeta `solucion/` se comparte desde VMware Workstation con las VM Windows como `\\vmware-host\Shared Folders\alten-proyecto-04`. Los scripts T-SQL se abren en SSMS desde ahí y el de comprobación se lanza con `powershell -ExecutionPolicy Bypass -File <ruta>` como administrador.

## Qué hay en la solución

| Archivo | Dónde se usa | Para qué |
|---|---|---|
| `sql/01-crear-base.sql` | `vm-win-sql01` | Crea la base `TiendaVentas` |
| `sql/02-crear-tablas.sql` | `vm-win-sql01` | Crea las seis tablas con sus claves |
| `sql/03-insertar-datos.sql` | `vm-win-sql01` | Carga los datos de ejemplo |
| `sql/04-consultar.sql` | `vm-win-sql01` | Consultas con `JOIN`, `GROUP BY` y `TOP` |
| `sql/05-actualizar.sql` | `vm-win-sql01` | `UPDATE` con `OUTPUT` |
| `sql/06-eliminar.sql` | `vm-win-sql01` | `DELETE` en transacción |
| `sql/07-vistas.sql` | `vm-win-sql01` | Tres vistas |
| `sql/08-procedimientos.sql` | `vm-win-sql01` | Cinco procedimientos almacenados |
| `sql/09-respaldo-completo.sql` | `vm-win-sql01` | Copia completa |
| `sql/10-respaldo-diferencial.sql` | `vm-win-sql01` | Copia diferencial |
| `sql/11-respaldo-log.sql` | `vm-win-sql01` | Copia del log |
| `sql/12-restaurar.sql` | `vm-win-sql01` | Restaura la cadena en una base temporal |
| `sql/13-endpoint-hadr.sql` | Los dos nodos | Endpoint de AlwaysOn en el 5022 |
| `sql/14-crear-grupo.sql` | `vm-win-sql01` | Crea el grupo `ag-ventas` |
| `sql/15-unir-secundaria.sql` | `vm-win-sql02` | Une la secundaria al grupo |
| `sql/16-crear-listener.sql` | `vm-win-sql01` | Crea el listener `pro04-ventas-lsn` |
| `sql/17-comprobar-ag.sql` | Cualquier nodo | Estado del grupo y de las réplicas |
| `sql/18-failover-manual.sql` | La secundaria | Failover manual |
| `sql/19-acceso-ventas.sql` | Los dos nodos | Login del grupo `LAB\GG-Ventas` y su usuario en `TiendaVentas` |
| `scripts/probar-ha-usuario.ps1` | `vm-win-sql02` con la cuenta de un usuario de Ventas | Consulta el listener cada segundo durante el failover |
| `zabbix/importar-nodos-sql.yaml` | Frontend de Zabbix, **Data collection > Hosts > Import** | Los dos nodos ya dados de alta, sin la contraseña de `zbx_monitor`, para rehacerlos si reinstalo Zabbix |
| `scripts/comprobar-proyecto.ps1` | `vm-win-sql01` | Comprobación final |

El dashboard `LAB P4 · SQL Server Always On` lo crea `crear-dashboards.ps1` del proyecto 2, en el PASO 7.

Los instaladores de SQL Server Management Studio 22 y los MSI de Zabbix Agent 2 7.4.16 no están en la carpeta: los descarga quien monta el laboratorio. Ninguna contraseña está escrita en ningún archivo.
