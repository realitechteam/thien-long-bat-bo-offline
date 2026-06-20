# Tải & giải nén client game từ GitHub Releases về thư mục ./client
# Dùng cho TLBB-Choi.cmd (chạy tự động lần đầu).
$ErrorActionPreference = 'Stop'
$repo   = 'realitechteam/thien-long-bat-bo-offline'
$asset  = 'client.zip'
$root   = Split-Path -Parent $PSScriptRoot      # thư mục gốc repo
$dest   = Join-Path $root 'client'
$zip    = Join-Path $root $asset

if (Test-Path (Join-Path $dest 'Bin\Game.exe')) {
  Write-Host 'Client da co san.'; exit 0
}

Write-Host "Tai client tu GitHub Releases ($repo)..."

# Ưu tiên gh CLI (nhanh, có resume); fallback sang tải trực tiếp URL public.
$downloaded = $false
if (Get-Command gh -ErrorAction SilentlyContinue) {
  try {
    gh release download --repo $repo --pattern $asset --output $zip --clobber
    if (Test-Path $zip) { $downloaded = $true }
  } catch { Write-Host "gh download loi, thu cach khac..." }
}
if (-not $downloaded) {
  $url = "https://github.com/$repo/releases/latest/download/$asset"
  Write-Host "Tai tu: $url"
  Invoke-WebRequest -Uri $url -OutFile $zip
}

Write-Host 'Giai nen client...'
if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
Expand-Archive -Path $zip -DestinationPath $dest -Force
Remove-Item $zip -Force

# Nếu zip có 1 thư mục con bao ngoài, dời nội dung lên ./client
if (-not (Test-Path (Join-Path $dest 'Bin\Game.exe'))) {
  $inner = Get-ChildItem $dest -Directory | Where-Object { Test-Path (Join-Path $_.FullName 'Bin\Game.exe') } | Select-Object -First 1
  if ($inner) {
    Get-ChildItem $inner.FullName -Force | Move-Item -Destination $dest -Force
    Remove-Item $inner.FullName -Recurse -Force
  }
}

if (Test-Path (Join-Path $dest 'Bin\Game.exe')) {
  Write-Host 'Client san sang.'
} else {
  Write-Error 'Khong tim thay Bin\Game.exe sau khi giai nen.'
}
