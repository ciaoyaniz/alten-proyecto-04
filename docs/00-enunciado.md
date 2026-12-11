# Práctica: Base de datos de ventas en SQL Server 2019 con alta disponibilidad AlwaysOn

## 1. Contexto

Una tienda necesita guardar sus clientes, sus productos y sus ventas en una base de datos que no se pare cuando falla un servidor. SQL Server es el gestor de bases de datos de Microsoft y trae dos piezas para eso: el motor con su lenguaje T-SQL para diseñar y usar la base, y los **grupos de disponibilidad AlwaysOn** para tener una copia viva de la base en otro servidor que toma el relevo si el primero cae.

En la red `192.168.60.0/24` del curso ya está `vm-win-dc01`, el controlador del dominio `lab.internal` del proyecto 3, con sus usuarios y sus grupos. SQL Server va en dos servidores nuevos unidos a ese dominio.

En esta práctica se instala SQL Server 2019 Developer con SQL Server Management Studio, se diseña y se construye desde cero la base de datos de ventas de una tienda con sus vistas, sus procedimientos almacenados y sus copias de seguridad, y se pone esa base en alta disponibilidad con AlwaysOn y pruebas de failover. El proyecto final es el **control de ventas de una tienda con alta disponibilidad**, documentado entero.

## 2. Objetivos de aprendizaje

Al finalizar la práctica, la persona será capaz de:

1. Instalar y configurar SQL Server 2019 y SQL Server Management Studio.
2. Crear una base de datos desde cero y diseñar sus tablas con los campos y los tipos de datos adecuados.
3. Relacionar las tablas con claves primarias y foráneas.
4. Insertar, consultar, actualizar y eliminar registros con T-SQL.
5. Crear vistas, procedimientos almacenados y copias de seguridad básicas.
6. Montar un grupo de disponibilidad AlwaysOn y comprobar con pruebas de failover que la base sigue disponible cuando cae un servidor.

## 3. Componentes del proyecto

La práctica usa **dos máquinas virtuales nuevas** con SQL Server, `vm-win-sql01` y `vm-win-sql02`, y reutiliza el controlador de dominio `vm-win-dc01` del proyecto 3 y el servidor Zabbix `vm-ubu-zbx` del proyecto 2. Los dos nodos forman un clúster de conmutación por error y un grupo de disponibilidad con la base `TiendaVentas`.

![Arquitectura del laboratorio: los usuarios de Ventas llegan por el listener pro04-ventas-lsn a la réplica principal de vm-win-sql01, que envía el log a vm-win-sql02 por el 5022, el clúster pro04-clu usa un testigo en vm-win-dc01 y Zabbix en vm-ubu-zbx vigila los dos nodos](../img/arquitectura.svg)

> ***Diagrama 01:*** los usuarios de Ventas se conectan siempre al listener `pro04-ventas-lsn` por el `1433` y el listener los lleva a la réplica principal. La principal manda el log de `TiendaVentas` a la secundaria por el `5022`, el clúster `pro04-clu` desempata con un testigo en `vm-win-dc01` y Zabbix en `vm-ubu-zbx` vigila los dos nodos por el `10050`.

| Elemento | Función |
|---|---|
| PC con Windows (`192.168.60.1`) | VMware Workstation y la carpeta `solucion/` del proyecto, que las VM Windows ven como carpeta compartida |
| `vm-win-dc01` (`192.168.60.80`) | La VM del proyecto 3: Windows Server 2022, controlador de `lab.internal` con DNS y DHCP. Tiene las cuentas de servicio de SQL Server y el testigo del clúster `\\vm-win-dc01\Testigo` |
| `vm-win-sql01` (`192.168.60.64`) | Windows Server 2019 Standard Evaluation (1809, compilación 17763.3650) unido a `lab.internal`. SQL Server 2019 Developer (15.0.2000.5) y SSMS 22. Réplica principal. 4 GB RAM · 1 vCPU · 50 GB |
| `vm-win-sql02` (`192.168.60.65`) | Igual que `vm-win-sql01` pero sin SSMS. Réplica secundaria. 4 GB RAM · 1 vCPU · 50 GB |
| `pro04-clu` (`192.168.60.66`) | Clúster de conmutación por error (WSFC) de los dos nodos, sin almacenamiento compartido |
| `pro04-ventas-lsn` (`192.168.60.67`) | Listener del grupo de disponibilidad `ag-ventas` en el `1433`: el nombre al que se conectan los clientes |
| `vm-ubu-zbx` (`192.168.60.62`) | La VM del proyecto 2: Zabbix 7.4.16. Vigila los dos nodos con Zabbix Agent 2 y la plantilla `MSSQL by Zabbix agent 2`. Ninguna tarea lo nombra pero la arquitectura lo incluye, así que su alta va en el [PASO 7](07-vigilar-zabbix.md) antes de la comprobación final |

- **Red**: cada VM tiene el Adaptador 1 en NAT (VMnet8) y el Adaptador 2 en Sólo host (VMnet1, `192.168.60.0/24`). En Windows se llaman `NAT` y `LAB`. En los dos nodos la NAT solo se usa para instalar y se deshabilita antes de crear el clúster.
- **Puertos**: SQL Server y el listener en el `1433`, el endpoint de AlwaysOn en el `5022`, SMB en el `445` para el testigo, el clúster en el `3343` y el agente de Zabbix en el `10050`.
- **Archivos**: las VM Windows ven la carpeta `solucion/` del PC como carpeta compartida de VMware (`\\vmware-host\Shared Folders\alten-proyecto-04`) y los scripts se lanzan desde ahí.
- **Direcciones**: `192.168.60.66` y `192.168.60.67` no son máquinas sino la IP del clúster `pro04-clu` y la del listener `pro04-ventas-lsn`.

## 4. Infraestructura previa

- El proyecto 3 terminado: `vm-win-dc01` en marcha con el dominio `lab.internal`, la OU `Servicios TI` y el grupo `GG-Ventas` con sus usuarios.
- El proyecto 2 terminado: `vm-ubu-zbx` con Zabbix 7.4.16 y el grupo de hosts `Servidores Windows` del proyecto 3.
- PC con VMware Workstation, las redes VMnet1 (Sólo host, `192.168.60.0/24`) y VMnet8 (NAT) y RAM para `vm-win-dc01`, `vm-win-sql01`, `vm-win-sql02` y `vm-ubu-zbx` a la vez.
- ISO de evaluación de Windows Server 2019 en español, en `E:\Sistemas Operativos`.
- ISO de SQL Server 2019 Developer (`SQLServer2019-x64-ENU-Dev.iso`).
- El instalador de SQL Server Management Studio 22.
- Los MSI de Zabbix Agent 2 7.4.16 para Windows: el del agente y el de los plugins.

## 5. Enunciado

La práctica se organiza en cuatro bloques. Los tres primeros se trabajan en orden sobre la misma base de datos y el cuarto los reúne.

### Bloque 1 · SQL Server 2019

#### Tarea 1.1 · Instalación y configuración

**Objetivo:** tener un servidor de bases de datos funcionando en dos Windows Server 2019 del dominio.

1. Instalar y configurar SQL Server 2019 Developer en `vm-win-sql01` y `vm-win-sql02`.
2. Instalar y configurar SQL Server Management Studio en `vm-win-sql01`.

### Bloque 2 · Base de datos de ventas

Desarrollar la base de datos `TiendaVentas` para un sistema básico de control de ventas de una tienda, utilizando SQL Server 2019. La base de datos debe incluir la gestión de:

- Clientes.
- Productos.
- Categorías.
- Ventas.
- Detalle de ventas.
- Usuarios del sistema: las personas que usan la aplicación de la tienda, con su contraseña guardada como hash.

#### Tarea 2.1 · Base de datos y tablas

**Objetivo:** crear la estructura de la base de datos.

1. Crear una base de datos desde cero.
2. Diseñar tablas con sus respectivos campos y tipos de datos.
3. Establecer relaciones entre tablas mediante claves primarias y foráneas.

#### Tarea 2.2 · Registros

**Objetivo:** trabajar con los datos de la base.

1. Insertar, consultar, actualizar y eliminar registros.

#### Tarea 2.3 · Vistas, procedimientos y respaldos

**Objetivo:** añadir a la base los objetos y las copias de un sistema real.

1. Crear vistas.
2. Crear procedimientos almacenados.
3. Crear respaldos básicos (completo, diferencial y de log) y probar que se restauran.

### Bloque 3 · Tarea HA en SQL Server

#### Tarea 3.1 · AlwaysOn

**Objetivo:** que la base de datos de ventas siga disponible si cae un servidor.

1. Montar un grupo de disponibilidad AlwaysOn de dos nodos con su listener.

#### Tarea 3.2 · Failover

**Objetivo:** comprobar que la alta disponibilidad funciona.

1. Hacer pruebas de failover.

### Bloque 4 · Proyecto final: «Control de ventas de una tienda con alta disponibilidad»

**Objetivo:** reunir todo lo anterior en un sistema documentado.

La entrega final reúne:

1. SQL Server 2019 y SQL Server Management Studio instalados y configurados.
2. La base de datos de ventas con sus tablas, relaciones, vistas, procedimientos almacenados y respaldos.
3. AlwaysOn montado y las pruebas de failover hechas.
4. El trabajo realizado documentado.

## 6. Entregables

| Entregable | Descripción |
|---|---|
| Carpeta `docs/` | Este enunciado y un archivo por paso (`01-instalar-sql-server.md` a `08-comprobar-proyecto.md`) con lo realizado |
| Carpeta `img/` | El diagrama de la arquitectura, el modelo entidad-relación de `TiendaVentas` y los de los pasos |
| Carpeta `solucion/` | Los scripts T-SQL numerados de la base de datos, las copias y AlwaysOn ([01-crear-base.sql](../solucion/sql/01-crear-base.sql) a [19-acceso-ventas.sql](../solucion/sql/19-acceso-ventas.sql)), el script de PowerShell de comprobación final ([comprobar-proyecto.ps1](../solucion/scripts/comprobar-proyecto.ps1)) y el [README.md](../solucion/README.md) |

La entrega es individual.

## 7. Criterios de aceptación

- [ ] SQL Server 2019 y SQL Server Management Studio están instalados y configurados.
- [ ] La base de datos de ventas está creada desde cero.
- [ ] Las tablas de clientes, productos, categorías, ventas, detalle de ventas y usuarios del sistema tienen sus campos y sus tipos de datos.
- [ ] Las tablas están relacionadas con claves primarias y foráneas.
- [ ] Se insertan, consultan, actualizan y eliminan registros.
- [ ] Hay vistas, procedimientos almacenados y respaldos básicos.
- [ ] AlwaysOn está instalado.
- [ ] Las pruebas de failover están hechas.
- [ ] El trabajo realizado está documentado.

**Resultado final esperado:** una base de datos de ventas de una tienda en SQL Server con sus tablas relacionadas, sus vistas, sus procedimientos almacenados y sus copias de seguridad, en un grupo de disponibilidad AlwaysOn de dos nodos que sigue dando servicio por el mismo nombre cuando se conmuta o se apaga el servidor principal.

## 8. Normas

- Las pruebas de failover se hacen de forma controlada y dentro del laboratorio.
- No escribir contraseñas en los archivos ni en las capturas. Se teclean en las ventanas que las piden.
- Las contraseñas de los usuarios del sistema se guardan con un hash y nunca en texto plano.
- Las direcciones IP y los nombres de las máquinas son los de la tabla de arquitectura.

## 9. Recursos

- [SQLShack · Install SQL Server 2019 on Windows Server 2016 with SQL Server Always On Availability Groups](https://www.sqlshack.com/install-sql-server-2019-on-windows-server-2016-with-sql-server-always-on-availability-groups)
- [Microsoft · Requisitos del sistema de SSMS](https://learn.microsoft.com/ssms/system-requirements)
- [Microsoft · Grupos de disponibilidad AlwaysOn](https://learn.microsoft.com/es-es/sql/database-engine/availability-groups/windows/overview-of-always-on-availability-groups-sql-server)
- [Microsoft · HASHBYTES](https://learn.microsoft.com/es-es/sql/t-sql/functions/hashbytes-transact-sql)
