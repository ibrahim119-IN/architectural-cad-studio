# ==============================================================================
# Export-PortableBundle.ps1 — Portable Exporter for arch-cad-studio
# Packages a clean, self-contained copy of the plugin for any AI model or agent
# platform, or for sharing as a ZIP.
# Runs on Windows PowerShell 5.1 and PowerShell 7+ (Windows / macOS / Linux).
#
# Usage:
#   ./Export-PortableBundle.ps1 -TargetDir <new or empty folder> [-Target universal|antigravity] [-Zip]
#   Re-export into a folder made by an earlier export: add -Force.
#
# Safety: the target must be a new or empty folder outside the plugin. -Force only
# replaces a folder that an earlier export created (it carries a marker file);
# it never deletes any other folder.
# ==============================================================================
param(
    [Parameter(Mandatory = $true)]
    [string]$TargetDir,
    [ValidateSet("universal", "antigravity")]
    [string]$Target = "universal",
    [switch]$Zip,
    [switch]$Force
)

$ErrorActionPreference = "Stop"
$markerName = ".arch-cad-studio-bundle"

$pluginRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..")).Path
if (-not (Test-Path (Join-Path $pluginRoot "plugin.json"))) {
    throw "Could not locate plugin.json at resolved plugin root: $pluginRoot"
}

function Get-NormalizedPath([string]$p) {
    return [IO.Path]::GetFullPath($p).TrimEnd([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)
}
function Test-IsSameOrInside([string]$child, [string]$parent) {
    $sep = [IO.Path]::DirectorySeparatorChar
    return ($child -ieq $parent) -or $child.StartsWith($parent + $sep, [StringComparison]::OrdinalIgnoreCase)
}

$targetFull = Get-NormalizedPath $TargetDir
$rootFull   = Get-NormalizedPath $pluginRoot
$homeFull   = Get-NormalizedPath ([Environment]::GetFolderPath("UserProfile"))

if ([string]::IsNullOrWhiteSpace($targetFull) -or $targetFull -eq [IO.Path]::GetPathRoot($targetFull).TrimEnd('\', '/') -or $targetFull -ieq $homeFull) {
    throw "Refusing to export into '$TargetDir': choose a dedicated new folder (not a drive root or your home folder)."
}
if ((Test-IsSameOrInside $targetFull $rootFull) -or (Test-IsSameOrInside $rootFull $targetFull)) {
    throw "Refusing to export into '$TargetDir': the target must be outside the plugin folder ($rootFull) and must not contain it."
}

if (Test-Path $targetFull) {
    $existing = @(Get-ChildItem -Path $targetFull -Force)
    if ($existing.Count -gt 0) {
        if (-not $Force) {
            throw "Target folder '$targetFull' is not empty. Use a new folder, or add -Force to replace a folder created by an earlier export."
        }
        if (-not (Test-Path (Join-Path $targetFull $markerName))) {
            throw "Target folder '$targetFull' was not created by Export-PortableBundle (no $markerName marker). Refusing to delete it, even with -Force."
        }
        Remove-Item -Path $targetFull -Recurse -Force
    }
}
New-Item -ItemType Directory -Force -Path $targetFull | Out-Null

# Copy the plugin (including dotfiles like .gitignore), excluding git metadata
Get-ChildItem -Path $pluginRoot -Force | Where-Object { $_.Name -ne ".git" } | ForEach-Object {
    Copy-Item -Path $_.FullName -Destination $targetFull -Recurse -Force
}

# Wire platform adapters into the bundle root
$claudeDir = Join-Path $targetFull ".claude-plugin"
New-Item -ItemType Directory -Force -Path $claudeDir | Out-Null
Copy-Item -Path (Join-Path $targetFull "adapters\claude-code\plugin.json") -Destination (Join-Path $claudeDir "plugin.json") -Force
Copy-Item -Path (Join-Path $targetFull "adapters\gemini-cli\gemini-extension.json") -Destination (Join-Path $targetFull "gemini-extension.json") -Force
$cursorRulesDir = Join-Path $targetFull ".cursor\rules"
New-Item -ItemType Directory -Force -Path $cursorRulesDir | Out-Null
Copy-Item -Path (Join-Path $targetFull "adapters\cursor\arch-cad-studio.mdc") -Destination (Join-Path $cursorRulesDir "arch-cad-studio.mdc") -Force
# Root AGENTS.md mirror for repository-reading agents
Copy-Item -Path (Join-Path $targetFull "rules\AGENTS.md") -Destination (Join-Path $targetFull "AGENTS.md") -Force

if ($Target -eq "antigravity") {
    # Antigravity agent files carry platform-specific tool lists in their frontmatter
    Copy-Item -Path (Join-Path $targetFull "adapters\antigravity\agents\*.md") -Destination (Join-Path $targetFull "agents") -Force
}

Set-Content -Path (Join-Path $targetFull $markerName) -Value ("arch-cad-studio portable bundle | target={0}" -f $Target) -Encoding UTF8
Write-Output "PORTABLE_EXPORT_READY: $targetFull (target=$Target)"

if ($Zip) {
    $zipPath = "$targetFull.zip"
    if (Test-Path $zipPath) {
        if (-not $Force) { throw "ZIP '$zipPath' already exists. Add -Force to overwrite it." }
        Remove-Item -Path $zipPath -Force
    }
    Compress-Archive -Path (Join-Path $targetFull "*") -DestinationPath $zipPath -Force
    Write-Output "PORTABLE_ZIP_READY: $zipPath"
}
