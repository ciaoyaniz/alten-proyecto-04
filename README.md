# Proyecto 04: SQL Server 2019 con AlwaysOn

La base de datos de ventas de una tienda en SQL Server 2019 Developer, con sus tablas, vistas, procedimientos almacenados y copias de seguridad, puesta en alta disponibilidad con un grupo AlwaysOn de dos nodos y probada con failovers. Forma parte del curso de ASIR de ALTEN y está montado en VMware Workstation sobre la red solo anfitrión `192.168.60.0/24`.

![Arquitectura del proyecto 04](img/arquitectura.svg)

## Máquinas

| Máquina o recurso | IP | Función |
|---|---|---|
| `vm-win-sql01` | `192.168.60.64` | Primer nodo de SQL Server |
| `vm-win-sql02` | `192.168.60.65` | Segundo nodo de SQL Server |
| Clúster `pro04-clu` | `192.168.60.66` | Clúster de conmutación por error de Windows |
| Listener `pro04-ventas-lsn` | `192.168.60.67` | Nombre por el que se conectan los clientes, en el puerto `1433` |
| `vm-win-dc01` | `192.168.60.80` | Controlador de dominio del proyecto 03 |

## Pasos

0. [Enunciado](docs/00-enunciado.md)
1. [Instalar SQL Server](docs/01-instalar-sql-server.md)
2. [Crear base y tablas](docs/02-crear-base-tablas.md)
3. [Trabajar con registros](docs/03-trabajar-registros.md)
4. [Vistas, procedimientos y respaldos](docs/04-vistas-procedimientos-respaldos.md)
5. [Montar AlwaysOn](docs/05-montar-alwayson.md)
6. [Probar el failover](docs/06-probar-failover.md)
7. [Vigilar con Zabbix](docs/07-vigilar-zabbix.md)
8. [Comprobar el proyecto](docs/08-comprobar-proyecto.md)

## Estructura

| Carpeta | Contenido |
|---|---|
| `docs/` | El enunciado y un documento por paso |
| `img/` | Los diagramas, con el modelo entidad-relación de la base |
| `solucion/` | Los scripts SQL y de PowerShell, explicados en su [README](solucion/README.md) |

## Antes de montarlo

Ningún archivo lleva contraseñas: las de `sa` y de la cuenta de servicio se escriben en su ventana al instalar. Los instaladores de SQL Server Management Studio y de Zabbix Agent 2 tampoco están en el repositorio y se descargan de sus páginas oficiales.
