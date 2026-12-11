USE master;
GO

IF NOT EXISTS (SELECT 1 FROM sys.availability_group_listeners WHERE dns_name = N'pro04-ventas-lsn')
    ALTER AVAILABILITY GROUP [ag-ventas]
    ADD LISTENER N'pro04-ventas-lsn' (
        WITH IP ((N'192.168.60.67', N'255.255.255.0')),
        PORT = 1433);
GO

SELECT l.dns_name, l.port, ip.ip_address, ip.ip_subnet_mask, ip.state_desc
FROM sys.availability_group_listeners AS l
JOIN sys.availability_group_listener_ip_addresses AS ip ON ip.listener_id = l.listener_id;
GO

-- Opciones configuradas:
-- ----------------------
-- IF NOT EXISTS (... dns_name ...) -> no crea el listener dos veces
-- ADD LISTENER con 16 caracteres -> T-SQL lo admite y el asistente de SSMS no
-- WITH IP ((ip, mascara)) -> una sola subred, la del laboratorio
-- PORT = 1433 -> los clientes entran por el puerto de siempre
