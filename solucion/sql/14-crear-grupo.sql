USE master;
GO

IF NOT EXISTS (SELECT 1 FROM sys.availability_groups WHERE name = N'ag-ventas')
    CREATE AVAILABILITY GROUP [ag-ventas]
    WITH (AUTOMATED_BACKUP_PREFERENCE = SECONDARY, DB_FAILOVER = ON)
    FOR DATABASE [TiendaVentas]
    REPLICA ON
        N'VM-WIN-SQL01' WITH (
            ENDPOINT_URL = N'TCP://vm-win-sql01.lab.internal:5022',
            AVAILABILITY_MODE = SYNCHRONOUS_COMMIT,
            FAILOVER_MODE = AUTOMATIC,
            SEEDING_MODE = AUTOMATIC,
            BACKUP_PRIORITY = 50,
            SECONDARY_ROLE (ALLOW_CONNECTIONS = NO)),
        N'VM-WIN-SQL02' WITH (
            ENDPOINT_URL = N'TCP://vm-win-sql02.lab.internal:5022',
            AVAILABILITY_MODE = SYNCHRONOUS_COMMIT,
            FAILOVER_MODE = AUTOMATIC,
            SEEDING_MODE = AUTOMATIC,
            BACKUP_PRIORITY = 50,
            SECONDARY_ROLE (ALLOW_CONNECTIONS = NO));
GO

SELECT ag.name AS grupo, ar.replica_server_name AS replica, ar.availability_mode_desc AS modo,
       ar.failover_mode_desc AS conmutacion, ar.seeding_mode_desc AS siembra
FROM sys.availability_groups AS ag
JOIN sys.availability_replicas AS ar ON ar.group_id = ag.group_id;
GO

-- Opciones configuradas:
-- ----------------------
-- IF NOT EXISTS (...) -> se puede repetir sin crear dos grupos
-- DB_FAILOVER = ON -> la replica pasa si la base deja de responder
-- N'VM-WIN-SQL01' y 02 -> tienen que ser los nombres reales de @@SERVERNAME
-- ENDPOINT_URL con el nombre completo -> el FQDN lab.internal lo resuelve el DNS
-- SYNCHRONOUS_COMMIT y AUTOMATIC -> sin perdida de datos y con relevo automatico
-- SEEDING_MODE = AUTOMATIC -> la base se copia sola a la secundaria
-- ALLOW_CONNECTIONS = NO -> la secundaria no acepta lecturas
