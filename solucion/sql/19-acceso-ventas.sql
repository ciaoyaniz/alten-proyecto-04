USE master;
GO

IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = N'LAB\GG-Ventas')
    CREATE LOGIN [LAB\GG-Ventas] FROM WINDOWS;
GO

IF EXISTS (SELECT 1 FROM sys.dm_hadr_availability_replica_states WHERE is_local = 1 AND role_desc = N'PRIMARY')
    EXEC (N'
USE TiendaVentas;
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N''LAB\GG-Ventas'')
    CREATE USER [LAB\GG-Ventas] FOR LOGIN [LAB\GG-Ventas];
ALTER ROLE db_datareader ADD MEMBER [LAB\GG-Ventas];
GRANT EXECUTE ON SCHEMA::dbo TO [LAB\GG-Ventas];
');
ELSE
    PRINT N'Este nodo es la secundaria: el usuario de TiendaVentas le llega desde la principal';
GO

SELECT @@SERVERNAME AS este_nodo, name AS login, type_desc AS tipo
FROM sys.server_principals
WHERE name = N'LAB\GG-Ventas';
GO

-- Opciones configuradas:
-- ----------------------
-- se ejecuta en los dos nodos -> los logins no viajan con el grupo de disponibilidad
-- FROM WINDOWS sobre el grupo -> entra cualquier miembro de GG-Ventas con su cuenta del dominio
-- SID del login sacado de AD -> es el mismo en los dos nodos y el usuario no se queda huerfano
-- usuario solo en la principal -> la base de la secundaria es de solo lectura y lo recibe por el log
-- EXEC dinamico -> USE TiendaVentas no se ejecuta en la secundaria, donde la base no se puede abrir
-- db_datareader -> el usuario lee las tablas y las vistas
-- EXECUTE en el esquema dbo -> registra ventas con los procedimientos y no escribe en las tablas directamente
