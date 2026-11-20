$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
$logFolder = Join-Path (Get-Location) 'nhat-ky-kiem-tra'
New-Item -ItemType Directory -Path $logFolder -Force | Out-Null
$checks = @(
  @{ Name = 'dependencies'; Args = @('pub', 'get') },
  @{ Name = 'analyze'; Args = @('analyze') },
  @{ Name = 'test'; Args = @('test', '--reporter', 'expanded') },
  @{ Name = 'build'; Args = @('build', 'apk', '--debug') }
)
$results = @()
foreach ($check in $checks) {
  $path = Join-Path $logFolder ($check.Name + '.log')
  $flutterArgs = $check.Args
  & flutter @flutterArgs 2>&1 | Tee-Object -FilePath $path
  $exit = $LASTEXITCODE
  $results += @{ check = $check.Name; exit = $exit; log = $path }
  $results | ConvertTo-Json -Depth 4 | Set-Content -Encoding utf8 (Join-Path $logFolder 'ket-qua.json')
  if ($exit -ne 0) { throw ('Buoc ' + $check.Name + ' chua dat. Da luu log de kiem tra.') }
}
Write-Host 'Kiem tra dat. Dang mo app tren emulator-5554.'
flutter run -d emulator-5554
