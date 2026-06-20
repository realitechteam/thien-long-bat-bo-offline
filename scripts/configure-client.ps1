# =============================================================================
#  configure-client.ps1 - Trỏ client game về địa chỉ server của bạn
#  Dùng để đóng gói client phát cho người chơi (thay 127.0.0.1 bằng IP/domain server).
#
#    powershell -File scripts\configure-client.ps1 -ServerIp 103.124.95.10 -ClientDir .\client
# =============================================================================
param(
  [Parameter(Mandatory=$true)][string]$ServerIp,
  [string]$ClientDir = ".\client"
)
$ErrorActionPreference = 'Stop'

$ls  = Join-Path $ClientDir 'Patch\loginserver.txt'
$cfg = Join-Path $ClientDir 'Bin\System.cfg'
if (-not (Test-Path $ls)) { throw "Khong thay $ls - kiem tra -ClientDir" }

# loginserver.txt: doi moi IP:7384 thanh <ServerIp>:7384 (giu encoding goc)
$bytes = [System.IO.File]::ReadAllBytes($ls)
$text  = [System.Text.Encoding]::GetEncoding(1252).GetString($bytes)
$text  = [regex]::Replace($text, '\d{1,3}(\.\d{1,3}){3}:7384', "${ServerIp}:7384")
[System.IO.File]::WriteAllBytes($ls, [System.Text.Encoding]::GetEncoding(1252).GetBytes($text))
Write-Host "Da cap nhat loginserver.txt -> ${ServerIp}:7384"

# System.cfg: GameServer_Address (du phong)
if (Test-Path $cfg) {
  (Get-Content $cfg) -replace '^(GameServer_Address\s*=).*', "`$1$ServerIp" | Set-Content $cfg
  Write-Host "Da cap nhat System.cfg GameServer_Address -> $ServerIp"
}
Write-Host "Xong. Nen client thanh zip va phat cho nguoi choi."
