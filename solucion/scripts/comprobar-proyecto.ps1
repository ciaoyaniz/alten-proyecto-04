$ErrorActionPreference = 'Continue'

$listener = 'pro04-ventas-lsn'
$sqlcmd = (Get-Command 'sqlcmd.exe' -ErrorAction SilentlyContinue).Source
$fallos = 0

function Test-Punto([string]$Nombre, [scriptblock]$Prueba) {
    try {
        $ok = & $Prueba
    }
    catch {
        $ok = $false
    }
    if ($ok) { Write-Host "OK     $Nombre" }
    else { Write-Host "FALLO  $Nombre"; $script:fallos++ }
}

function Invoke-Consulta([string]$Servidor, [string]$Texto) {
    $salida = & $sqlcmd -S $Servidor -E -C -h -1 -W -Q "SET NOCOUNT ON; $Texto"
    if ($LASTEXITCODE -ne 0) { throw 'consulta fallida' }
    ($salida | Select-Object -First 1).Trim()
}

Test-Punto 'SQL Server en marcha' { (Get-Service 'MSSQLSERVER').Status -eq 'Running' }
Test-Punto 'Los dos nodos del cluster estan Up' {
    (Get-ClusterNode | Where-Object { $_.State -eq 'Up' } | Measure-Object).Count -eq 2
}
Test-Punto 'El quorum usa el testigo de recurso compartido del DC' {
    $q = Get-ClusterQuorum
    $q.QuorumType -in 'NodeAndFileShareMajority', 'Majority' -and
        $q.QuorumResource.ResourceType.Name -eq 'File Share Witness' -and
        $q.QuorumResource.State -eq 'Online'
}
Test-Punto 'El puerto 1433 del listener responde' {
    $tcp = New-Object Net.Sockets.TcpClient
    try { $tcp.ConnectAsync('192.168.60.67', 1433).Wait(3000) } finally { $tcp.Close() }
}
Test-Punto 'El listener lleva a la principal' {
    (Invoke-Consulta $listener "SELECT role_desc FROM sys.dm_hadr_availability_replica_states WHERE is_local = 1") -eq 'PRIMARY'
}
Test-Punto 'Las dos replicas estan sincronizadas y sanas' {
    (Invoke-Consulta $listener "SELECT COUNT(*) FROM sys.dm_hadr_availability_replica_states WHERE synchronization_health_desc = 'HEALTHY'") -eq '2'
}
Test-Punto 'TiendaVentas responde por el listener' {
    [int](Invoke-Consulta $listener 'SELECT COUNT(*) FROM TiendaVentas.dbo.ventas') -gt 0
}

if ($fallos -eq 0) { Write-Host 'Todas las comprobaciones han salido bien' }
else { Write-Host "$fallos comprobaciones han fallado"; exit 1 }

# Opciones configuradas:
# ----------------------
# ErrorActionPreference Continue -> una prueba que falla no corta las demas
# Test-Punto -> imprime OK o FALLO y cuenta los fallos
# Get-ClusterNode y QuorumType -> nodos y testigo; Server 2019 informa Majority con un recurso File Share Witness
# TcpClient al 1433 -> el puerto del listener esta abierto; no usa Test-NetConnection porque falla sin consola (SSH)
# consultas por el listener -> prueban el camino que usan los clientes
# role_desc con is_local -> el listener tiene que llevar a la principal
# exit 1 si hay fallos -> sirve para encadenar la comprobacion con otros scripts
