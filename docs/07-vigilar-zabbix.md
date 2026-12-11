# PASO 7: Vigilar con Zabbix

Este paso lo hago en las dos VM de SQL Server y en el frontend de Zabbix desde el navegador del PC. Las tareas no piden Zabbix pero la arquitectura lo incluye y así veo la caída de un nodo desde fuera. El servidor es `vm-ubu-zbx` con Zabbix 7.4.16 y los agentes tienen que ser de la misma rama.

Descargo de la web de Zabbix los dos MSI de la 7.4.16 para Windows y los dejo en la carpeta compartida: el del agente y el de los plugins. La plantilla `MSSQL by Zabbix agent 2` lee el motor con el plugin de MSSQL y en la 7.4 ese plugin va en un MSI aparte, así que instalo los dos en cada nodo. Con el MSI del agente relleno el asistente:

| Campo | Valor |
|---|---|
| **Host name** | `vm-win-sql01` o `vm-win-sql02` según el nodo |
| **Zabbix server IP/DNS** | `192.168.60.62` |
| **Agent listen port** | `10050` |
| **Server or Proxy for active checks** | `192.168.60.62` |

Después instalo el MSI de los plugins con las opciones que propone y reinicio el servicio para que cargue el plugin:

```powershell
Restart-Service -Name 'Zabbix Agent 2'
# Arranca el agente con el plugin de MSSQL cargado
```

> [!warning] Si el agente no arranca tras instalar los plugins
> El MSI de plugins 7.4.16 deja también `zabbix_agent2.d\nvidia.conf`, y en una VM sin GPU su ejecutable no carga: `zabbix_agent2.exe -T` dice `failed to start plugin "NVIDIA" ... no es una aplicación Win32 válida` y el servicio se para nada más arrancar. El `zabbix_agent2.conf` incluye la carpeta `zabbix_agent2.d\` entera sea cual sea la extensión, así que no basta con renombrar el archivo: lo saco de la carpeta.
>
> ```powershell
> Move-Item 'C:\Program Files\Zabbix Agent 2\zabbix_agent2.d\nvidia.conf' C:\Lab\
> # Quita el plugin de NVIDIA y el de MSSQL sigue cargado
> & 'C:\Program Files\Zabbix Agent 2\zabbix_agent2.exe' -T
> # Tiene que acabar con Validation successful
> Start-Service 'Zabbix Agent 2'
> ```

El MSI ya crea en el cortafuegos la regla de entrada `Zabbix Agent 2 listen port` para el `10050`, pero abierta a cualquier dirección. En la pestaña **Ámbito** de sus propiedades dejo como **Direcciones IP remotas** solo `192.168.60.62`, para que solo el servidor de Zabbix pueda preguntar. No creo otra regla porque la del MSI dejaría el puerto abierto igualmente.

El servicio queda en inicio **Automático** y al reiniciar la VM no arrancaba solo. En **Servicios > Zabbix Agent 2 > Propiedades** cambio el **Tipo de inicio** a **Automático (inicio retrasado)** y así arranca un par de minutos después del resto:

```powershell
sc.exe config "Zabbix Agent 2" start= delayed-auto
# Deja el agente en inicio automático retrasado
```

La plantilla entra al motor con un usuario propio. Lo creo en los dos nodos desde SSMS porque los usuarios de SQL Server no viajan con el grupo de disponibilidad. Tiene permisos de lectura y no puede cambiar nada:

```sql
USE master;
CREATE LOGIN [zbx_monitor] WITH PASSWORD = N'ESCRIBO-AQUI-LA-CLAVE', CHECK_POLICY = ON;
-- Crea el usuario con la clave tecleada en esta ventana
GRANT VIEW SERVER STATE TO [zbx_monitor];
GRANT VIEW ANY DEFINITION TO [zbx_monitor];
-- Permisos de lectura que pide la plantilla
USE msdb;
CREATE USER [zbx_monitor] FOR LOGIN [zbx_monitor];
GRANT SELECT ON OBJECT::msdb.dbo.sysjobs TO [zbx_monitor];
GRANT SELECT ON OBJECT::msdb.dbo.sysjobservers TO [zbx_monitor];
GRANT SELECT ON OBJECT::msdb.dbo.sysjobactivity TO [zbx_monitor];
GRANT EXECUTE ON OBJECT::msdb.dbo.sp_help_job TO [zbx_monitor];
GRANT EXECUTE ON OBJECT::msdb.dbo.agent_datetime TO [zbx_monitor];
-- Permisos sobre msdb: la plantilla lee los trabajos del Agente
```

> [!warning] La contraseña de zbx_monitor no se guarda en ningún archivo
> La tecleo solo en la ventana de consulta y cierro la ventana sin guardarla.

En **Data collection > Hosts > Create host** doy de alta cada nodo:

| Campo | `vm-win-sql01` | `vm-win-sql02` |
|---|---|---|
| **Host name** | `vm-win-sql01` | `vm-win-sql02` |
| **Templates** | `MSSQL by Zabbix agent 2` y `Windows by Zabbix agent` | igual |
| **Host groups** | `Servidores Windows` | `Servidores Windows` |
| **Interfaces** | Agent `192.168.60.64`, puerto `10050` | Agent `192.168.60.65`, puerto `10050` |

En la pestaña **Macros** del host:

| Macro | Valor | Por qué |
|---|---|---|
| `{$MSSQL.URI}` | `sqlserver://localhost:1433` | El agente se conecta al motor de su propio nodo |
| `{$MSSQL.USER}` | `zbx_monitor` | El usuario que acabo de crear |
| `{$MSSQL.PASSWORD}` | La contraseña, de tipo **Secret text** | No se ve después de guardar |
| `{$MSSQL.HOST}` | La IP del nodo | La comprobación del puerto la hace el servidor de Zabbix y con `localhost` miraría su propio contenedor |

Después abro **Monitoring > Latest data** y compruebo que llegan datos del host antes de fiarme de ningún trigger. Los items `mssql.*` tienen que salir con valor y no como no admitidos.

> [!tip] Si tengo que rehacer los hosts
> [importar-nodos-sql.yaml](../solucion/zabbix/importar-nodos-sql.yaml) tiene los dos nodos con sus plantillas, su interfaz y sus macros, salvo `{$MSSQL.PASSWORD}`. Si reinstalo Zabbix, lo cargo en **Data collection > Hosts > Import** y después solo añado esa macro a cada host como **Secret text**.

Para ver que Zabbix detecta la caída paro el servicio `MSSQLSERVER` de un nodo y en **Monitoring > Problems** tiene que aparecer el problema del servicio de SQL Server no disponible de la plantilla. Lo arranco otra vez y se cierra solo.

## El dashboard del proyecto

Con los dos nodos dando datos, creo el dashboard del proyecto con el script de los dashboards del proyecto 2. En el PC, desde la carpeta `proyectos`:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\alten-proyecto-02\solucion\scripts\crear-dashboards.ps1 -Actualizar
# Pide el usuario y la contraseña de Zabbix y tiene que salir CREADO o ACTUALIZADO en LAB P4 · SQL Server Always On
```

En **Dashboards > LAB P4 · SQL Server Always On** sale una fila por nodo con el agente, el puerto de SQL Server, el servicio del clúster, la réplica principal que ve ese nodo, la sincronización de `ag-ventas` y el quorum. Debajo salen los dos nodos y el testigo del clúster, el estado de `TiendaVentas` en cada nodo y los gráficos de carga y de las colas hacia la réplica. Para verlo repito el failover manual del [PASO 6](06-probar-failover.md): la tarjeta **Principal según** cambia de nodo y la sincronización vuelve a verde cuando la secundaria se pone al día.

Siguiente: [PASO 8: Comprobar el proyecto](08-comprobar-proyecto.md)
