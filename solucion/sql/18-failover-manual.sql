USE master;
GO

IF EXISTS (SELECT 1 FROM sys.dm_hadr_availability_replica_states WHERE is_local = 1 AND role_desc = N'SECONDARY')
    ALTER AVAILABILITY GROUP [ag-ventas] FAILOVER;
ELSE
    PRINT N'Este nodo ya es la principal: ejecutar el script en la secundaria';
GO

SELECT @@SERVERNAME AS este_nodo, rs.role_desc AS rol, rs.synchronization_health_desc AS salud
FROM sys.dm_hadr_availability_replica_states AS rs
WHERE rs.is_local = 1;
GO

-- Opciones configuradas:
-- ----------------------
-- se ejecuta en la secundaria -> FAILOVER es el comando de la que quiere ser principal
-- FAILOVER sin FORCE_FAILOVER_ALLOW_DATA_LOSS -> relevo planificado sin perdida
-- IF EXISTS (... SECONDARY) -> no hace nada si el nodo ya es la principal
-- SELECT final -> el nodo tiene que salir como PRIMARY
