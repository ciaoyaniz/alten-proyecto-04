USE master;
GO

IF NOT EXISTS (SELECT 1 FROM sys.availability_replicas AS ar
               JOIN sys.dm_hadr_availability_replica_states AS rs ON rs.replica_id = ar.replica_id
               WHERE rs.is_local = 1)
    ALTER AVAILABILITY GROUP [ag-ventas] JOIN;
GO

ALTER AVAILABILITY GROUP [ag-ventas] GRANT CREATE ANY DATABASE;
GO

SELECT ag.name AS grupo, rs.role_desc AS rol, rs.connected_state_desc AS conexion,
       rs.synchronization_health_desc AS salud
FROM sys.availability_groups AS ag
JOIN sys.dm_hadr_availability_replica_states AS rs ON rs.group_id = ag.group_id
WHERE rs.is_local = 1;
GO

-- Opciones configuradas:
-- ----------------------
-- IF NOT EXISTS (... is_local = 1) -> no se une dos veces
-- JOIN -> esta replica entra en el grupo que creo la principal
-- GRANT CREATE ANY DATABASE -> deja que la siembra automatica cree la base
-- SELECT final -> tiene que salir SECONDARY y CONNECTED
