param([string]$Task, [int]$WaitSec = 120)
$ErrorActionPreference='Stop'
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName='C:\SkySurf\SkySurf.exe'; $psi.Arguments='--mcp'
$psi.UseShellExecute=$false; $psi.RedirectStandardInput=$true; $psi.RedirectStandardOutput=$true; $psi.RedirectStandardError=$true; $psi.CreateNoWindow=$true
$p=[System.Diagnostics.Process]::Start($psi)
$si = $p.StandardInput; $so = $p.StandardOutput
function SendLine($s){ $si.WriteLine($s); $si.Flush() }
function ReadUntil([string]$needle, [int]$ms){
  $deadline=(Get-Date).AddMilliseconds($ms)
  while((Get-Date) -lt $deadline){
    $t = $so.ReadLineAsync()
    if(-not $t.Wait(500)){ continue }
    $l = $t.Result
    if($l -eq $null){ return $null }
    if($l.Contains($needle)){ return $l }
  }
  return $null
}
SendLine '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"smoke","version":"1"}}}'
$r1 = ReadUntil '"id":1,' 15000
SendLine '{"jsonrpc":"2.0","method":"notifications/initialized"}'
$id = 7
$req = @{ jsonrpc='2.0'; id=$id; method='tools/call'; params=@{ name='skysurf_run'; arguments=@{ task=$Task } } } | ConvertTo-Json -Depth 8 -Compress
SendLine $req
$hit = ReadUntil ('"id":' + $id + ',') ($WaitSec * 1000)
if(-not $hit){ "TIMEOUT after $WaitSec s" } else { $hit.Substring(0,[Math]::Min(1500,$hit.Length)) }
try {
  $so.Close(); $si.Close()
  if(-not $p.WaitForExit(1500)){ $p.Kill() }
  $err = $p.StandardError.ReadToEnd()
  "--- stderr tail"; ($err -split "`n" | Select-Object -Last 8) -join "`n"
} catch { "err-read: $_" }
