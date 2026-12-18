[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateSet('Check', 'Path', 'Editor', 'Export')]
    [string]$Action = 'Check'
)

$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$winGetPaths = @(
    "$env:LOCALAPPDATA\Microsoft\WinGet\Packages",
    "$env:USERPROFILE\AppData\Local\Microsoft\WinGet\Packages"
) | Select-Object -Unique

if ($env:GODOT_PATH) {
    $engine = (Resolve-Path -LiteralPath $env:GODOT_PATH).ProviderPath
} else {
    $engine = $winGetPaths | ForEach-Object {
        Get-ChildItem -Path "$_\GodotEngine.GodotEngine_*\Godot_v4.8-stable_*_console.exe" -File -ErrorAction SilentlyContinue
    } | Select-Object -First 1 -ExpandProperty FullName

    if (-not $engine) {
        $engine = Get-Command -Name 'Godot_v4.8-stable_win64_console.exe', 'godot_console.exe', 'godot.exe' -CommandType Application -ErrorAction SilentlyContinue |
            Select-Object -First 1 -ExpandProperty Source
    }
}

if (-not $engine) {
    throw 'Godot 4.8 Standard not found. Set GODOT_PATH to the full path of its console executable.'
}

$version = & $engine --version
if ($LASTEXITCODE -ne 0 -or $version -notmatch '^4\.8\.stable\.(?!.*mono)') {
    throw "Expected Godot 4.8 Stable Standard. Found: $version"
}

if ($Action -eq 'Path') {
    Write-Output $engine
    return
}

Write-Host "Godot $version | $engine"
if ($Action -eq 'Editor') {
    $editor = $engine -replace '_console\.exe$', '.exe'
    if (Test-Path -LiteralPath $editor -PathType Leaf) {
        $engine = $editor
    }
    Start-Process -FilePath $engine -ArgumentList '--editor', '--path', ('"{0}"' -f $project) -WorkingDirectory $project
    return
}

function Invoke-HeadlessGodot {
    param([string]$Step, [string[]]$GodotArguments)

    $logDirectory = Join-Path $project '.godot'
    New-Item -ItemType Directory -Force -Path $logDirectory | Out-Null
    $logPath = Join-Path $logDirectory "festival-$Step.log"
    & $engine --headless --path $project --log-file $logPath @GodotArguments
    $engineExit = $LASTEXITCODE
    if ($engineExit -ne 0) {
        throw "Godot $Step failed (exit $engineExit). See $logPath"
    }
    if (-not (Test-Path -LiteralPath $logPath -PathType Leaf)) {
        throw "Godot $Step did not write a log at $logPath."
    }
    if (Select-String -LiteralPath $logPath -Pattern '^\s*(SCRIPT ERROR|ERROR):' -Quiet) {
        throw "Godot $Step reported errors. See $logPath"
    }
}

Invoke-HeadlessGodot -Step Import -GodotArguments @('--import')
if ($Action -eq 'Check') {
    Invoke-HeadlessGodot -Step Smoke -GodotArguments @('--quit-after', '120')
    Write-Host 'Import and headless smoke check passed.'
    return
}

$buildDirectory = Join-Path $project 'build/windows'
New-Item -ItemType Directory -Force -Path $buildDirectory | Out-Null
$buildPath = Join-Path $buildDirectory 'FestivalBoss.exe'
Invoke-HeadlessGodot -Step Export -GodotArguments @('--export-release', 'Windows Desktop', $buildPath)
Write-Host "Windows build: $buildPath"
