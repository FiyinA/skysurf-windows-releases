param([string]$Task, [int]$WaitSec = 120)
$ErrorActionPreference='Stop'
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName='C:\SkySurf\SkySurf.exe'; $psi.Arguments='--mcp'
$psi.UseShellExecute=$false; $psi.RedirectStandardInput=$true; $psi.RedirectStandardOutput=$true; $psi.RedirectStandardError=$true; $psi.CreateNoWindow=$true
$p=[System.Diagnostics.Process]::Start($psi)
$log = New-Object System.Collections.ArrayList
$p.add_OutputDataReceived({ param($s,$e) if($e.Data){ $script:log.Add($e.Data) } })
$p.add_ErrorDataReceived({ param($s,$e) if($e.Data){ $script:err.Add($e.Data) } })
$script:err = New-Object System.Collections.ArrayList
$p.BeginOutputReadLine(); $p.BeginErrorReadLine()
$p.StandardInput.WriteLine('{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"smoke","version":"1"}}}')
$p.StandardInput.Flush(); Start-Sleep -Milliseconds 2000
$p.StandardInput.WriteLine('{"jsonrpc":"2.0","method":"notifications/initialized"}')
$id = [int]($WaitSec - 1)
$req = @{ jsonrpc='2.0'; id=$id; method='tools/call'; params=@{ name='skysurf_run'; arguments=@{ task=$Task } } } | ConvertTo-Json -Depth 8 -Compress
$p.StandardInput.WriteLine($req); $p.StandardInput.Flush()
$deadline = (Get-Date).AddSeconds($WaitSec)
$hit = $null
while ((Get-Date) -lt $deadline) {
  Start-Sleep -Milliseconds 500
  foreach ($l in @($script:log)) { if ($l -match ('"id":' + $id + ',')) { $hit = $l } }
  if ($hit) { break }
}
if (-not $hit) { "TIMEOUT after $WaitSec s" } else { $hit.Substring(0, [Math]::Min(1500, $hit.Length)) }
"--- stderr tail"
$script:err | Select-Object -Last 8
try { $p.Kill() } catch {}
