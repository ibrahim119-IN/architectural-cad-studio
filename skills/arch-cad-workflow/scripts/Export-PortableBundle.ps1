# ==============================================================================
# Export-PortableBundle.ps1 — Cross-AI Portable Exporter for arch-cad-studio
# Packages a clean, self-contained copy ready for Antigravity, Claude Code,
# Gemini CLI, Cursor, OpenAI Codex, or Git repository sharing.
# Pure Windows PowerShell 5.1
# ==============================================================================
param(
    [Parameter(Mandatory = $true)]
    [string]$TargetDir,
    [switch]$Zip
)

$ErrorActionPreference = "Stop"

$pluginRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..")).Path
if (-not (Test-Path (Join-Path $pluginRoot "plugin.json"))) {
    throw "Could not locate plugin.json at resolved plugin root: $pluginRoot"
}

if (Test-Path $TargetDir) {
    Remove-Item -Path $TargetDir -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $TargetDir | Out-Null

# Copy full plugin directory cleanly (including dotfiles like .gitignore)
Get-ChildItem -Path $pluginRoot -Force | Where-Object { $_.Name -ne ".git" } | ForEach-Object {
    Copy-Item -Path $_.FullName -Destination $TargetDir -Recurse -Force
}

# Wire cross-AI root adapters into the exported bundle (without polluting native Antigravity install)
$claudeDir = Join-Path $TargetDir ".claude-plugin"
New-Item -ItemType Directory -Force -Path $claudeDir | Out-Null
Copy-Item -Path (Join-Path $TargetDir "adapters\claude-code\plugin.json") -Destination (Join-Path $claudeDir "plugin.json") -Force

Copy-Item -Path (Join-Path $TargetDir "adapters\gemini-cli\gemini-extension.json") -Destination (Join-Path $TargetDir "gemini-extension.json") -Force

$cursorRulesDir = Join-Path $TargetDir ".cursor\rules"
New-Item -ItemType Directory -Force -Path $cursorRulesDir | Out-Null
Copy-Item -Path (Join-Path $TargetDir "adapters\cursor\arch-cad-studio.mdc") -Destination (Join-Path $cursorRulesDir "arch-cad-studio.mdc") -Force

# Provide root AGENTS.md mirror for Codex / generic repo-based agents
Copy-Item -Path (Join-Path $TargetDir "rules\AGENTS.md") -Destination (Join-Path $TargetDir "AGENTS.md") -Force

Write-Output "PORTABLE_EXPORT_READY: $TargetDir"

if ($Zip) {
    $zipPath = "$TargetDir.zip"
    if (Test-Path $zipPath) { Remove-Item -Path $zipPath -Force }
    Compress-Archive -Path (Join-Path $TargetDir "*") -DestinationPath $zipPath -Force
    Write-Output "PORTABLE_ZIP_READY: $zipPath"
}
