#requires -Version 7.0
param(
    [Parameter(Mandatory)][string]$Executable,
    [Parameter(Mandatory)][string[]]$EngineArguments,
    [Parameter(Mandatory)][string]$LogPrefix,
    [int]$TimeoutSeconds = 120,
    [string]$WorkingDirectory = (Split-Path -Parent $PSScriptRoot)
)
$ErrorActionPreference = 'Stop'
if ($TimeoutSeconds -lt 1) { throw 'TimeoutSeconds must be positive.' }
$Executable = (Resolve-Path -LiteralPath $Executable).Path
# Launch the engine itself, not the console wrapper's child process.
if ($Executable.EndsWith('_console.exe')) {
    $native = $Executable.Replace('_console.exe', '.exe')
    if (Test-Path -LiteralPath $native) { $Executable = $native }
}
$LogPrefix = [IO.Path]::GetFullPath($LogPrefix)
[IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($LogPrefix)) | Out-Null
if ($IsWindows -and -not ('HexProcessErrorMode' -as [type])) {
    Add-Type 'using System.Runtime.InteropServices; public static class HexProcessErrorMode { [DllImport("kernel32.dll")] public static extern uint SetErrorMode(uint mode); [DllImport("kernel32.dll")] public static extern uint GetErrorMode(); }'
}
$process = [Diagnostics.Process]::new()
$process.StartInfo.FileName = $Executable
$process.StartInfo.WorkingDirectory = $WorkingDirectory
$process.StartInfo.UseShellExecute = $false
$process.StartInfo.CreateNoWindow = $true
$process.StartInfo.RedirectStandardOutput = $true
$process.StartInfo.RedirectStandardError = $true
foreach ($argument in $EngineArguments) { $process.StartInfo.ArgumentList.Add($argument) }
$record = [ordered]@{ executable=$Executable; arguments=$EngineArguments; started=(Get-Date).ToString('o'); pid=$null; finished=$null; exit_code=$null; timed_out=$false; error=$null }
$stdout = $null
$stderr = $null
try {
    if ($IsWindows) { $oldMode = [HexProcessErrorMode]::GetErrorMode(); [HexProcessErrorMode]::SetErrorMode($oldMode -bor 3) | Out-Null }
    try { $process.Start() | Out-Null }
    finally { if ($IsWindows) { [HexProcessErrorMode]::SetErrorMode($oldMode) | Out-Null } }
    $record.pid = $process.Id
    $record | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath ($LogPrefix + '.process.json')
    $stdout = $process.StandardOutput.ReadToEndAsync()
    $stderr = $process.StandardError.ReadToEndAsync()
    if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
        $record.timed_out = $true
        $process.Kill($true)
        if (-not $process.WaitForExit(10000)) { throw 'Owned process did not exit after termination.' }
    }
    $record.exit_code = $process.ExitCode
    if ($record.timed_out) { throw "Godot exceeded $TimeoutSeconds seconds. See $LogPrefix.process.json" }
    if ($record.exit_code -ne 0) { throw "Godot exited with $($record.exit_code). See $LogPrefix.stderr.log" }
} catch {
    $record.error = $_.Exception.Message
    throw
} finally {
    if ($null -ne $stdout -and $stdout.Wait(5000)) { [IO.File]::WriteAllText($LogPrefix + '.stdout.log', $stdout.Result) }
    if ($null -ne $stderr -and $stderr.Wait(5000)) { [IO.File]::WriteAllText($LogPrefix + '.stderr.log', $stderr.Result) }
    $record.finished = (Get-Date).ToString('o')
    $record | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath ($LogPrefix + '.process.json')
    $process.Dispose()
}
Write-Output "Godot completed. Evidence: $LogPrefix.process.json"
