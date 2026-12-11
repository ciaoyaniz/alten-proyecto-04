# PASO 5: Montar AlwaysOn

Este paso monta el grupo de disponibilidad `ag-ventas` con `TiendaVentas` y su listener. Alterna entre las tres VM y la primera frase de cada apartado dice dónde estoy.

> [!info] Cómo se monta un grupo de disponibilidad
> AlwaysOn no funciona solo con SQL Server: se apoya en un **clúster de conmutación por error de Windows (WSFC)** y es quien decide qué nodo está vivo. Por eso primero se crea el clúster `pro04-clu` con los dos nodos y sin almacenamiento compartido porque cada réplica tiene su propia copia de la base. Con dos nodos hace falta un tercer voto para desempatar y es el **testigo**: un recurso compartido en `vm-win-dc01`. Encima del clúster SQL Server crea el grupo con una réplica **principal** y otra **secundaria**. El **listener** es un nombre y una IP del clúster que siempre apuntan a la principal así que los clientes no necesitan saber qué nodo está activo.

## Cómo viaja una venta

El grupo usa confirmación sincrónica: la principal no da una venta por buena hasta que la secundaria ha guardado su log.

![Recorrido de una venta: el cliente la manda al listener, la principal la recibe, envía el log a la secundaria y confirma cuando esta lo ha guardado](../img/escritura-sincrona.svg)

> ***Diagrama 04:*** la principal solo confirma al cliente cuando la secundaria ha guardado el log, y por eso un relevo automático no pierde ventas.

## Preparar los nodos

Este apartado lo hago en `vm-win-sql01` y `vm-win-sql02`. En cada nodo hago tres cosas:

- Instalo la característica **Clústeres de conmutación por error** desde **Administrador del servidor > Administrar > Agregar roles y características**.
- Creo en el cortafuegos una regla de entrada TCP para el puerto `5022` del endpoint de AlwaysOn con el nombre `SQL AlwaysOn 5022`. En la pestaña **Ámbito** de sus propiedades dejo como **Direcciones IP remotas** solo `192.168.60.0/24`.
- Deshabilito el adaptador `NAT` en **Cambiar configuración del adaptador > Deshabilitar**. El clúster tiene que crearse con una sola red y la NAT solo servía para instalar.

La regla del `5022` tiene que existir en los dos nodos porque cada réplica abre el canal hacia la otra.

## Crear el clúster

Este apartado lo hago en `vm-win-sql01`. En **Administrador del servidor > Herramientas > Administrador de clústeres de conmutación por error** hago primero **Validar configuración...** con los dos nodos. Marco solo las pruebas de **Inventario**, **Red** y **Configuración del sistema** porque no hay almacenamiento que validar. Los avisos sobre una sola red son normales en este laboratorio.

Después elijo **Crear clúster...** con los dos nodos, el nombre `pro04-clu` y la dirección `192.168.60.66`. Desmarco **Agregar todo el almacenamiento apto al clúster**.

```powershell
Get-ClusterNode
# Tienen que salir los dos nodos con State Up
```

## Crear el testigo

Este apartado lo hago en `vm-win-dc01`. El testigo es la carpeta `C:\Testigo` compartida como `\\vm-win-dc01\Testigo`. La cuenta del clúster (`pro04-clu$`) necesita control total en el recurso y en la carpeta. Además necesita permiso para crear objetos de equipo en el contenedor `Computers` del dominio porque el listener crea el suyo ahí. Creo la carpeta `C:\Testigo` y el resto lo hago en PowerShell porque el permiso sobre el dominio es mucho más corto con `dsacls` que por la interfaz:

```powershell
New-SmbShare -Name Testigo -Path C:\Testigo -FullAccess 'LAB\pro04-clu$'
# Comparte la carpeta como Testigo y da control total a la cuenta del clúster
icacls C:\Testigo /grant 'LAB\pro04-clu$:(OI)(CI)F'
# Da a la misma cuenta control total en los permisos de la carpeta y en lo que contenga
dsacls 'CN=Computers,DC=lab,DC=internal' /G 'LAB\pro04-clu$:CC;computer'
# Deja que el clúster cree objetos de equipo en Computers para el listener
```

Vuelvo a `vm-win-sql01` y en el Administrador de clústeres elijo **Más acciones > Configurar opciones de quórum del clúster... > Seleccionar el testigo del quórum > Configurar un testigo de recurso compartido de archivos** con la ruta `\\vm-win-dc01\Testigo`.

```powershell
Get-ClusterQuorum
# QuorumType tiene que ser NodeAndFileShareMajority: los dos nodos más el testigo del DC
```

## Habilitar AlwaysOn

Este apartado lo hago en `vm-win-sql01` y `vm-win-sql02`. El motor tiene que saber que usa grupos de disponibilidad y lo lee al arrancar. El **Administrador de configuración de SQL Server** no es SSMS: se instaló con el motor y lo abro buscando `SQL Server 2019 Configuration Manager` en el menú Inicio o escribiendo `SQLServerManager15.msc` en Ejecutar. Voy a **Servicios de SQL Server**, entro en las propiedades de **SQL Server (MSSQLSERVER) > Alta disponibilidad de Always On**, marco **Habilitar grupos de disponibilidad Always On** y reinicio el servicio. Lo hago en los dos nodos.

Esa pestaña solo aparece si el nodo ya pertenece a un clúster. Si no la veo, compruebo la característica y el clúster en PowerShell:

```powershell
Get-WindowsFeature Failover-Clustering | Select-Object Name, InstallState
# Tiene que salir Installed
Get-ClusterNode
# Tienen que salir los dos nodos con State Up. Si da error, el clúster no existe todavía
```

Si el clúster ya existe y la pestaña sigue sin salir, cierro el Administrador de configuración y lo abro de nuevo. Al terminar compruebo en cada nodo que el motor lo ha leído:

```sql
SELECT SERVERPROPERTY('IsHadrEnabled');
-- Tiene que salir 1
```

## Endpoint y grupo

Todo el resto son scripts T-SQL en SSMS y cada uno dice en qué nodo va. Conecto SSMS a `vm-win-sql01` y para la secundaria abro otra conexión a `vm-win-sql02`.

1. [13-endpoint-hadr.sql](../solucion/sql/13-endpoint-hadr.sql) en los dos nodos. Crea el **endpoint** de tipo `DATABASE_MIRRORING` en el `5022`: el canal por el que las réplicas se pasan el log. Va cifrado con AES y con autenticación de Windows. Crea el login `LAB\svc-sql` y le da `CONNECT` sobre el endpoint. La consulta final tiene que enseñar `STARTED` y `hadr_habilitado` con valor `1`.
2. [14-crear-grupo.sql](../solucion/sql/14-crear-grupo.sql) en `vm-win-sql01`. Crea `ag-ventas` con las dos réplicas en `SYNCHRONOUS_COMMIT` y `FAILOVER_MODE = AUTOMATIC` y siembra automática. Los nombres de las réplicas tienen que ser exactamente `VM-WIN-SQL01` y `VM-WIN-SQL02`, los de `@@SERVERNAME`.
3. [15-unir-secundaria.sql](../solucion/sql/15-unir-secundaria.sql) en `vm-win-sql02`. Hace `JOIN` al grupo y le da a la secundaria permiso `CREATE ANY DATABASE`.

Después del script 13 y antes del 14 compruebo en una consola de PowerShell que cada nodo llega al `5022` del otro, porque si alguna de las dos reglas del cortafuegos falta la réplica se une pero sale desconectada. Desde `vm-win-sql01`:

```powershell
Test-NetConnection -ComputerName 192.168.60.65 -Port 5022
# TcpTestSucceeded tiene que ser True: el endpoint de la otra réplica es alcanzable
```

Y desde `vm-win-sql02`:

```powershell
Test-NetConnection -ComputerName 192.168.60.64 -Port 5022
# TcpTestSucceeded tiene que ser True: el endpoint de la primera réplica es alcanzable
```

Si una réplica sale `DISCONNECTED` compruebo en cada VM que el endpoint escucha y que la regla del cortafuegos está activa:

```powershell
Get-NetTCPConnection -LocalPort 5022 -State Listen
# Tiene que salir una fila: el script 13 se ejecutó en esa VM. Si da error, falta el endpoint
Get-NetFirewallRule -DisplayName 'SQL AlwaysOn 5022' | Select-Object DisplayName, Enabled, Action
# Tiene que salir con Enabled en True y Action en Allow
```

Elijo la **siembra automática** y no la manual porque SQL Server copia solo la base a la secundaria por el endpoint y no hay que restaurar a mano la completa y el log. Ya tenía hecha la copia completa del [PASO 4](04-vistas-procedimientos-respaldos.md) y la base en modelo `FULL` y eso es lo que pide el grupo para crearse.

## Crear el listener

Este apartado lo hago en `vm-win-sql01`. Ejecuto [16-crear-listener.sql](../solucion/sql/16-crear-listener.sql) en la principal. Crea el listener `pro04-ventas-lsn` con la IP `192.168.60.67` y el puerto `1433`.

Lo creo con T-SQL y no con el asistente gráfico de SSMS porque el asistente limita el nombre del listener a 15 caracteres por la regla de NetBIOS del nombre de red de un clúster y `pro04-ventas-lsn` tiene 16. `ADD LISTENER` admite nombres más largos.

> [!note] Si el listener no se crea
> Si T-SQL devuelve el error 19476 porque no puede crear el nombre de red y la IP del listener, reviso que la cuenta del clúster tenga el permiso `dsacls` sobre `Computers` que di al crear el testigo.

## Comprobar el grupo

Ejecuto [17-comprobar-ag.sql](../solucion/sql/17-comprobar-ag.sql) en la principal. Tiene que dar `PRIMARY` y `SECONDARY` con conexión `CONNECTED` y salud `HEALTHY`. La columna `estado` sale `ONLINE` en la principal y `NULL` en la secundaria, porque SQL Server solo rellena ese dato de la réplica local. En la segunda consulta `TiendaVentas` tiene que salir `SYNCHRONIZED` en las dos réplicas. Después compruebo el nombre que usan los clientes:

```powershell
sqlcmd -S pro04-ventas-lsn -E -C -Q "SELECT @@SERVERNAME, COUNT(*) FROM TiendaVentas.dbo.ventas"
# Tiene que salir VM-WIN-SQL01 con 9 ventas: las 7 del PASO 3 y las 2 de los respaldos
```

Siguiente: [PASO 6: Probar el failover](06-probar-failover.md)
