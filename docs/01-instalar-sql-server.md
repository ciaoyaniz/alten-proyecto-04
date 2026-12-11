# PASO 1: Instalar SQL Server

Este paso deja los dos servidores listos: dos Windows Server 2019 en el dominio `lab.internal` con SQL Server 2019 Developer y SQL Server Management Studio en `vm-win-sql01`. Como no hay ninguna VM Linux en este proyecto el inicio común es solo de Windows: crear las VM, ponerles la IP fija en el Adaptador 2 y dejarles la carpeta compartida de VMware con los archivos de `solucion/`.

## Crear las VM

Este apartado lo hago en el PC. La red ya está preparada de los proyectos anteriores: VMnet1 en `192.168.60.0/24` sin DHCP y VMnet8 en NAT. Si la VMnet1 tuviera otra subred la cambio en **Editar > Editor de red virtual > Cambiar configuración**.

Creo las dos VM con **Archivo > Nueva máquina virtual > Típica** y la opción **Instalaré el sistema operativo más tarde**. Elijo **Microsoft Windows** y la versión **Windows Server 2019**. No uso la instalación fácil porque así veo todas las pantallas del instalador.

| Dato                                                | `vm-win-sql01`                                                                               | `vm-win-sql02`         |
| --------------------------------------------------- | -------------------------------------------------------------------------------------------- | ---------------------- |
| Nombre de la VM y de su carpeta                     | `vm-win-sql01`                                                                               | `vm-win-sql02`         |
| Disco                                               | 50 GB                                                                                        | 50 GB                  |
| Memoria y procesadores                              | 4 GB y 1 vCPU                                                                                | 4 GB y 1 vCPU          |
| Adaptador de red 1                                  | **NAT**                                                                                      | **NAT**                |
| Adaptador de red 2 (**Agregar > Adaptador de red**) | **Sólo host** (VMnet1)                                                                       | **Sólo host** (VMnet1) |
| CD/DVD                                              | **Usar archivo de imagen ISO** con la ISO de Windows Server 2019 de `E:\Sistemas Operativos` | igual                  |

El orden de los adaptadores importa y es siempre el mismo: el 1 en NAT para salir a Internet y el 2 en Sólo host para la red del curso.

Arranco cada VM y en el instalador elijo español y la edición **Windows Server 2019 Standard Evaluation (Experiencia de escritorio)**. Hago una instalación personalizada en el disco de 50 GB y pongo la contraseña del usuario `Administrador` cuando la pide. La evaluación es la compilación 17763.3650 (1809) y no la actualizo a otra versión.

> [!note] Si una VM no llega a otra
> La causa típica es el Adaptador 2 en otra VMnet o con **Conectado** desmarcado. Lo reviso en **VM > Configuración** antes de tocar nada dentro de Windows.

## IP fija y nombre

Este apartado lo hago en `vm-win-sql01` y en `vm-win-sql02`. En cada VM abro **Panel de control > Redes e Internet > Centro de redes y recursos compartidos > Cambiar configuración del adaptador**. Hay dos adaptadores y distingo el de NAT porque ya tiene IP del DHCP de VMnet8. Los renombro desde **Cambiar nombre de esta conexión**:

| Adaptador | Nuevo nombre |
|---|---|
| El que tiene IP del DHCP de VMnet8 | `NAT` |
| El otro (red del curso) | `LAB` |

En **Propiedades > Protocolo de Internet versión 4 (TCP/IPv4)** del adaptador `LAB` marco **Usar la siguiente dirección IP** y **Usar las siguientes direcciones de servidor DNS**:

| Campo | `vm-win-sql01` | `vm-win-sql02` |
|---|---|---|
| **Dirección IP** | `192.168.60.64` | `192.168.60.65` |
| **Máscara de subred** | `255.255.255.0` | `255.255.255.0` |
| **Puerta de enlace predeterminada** | vacía | vacía |
| **Servidor DNS preferido** | `192.168.60.80` | `192.168.60.80` |

No pongo puerta de enlace porque esa red no tiene salida: Internet sale por el adaptador `NAT`. El DNS es el controlador de dominio porque sin él no se puede unir la máquina al dominio. En **Configuración avanzada > Métrica de la interfaz** dejo `10` en `LAB` y `20` en `NAT`, así Windows consulta antes el DNS del dominio.

Compruebo la IP del adaptador en cada VM:

```powershell
Get-NetIPAddress -InterfaceAlias LAB -AddressFamily IPv4
# Tiene que salir la IP del cuadro con prefijo 24
```

Cambio el nombre del equipo en **Propiedades del sistema > Nombre de equipo > Cambiar...** a `vm-win-sql01` o `vm-win-sql02`. Todavía no reinicio porque el apartado de unir al dominio lo hace.

> [!warning] El ping a una VM Windows falla por el cortafuegos
> Windows Server no responde al eco ICMPv4 hasta que se habilita la regla de entrada `Compartir archivos e impresoras (petición eco: ICMPv4-In)`. La activo dentro de cada VM y también en `vm-win-dc01` si no la tiene. Si el ping sigue fallando con la regla activa reviso primero el Adaptador 2.

Con la regla activa compruebo desde `vm-win-sql01` que veo al controlador de dominio:

```powershell
ping -n 2 192.168.60.80
# Tiene que responder: la red LAB llega a vm-win-dc01
```

## VMware Tools y carpeta compartida

Este apartado es en `vm-win-sql01` y `vm-win-sql02`. Con la VM encendida elijo **VM > Instalar VMware Tools**, ejecuto `setup64.exe` desde la unidad de CD con la instalación **Típica** y reinicio. Sin VMware Tools no hay carpetas compartidas.

En **VM > Configuración > Opciones > Carpetas compartidas** marco **Siempre habilitado** y **Asignar como unidad de red en invitados Windows** y con **Agregar...** apunto a la carpeta `solucion/` del proyecto en el PC con el nombre `alten-proyecto-04`. Lo hago igual en las dos VM.

```powershell
Test-Path "\\vmware-host\Shared Folders\alten-proyecto-04"
# Tiene que responder True: la VM ve la carpeta solucion/ del PC
```

Los scripts de PowerShell se lanzan con `powershell -ExecutionPolicy Bypass -File <ruta>` desde una consola de administrador. Esa opción solo afecta a esa ejecución y no cambia la directiva del sistema.

## Unir al dominio

Este apartado lo hago en las dos VM. Antes de unirlas compruebo que resuelven el dominio, porque si el DNS de `LAB` no tiene la métrica más baja Windows pregunta primero al DNS de VMnet8 y este no conoce `lab.internal`:

```powershell
nslookup lab.internal
# Tiene que responder con 192.168.60.80: el DNS del dominio contesta primero
```

En **Propiedades del sistema > Nombre de equipo > Cambiar...** elijo **Miembro de: Dominio**, escribo `lab.internal` y me autentico con `LAB\ciaoyaniz`. Windows da la bienvenida al dominio y pide reiniciar. Después inicio sesión con `LAB\ciaoyaniz` en las dos VM porque ese usuario va a instalar SQL Server y a crear el clúster.

## Cuenta de servicio

Este apartado lo hago en `vm-win-dc01`. SQL Server va a arrancar con una cuenta de dominio y no con la local de cada máquina. Así las dos réplicas usan la misma identidad para hablar entre ellas por el endpoint de AlwaysOn y no hay que dar permisos cruzados. La cuenta se llama `svc-sql` y vive en la OU `Servicios TI` del proyecto 3.

En **Usuarios y equipos de Active Directory** hago clic derecho en la OU `Servicios TI` y elijo **Nuevo > Usuario** con estos valores:

| Campo | Valor |
|---|---|
| **Nombre completo** | `svc-sql` |
| **Nombre de inicio de sesión de usuario** | `svc-sql` en el dominio `@lab.internal` |
| **Contraseña** y **Confirmar contraseña** | La contraseña de la cuenta, tecleada en la ventana |
| **El usuario debe cambiar la contraseña en el siguiente inicio de sesión** | Desmarcada |
| **El usuario no puede cambiar la contraseña** | Marcada |
| **La contraseña nunca expira** | Marcada |

La contraseña no queda escrita en ningún archivo. La cuenta no caduca porque si la contraseña caducara a mitad de clase el servicio dejaría de arrancar.

## Instalar SQL Server 2019

Este apartado lo hago en `vm-win-sql01` y `vm-win-sql02`. La instalación se hace con el asistente de la ISO y está en inglés aunque Windows esté en español. En **VM > Configuración > CD/DVD** monto `SQLServer2019-x64-ENU-Dev.iso` y abro `setup.exe` de la unidad como `LAB\ciaoyaniz`. En el **SQL Server Installation Center** voy a **Installation > New SQL Server stand-alone installation or add features to an existing installation** y sigo las pantallas:

| Pantalla | Valor |
|---|---|
| **Product Key** | **Specify a free edition**: `Developer` |
| **License Terms** | Acepto |
| **Microsoft Update** | Sin marcar |
| **Install Rules** | El aviso del Windows Firewall se ignora: el puerto se abre en el apartado siguiente |
| **Feature Selection** | Solo **Database Engine Services** |
| **Instance Configuration** | **Default instance**: `MSSQLSERVER` |
| **Server Configuration** | **SQL Server Agent** y **SQL Server Database Engine** con la cuenta `LAB\svc-sql`, contraseña de la cuenta y arranque **Automatic** |
| **Database Engine Configuration** | **Mixed Mode** con la contraseña de `sa`, y **Add Current User** para que `LAB\ciaoyaniz` sea administrador |
| **Ready to Install** | **Install** |

Dejo las rutas de datos y la collation que propone el asistente y compruebo que sean las mismas en los dos nodos. Elijo el modo mixto porque la plantilla de Zabbix del [PASO 7](07-vigilar-zabbix.md) entra con un usuario de SQL Server y no con el de Windows. La contraseña de `sa` se teclea en la ventana y no se escribe en ningún sitio más.

## Habilitar TCP/IP

Este apartado lo hago en las dos VM. La edición Developer instala SQL Server con el protocolo TCP/IP desactivado, así que el motor arranca pero no escucha en ningún puerto de la red. Abro **SQL Server 2019 Configuration Manager** (lo busco por ese nombre en el menú Inicio o escribo `SQLServerManager15.msc` en Ejecutar) y voy a **Configuración de red de SQL Server > Protocolos de MSSQLSERVER**, hago clic derecho en **TCP/IP** y elijo **Habilitar**. Después reinicio el servicio para que lo lea:

```powershell
Restart-Service MSSQLSERVER -Force
# Reinicia el motor con TCP/IP activo
Get-NetTCPConnection -LocalPort 1433 -State Listen
# Tiene que salir una fila: el motor escucha en el 1433. Si da error de que no encuentra objetos, no escucha
```

## Abrir el puerto 1433

Este apartado lo hago en las dos VM. En **Firewall de Windows Defender con seguridad avanzada > Reglas de entrada > Nueva regla...** creo una regla de tipo **Puerto** para **TCP** y el puerto local `1433`. Elijo **Permitir la conexión** en todos los perfiles y le pongo el nombre `SQL Server 1433`. Sin ella los clientes no llegan al motor desde la red `LAB`.

Compruebo en cada VM que la regla existe:

```powershell
Get-NetFirewallRule -DisplayName 'SQL Server 1433' | Select-Object DisplayName, Enabled, Action
# Tiene que salir la regla con Enabled en True y Action en Allow
```

Si la regla no existe, la creo desde PowerShell como administrador:

```powershell
New-NetFirewallRule -DisplayName 'SQL Server 1433' -Direction Inbound -Protocol TCP -LocalPort 1433 -Action Allow
# Abre el 1433 de entrada en todos los perfiles
```

## Instalar SSMS

Este apartado lo hago en `vm-win-sql01`. Ejecuto con permisos de administrador el instalador de SSMS 22 que bajé de la web de Microsoft. SSMS 22 admite Windows Server 2019 y el instalador añade .NET Framework 4.8 si falta. Al terminar abro **SQL Server Management Studio 22** y me conecto a `vm-win-sql01` con **Autenticación de Windows**.

## Comprobar la instalación

En SSMS abro **Nueva consulta** sobre `vm-win-sql01` y lanzo la consulta de versión:

```sql
SELECT @@SERVERNAME AS nodo, @@VERSION AS version, SERVERPROPERTY('Collation') AS collation;
-- Tiene que salir VM-WIN-SQL01 y la versión 15.0.2000.5
```

Hago lo mismo en `vm-win-sql02` con `sqlcmd` desde su consola:

```powershell
sqlcmd -S localhost -E -C -Q "SELECT @@SERVERNAME, SERVERPROPERTY('ProductVersion')"
# Tiene que salir VM-WIN-SQL02 y 15.0.2000.5
```

Desde `vm-win-sql01` compruebo también que el puerto de la otra VM está abierto:

```powershell
Test-NetConnection -ComputerName 192.168.60.65 -Port 1433
# TcpTestSucceeded tiene que ser True: el cortafuegos deja pasar el 1433
```

El `PingSucceeded` puede salir en False aunque todo esté bien, porque el cortafuegos de Windows bloquea el ping por defecto. Me fijo solo en `TcpTestSucceeded`.

Siguiente: [PASO 2: Crear base y tablas](02-crear-base-tablas.md)
