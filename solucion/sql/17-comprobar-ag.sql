USE master;
GO

SELECT ag.name AS grupo, ar.replica_server_name AS replica, rs.role_desc AS rol,
       rs.operational_state_desc AS estado, rs.connected_state_desc AS conexion,
       rs.synchronization_health_desc AS salud
FROM sys.availability_groups AS ag
JOIN sys.availability_replicas AS ar ON ar.group_id = ag.group_id
JOIN sys.dm_hadr_availability_replica_states AS rs ON rs.replica_id = ar.replica_id
ORDER BY ar.replica_server_name;
GO

SELECT DB_NAME(drs.database_id) AS base, ar.replica_server_name AS replica,
       drs.synchronization_state_desc AS sincronizacion, drs.synchronization_health_desc AS salud,
       drs.is_suspended AS suspendida
FROM sys.dm_hadr_database_replica_states AS drs
JOIN sys.availability_replicas AS ar ON ar.replica_id = drs.replica_id
ORDER BY ar.replica_server_name;
GO

SELECT @@SERVERNAME AS este_nodo,
       SERVERPROPERTY('IsHadrEnabled') AS hadr_habilitado,
       (SELECT dns_name FROM sys.availability_group_listeners) AS listener;
GO

-- Opciones configuradas:
-- ----------------------
-- primera consulta -> rol, conexion y salud de cada replica
-- segunda consulta -> estado de TiendaVentas en cada replica
-- SYNCHRONIZED y HEALTHY -> el estado bueno de una replica sincrona
-- tercera consulta -> en que nodo estoy y si el listener existe
-- sin filtro is_local -> en la principal se ven las dos replicas
