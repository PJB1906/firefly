# Windows only. Pass the key to the chosen process, never as a command argument.
param(
  [Parameter(Mandatory=$true)]
  [ValidateSet('Save','Haiku','Sonnet','Server')]
  [string]$Action,
  [switch]$UseCredits,
  [switch]$TwoStep
)
$ErrorActionPreference = 'Stop'
$dir = Join-Path $env:LOCALAPPDATA 'Firefly'
$path = Join-Path $dir 'anthropic.dpapi'
if ($Action -eq 'Save') {
  $secret = Read-Host 'Anthropic API key' -AsSecureString
  try {
    if ($secret.Length -lt 20) {throw 'Invalid key length.'}
    [void][IO.Directory]::CreateDirectory($dir)
    [IO.File]::WriteAllText($path, (ConvertFrom-SecureString $secret))
  } finally { $secret.Dispose() }
  return
}
$secret = ConvertTo-SecureString ([IO.File]::ReadAllText($path))
try {
  $info = [Diagnostics.ProcessStartInfo]::new()
  $info.WorkingDirectory = (Resolve-Path (Join-Path $PSScriptRoot '../firefly_server')).Path
  $info.UseShellExecute = $false
  $bin = Split-Path (Get-Command dart).Source
  $dart = Join-Path $bin 'cache/dart-sdk/bin/dart.exe'
  if (!(Test-Path $dart)) { $dart = (Get-Command dart.exe).Source }
  $info.FileName = $dart
  if ($Action -eq 'Server') {
    $name = 'SERVERPOD_PASSWORD_anthropicKey'
    foreach ($item in @{API='8170';INSIGHTS='8171';WEB='8172'}.GetEnumerator()) {
      $info.EnvironmentVariables["SERVERPOD_$($item.Name)_SERVER_PORT"] = $item.Value
      $info.EnvironmentVariables["SERVERPOD_$($item.Name)_SERVER_PUBLIC_PORT"] = $item.Value
    }
    $info.EnvironmentVariables['SERVERPOD_DATABASE_PORT'] = '8173'
    $info.EnvironmentVariables['SERVERPOD_DATABASE_DATA_PATH'] = '.serverpod/claude/pgdata'
    $info.Arguments = 'bin/main.dart --mode development --apply-migrations'
  } else {
    $name = 'ANTHROPIC_API_KEY'
    if (!$UseCredits) { throw 'Paid benchmark disabled. Use -UseCredits explicitly.' }
    $info.Arguments = 'tool/compare.dart ' + $Action.ToLowerInvariant() + ' --use-credits'
    if ($TwoStep) { $info.Arguments += ' --two-step' }
  }
  $info.EnvironmentVariables[$name] = ([Net.NetworkCredential]::new('', $secret)).Password
  $process = [Diagnostics.Process]::Start($info)
  $info.EnvironmentVariables.Remove($name)
  $process.WaitForExit()
  if ($process.ExitCode -ne 0) { throw 'Flight Director stopped with an error.' }
} finally { $secret.Dispose() }
