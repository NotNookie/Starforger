# Runs all tests. Fails on failed checks and on any script error.
# Usage: ./tests/run_tests.ps1 -Godot "C:\path\to\Godot_v4.4-stable_win64_console.exe"
# Or set the GODOT environment variable once and leave out -Godot.
param([string]$Godot = $env:GODOT)

if (-not $Godot -or -not (Test-Path $Godot)) {
    Write-Host "Godot not found. Pass -Godot with the path to the Godot *console* exe."
    exit 2
}
$project = Split-Path $PSScriptRoot -Parent
$log = New-TemporaryFile
$errors = New-TemporaryFile
$run = Start-Process -FilePath $Godot -NoNewWindow -Wait -PassThru `
    -ArgumentList "--headless --fixed-fps 60 --path `"$project`" res://tests/test_runner.tscn" `
    -RedirectStandardOutput $log -RedirectStandardError $errors
$output = @(Get-Content $log) + @(Get-Content $errors)
Remove-Item $log, $errors
$output | Where-Object { $_ -match 'FAIL|ERROR|^\s+(at:|\S)|tests,' } | ForEach-Object { Write-Host $_ }

if ($run.ExitCode -ne 0 -or ($output -match 'SCRIPT ERROR|Parse Error')) {
    Write-Host "TESTS FAILED"
    exit 1
}
Write-Host "ALL TESTS PASSED"
