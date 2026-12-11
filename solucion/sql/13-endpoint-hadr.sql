USE master;
GO

IF NOT EXISTS (SELECT 1 FROM sys.endpoints WHERE type_desc = N'DATABASE_MIRRORING')
    CREATE ENDPOINT [Hadr_endpoint]
        STATE = STARTED
        AS TCP (LISTENER_PORT = 5022)
        FOR DATABASE_MIRRORING (
            ROLE = ALL,
            AUTHENTICATION = WINDOWS NEGOTIATE,
            ENCRYPTION = REQUIRED ALGORITHM AES);
GO

IF SUSER_ID(N'LAB\svc-sql') IS NULL
    CREATE LOGIN [LAB\svc-sql] FROM WINDOWS;
GO

GRANT CONNECT ON ENDPOINT::[Hadr_endpoint] TO [LAB\svc-sql];
GO

SELECT e.name, e.state_desc, t.port, e.role_desc
FROM sys.database_mirroring_endpoints AS e
JOIN sys.tcp_endpoints AS t ON t.endpoint_id = e.endpoint_id;
SELECT SERVERPROPERTY('IsHadrEnabled') AS hadr_habilitado;
GO

-- Opciones configuradas:
-- ----------------------
-- IF NOT EXISTS (...) -> solo hay un endpoint de este tipo por instancia
-- LISTENER_PORT = 5022 -> el puerto que abre el cortafuegos
-- ROLE = ALL -> la replica puede ser principal y secundaria
-- AUTHENTICATION = WINDOWS NEGOTIATE -> usa Kerberos o NTLM con la cuenta del servicio
-- ENCRYPTION = REQUIRED ALGORITHM AES -> el log viaja cifrado
-- GRANT CONNECT -> la cuenta de servicio de la otra replica puede conectar
-- hadr_habilitado -> tiene que salir 1 en los dos nodos
