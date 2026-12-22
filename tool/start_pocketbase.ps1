# Arranca el PocketBase de Conn3ct si no está en marcha.
#
#   powershell -ExecutionPolicy Bypass -File tool\start_pocketbase.ps1
#   ... -RegisterAtLogon   crea además el acceso directo de inicio de sesión
#
# Escucha en toda la red local para que otros dispositivos puedan conectarse.
param(
  [string]$PocketBaseDir = "$HOME\OneDrive\Desktop\PocketBase",
  [string]$Listen = '0.0.0.0:8090',
  [switch]$RegisterAtLogon
)
$ErrorActionPreference = 'Stop'
$health = "http://127.0.0.1:$($Listen.Split(':')[-1])/api/health"

function Test-Server {
  try {
    (Invoke-WebRequest $health -UseBasicParsing -TimeoutSec 3).StatusCode -eq 200
  } catch {
    $false
  }
}

if ($RegisterAtLogon) {
  $startup = [Environment]::GetFolderPath('Startup')
  $shortcut = (New-Object -ComObject WScript.Shell).CreateShortcut("$startup\Conn3ct PocketBase.lnk")
  $shortcut.TargetPath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
  $shortcut.Arguments = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$PSCommandPath`" -PocketBaseDir `"$PocketBaseDir`" -Listen $Listen"
  $shortcut.WorkingDirectory = $PocketBaseDir
  $shortcut.WindowStyle = 7
  $shortcut.Save()
  Write-Output "Arranque al iniciar sesion: $($shortcut.FullName)"
}

if (Test-Server) {
  Write-Output 'PocketBase ya estaba en marcha.'
  exit 0
}

# El secreto vive en el entorno del usuario, nunca en el repositorio.
$env:SERAPH_INVITATION_PEPPER = [Environment]::GetEnvironmentVariable('SERAPH_INVITATION_PEPPER', 'User')
if (-not $env:SERAPH_INVITATION_PEPPER) {
  Write-Warning 'Falta SERAPH_INVITATION_PEPPER: las invitaciones no funcionaran.'
}

Start-Process -FilePath "$PocketBaseDir\pocketbase.exe" -ArgumentList 'serve', "--http=$Listen" `
  -WorkingDirectory $PocketBaseDir -WindowStyle Hidden
foreach ($attempt in 1..20) {
  Start-Sleep -Milliseconds 500
  if (Test-Server) {
    Write-Output "PocketBase en marcha en $Listen."
    exit 0
  }
}
Write-Error "PocketBase no respondio en $health."
