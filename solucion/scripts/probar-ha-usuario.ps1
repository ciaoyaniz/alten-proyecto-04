param([int]$Segundos = 1)

$cadena = 'Server=pro04-ventas-lsn;Database=TiendaVentas;Integrated Security=SSPI;Connect Timeout=5;MultiSubnetFailover=True;Pooling=False'
$consulta = "SELECT @@SERVERNAME + '|' + SUSER_SNAME() + '|' + CAST((SELECT COUNT(*) FROM dbo.ventas) AS varchar(10))"
$anterior = $null
$inicioCorte = $null

Write-Host "Entrando a pro04-ventas-lsn como $env:USERDOMAIN\$env:USERNAME. Ctrl+C para parar."

while ($true) {
    $hora = Get-Date
    $conexion = $null
    try {
        $conexion = New-Object System.Data.SqlClient.SqlConnection $cadena
        $conexion.Open()
        $comando = $conexion.CreateCommand()
        $comando.CommandText = $consulta
        $nodo, $usuario, $ventas = $comando.ExecuteScalar() -split '\|'
        if ($inicioCorte) {
            $corte = [int]($hora - $inicioCorte).TotalSeconds
            Write-Host ('{0:HH:mm:ss}  VUELVE el servicio tras {1} s sin conexion' -f $hora, $corte) -ForegroundColor Yellow
            $inicioCorte = $null
        }
        if ($anterior -and $nodo -ne $anterior) {
            Write-Host ('{0:HH:mm:ss}  CAMBIO de principal: {1} -> {2}' -f $hora, $anterior, $nodo) -ForegroundColor Yellow
        }
        $anterior = $nodo
        Write-Host ('{0:HH:mm:ss}  OK     {1} | {2} | ventas: {3}' -f $hora, $nodo, $usuario, $ventas) -ForegroundColor Green
    }
    catch {
        if (-not $inicioCorte) { $inicioCorte = $hora }
        Write-Host ('{0:HH:mm:ss}  FALLO  {1}' -f $hora, $_.Exception.GetBaseException().Message) -ForegroundColor Red
    }
    finally {
        if ($conexion) { $conexion.Dispose() }
    }
    Start-Sleep -Seconds $Segundos
}

# Opciones configuradas:
# ----------------------
# Integrated Security=SSPI -> entra con la cuenta de Windows que abre la ventana, no con la de administradora
# Server=pro04-ventas-lsn -> el mismo nombre que usan los clientes, nunca el de un nodo
# Pooling=False -> cada vuelta es una conexion nueva y se ve el corte real
# MultiSubnetFailover=True -> prueba las IP del listener en paralelo y reconecta antes
# Connect Timeout=5 -> durante el relevo falla rapido en vez de quedarse colgado
# System.Data.SqlClient -> viene con .NET Framework y no hace falta instalar sqlcmd
# SUSER_SNAME() -> demuestra con que usuario ha entrado
# CAMBIO y VUELVE -> marcan en amarillo el relevo y los segundos sin servicio
