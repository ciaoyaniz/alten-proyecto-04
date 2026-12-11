# PASO 6: Probar el failover

Este paso lo hago en las dos VM de SQL Server. Comprueba que la base sigue disponible cuando cambia la principal. Hago tres pruebas: un relevo manual, un relevo automático al parar el servicio y otro al apagar la VM. Durante las tres dejo un usuario de Ventas conectado en bucle para ver el relevo como lo ve un cliente.

## El usuario de Ventas conectado

Las consultas con `sqlcmd -E` entran con mi cuenta de administradora. Para ver el relevo como lo ve la tienda dejo a un usuario de `GG-Ventas` del proyecto 3 consultando el listener cada segundo mientras hago las tres pruebas.

Primero le doy acceso. Ejecuto [19-acceso-ventas.sql](../solucion/sql/19-acceso-ventas.sql) desde SSMS **en los dos nodos**. Crea el login del grupo `LAB\GG-Ventas` en cada uno porque los logins no viajan con el grupo de disponibilidad. En la principal crea además el usuario de `TiendaVentas` con lectura y permiso para ejecutar los procedimientos. En la secundaria no lo crea porque le llega con el log y lo dice. El SID del login sale de AD, así que el usuario de la base encaja con el login en los dos nodos y no se queda huérfano después del relevo.

El bucle lo lanzo en `vm-win-sql02` porque es el nodo que no se apaga en ninguna prueba: en la segunda solo paro su servicio y su Windows sigue en marcha. Como administradora copio el script a una carpeta que el usuario puede leer:

```powershell
Copy-Item "\\vmware-host\Shared Folders\alten-proyecto-04\scripts\probar-ha-usuario.ps1" C:\Users\Public
# Public la pueden leer todos los usuarios del equipo
```

Abro una ventana como el usuario de Ventas y lanzo el script en ella:

```powershell
runas /user:LAB\<usuario-de-GG-Ventas> powershell
# Pide su contraseña y abre una ventana nueva con su cuenta
powershell -ExecutionPolicy Bypass -File C:\Users\Public\probar-ha-usuario.ps1
# Consulta el listener cada segundo hasta que pulso Ctrl+C
```

Cada línea sale con el nodo que responde, el usuario con el que ha entrado y las ventas que hay. Con la ventana a la vista hago las pruebas de abajo y miro qué pasa en cada una:

| Momento | Qué sale en la ventana |
|---|---|
| Antes del relevo | En verde `OK` con el nodo principal, `LAB\<usuario>` y el número de ventas |
| Durante el relevo | En rojo unas líneas de `FALLO` de unos segundos |
| Al volver | En amarillo `VUELVE` con los segundos sin conexión y `CAMBIO de principal` con los dos nodos |
| Después | En verde `OK` con el otro nodo, el mismo usuario y el mismo número de ventas |

> [!note] Si runas no deja entrar al usuario
> En un servidor miembro el grupo `Usuarios` puede iniciar sesión local por defecto. Si sale el error de que no se le ha concedido el tipo de inicio de sesión, reviso que ninguna GPO del proyecto 3 sobre la OU de los servidores quite ese derecho.

## Failover manual

El relevo manual es el planificado y sirve por ejemplo para actualizar un nodo. Antes de empezar miro quién es la principal con [17-comprobar-ag.sql](../solucion/sql/17-comprobar-ag.sql) y compruebo que las dos réplicas están `SYNCHRONIZED` porque solo se puede hacer un relevo sin pérdida de datos si lo están.

El comando se da **en la secundaria** porque es la réplica que pasa a principal. Ejecuto [18-failover-manual.sql](../solucion/sql/18-failover-manual.sql) conectado a la réplica secundaria. Usa `ALTER AVAILABILITY GROUP [ag-ventas] FAILOVER` y no usa `FORCE_FAILOVER_ALLOW_DATA_LOSS` porque esa opción solo se emplea cuando la principal ha muerto y no se puede esperar. Si se ejecuta en la principal no hace nada y lo dice.

Compruebo desde `vm-win-sql01` que los clientes siguen entrando por el nombre del listener:

```powershell
sqlcmd -S pro04-ventas-lsn -E -C -Q "SELECT @@SERVERNAME AS principal"
# Tiene que salir el nodo que antes era secundario
```

La venta registrada antes del relevo tiene que seguir ahí:

```powershell
sqlcmd -S pro04-ventas-lsn -E -C -Q "SELECT COUNT(*) AS ventas FROM TiendaVentas.dbo.ventas"
# Tiene que salir el mismo número que antes del relevo
```

## Parar el servicio

En el nodo que ahora es principal paro el servicio del motor. El grupo está configurado con `FAILOVER_MODE = AUTOMATIC` y por eso la otra réplica toma el relevo sola:

```powershell
Stop-Service -Name MSSQLSERVER -Force
# Para el motor de la principal: la secundaria pasa a principal en unos segundos
```

Desde el otro nodo repito la consulta por el listener y tiene que salir el nombre del nodo que sigue vivo. Después arranco el servicio parado:

```powershell
Start-Service -Name MSSQLSERVER, SQLSERVERAGENT
# El nodo vuelve al grupo como secundaria y el Agente arranca con él
```

Arranco los dos servicios porque `Stop-Service -Force` también paró el Agente de SQL Server porque depende del motor, y `Start-Service MSSQLSERVER` solo no lo vuelve a levantar.

El estado tarda un momento en volver a `SYNCHRONIZED`. Lo miro con el script 17 antes de la prueba siguiente.

## Apagar la VM principal

Es la prueba que más se parece a un fallo real. En VMware apago la VM de la principal con **VM > Energía > Apagar invitado** y desde el otro nodo repito la consulta por el listener. El clúster mantiene el quórum porque quedan un nodo y el testigo, y eso son dos votos de tres. Cuando enciendo la VM apagada vuelve como secundaria.

## Volver a la principal

Dejo la principal otra vez en `vm-win-sql01` ejecutando el script 18 en esa VM cuando sea secundaria y compruebo por el listener que el nombre que sale es el suyo.

Para terminar compruebo que el usuario de Ventas también puede escribir en la principal nueva y no solo leer. En la ventana del usuario paro el bucle con Ctrl+C y registro una venta con el procedimiento del [PASO 4](04-vistas-procedimientos-respaldos.md), con un cliente, un usuario y un producto de los datos de ejemplo:

```powershell
$cn = New-Object System.Data.SqlClient.SqlConnection 'Server=pro04-ventas-lsn;Database=TiendaVentas;Integrated Security=SSPI'
# Conexión por el listener con la cuenta de Windows del usuario de Ventas
$cn.Open(); $cmd = $cn.CreateCommand()
# Abre la conexión y prepara un comando
$cmd.CommandText = 'DECLARE @id INT; EXEC dbo.usp_registrar_venta 1, 1, 1, 1, @id OUTPUT; SELECT @id'
# Registra una venta del cliente 1 con el usuario 1 y una unidad del producto 1
$cmd.ExecuteScalar(); $cn.Close()
# Devuelve el número de la venta nueva
```

Vuelvo a lanzar el bucle y el número de ventas tiene que haber subido en uno.

## Resumen de las pruebas

| Prueba | Cómo la provoco | Qué tiene que pasar |
|---|---|---|
| Relevo manual | Script 18 en la secundaria | El listener responde con el otro nodo y la venta sigue ahí |
| Parar el servicio | `Stop-Service` del motor en la principal | La secundaria toma el relevo sola |
| Apagar la VM | **VM > Energía > Apagar invitado** en la principal | Quedan un nodo y el testigo, hay quórum y el listener responde |
| Usuario de Ventas | [probar-ha-usuario.ps1](../solucion/scripts/probar-ha-usuario.ps1) en `vm-win-sql02` con su cuenta durante las tres pruebas | Unos segundos de `FALLO` y vuelve a entrar solo en el otro nodo con el mismo usuario y las mismas ventas |

Siguiente: [PASO 7: Vigilar con Zabbix](07-vigilar-zabbix.md)
