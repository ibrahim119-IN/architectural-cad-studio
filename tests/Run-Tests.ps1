# ==============================================================================
# Run-Tests.ps1 — Regression suite for arch-cad-studio
# Runs on Windows PowerShell 5.1 and PowerShell 7+ (Windows / macOS / Linux).
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File tests/Run-Tests.ps1
#   pwsh -NoProfile -File tests/Run-Tests.ps1
# Exit code 0 = all tests passed, 1 = at least one failure.
# ==============================================================================
$ErrorActionPreference = "Stop"
$root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$failures = New-Object System.Collections.ArrayList
$passCount = 0

function Pass([string]$msg) { $script:passCount++; Write-Output "  [PASS] $msg" }
function Fail([string]$msg) { $null = $script:failures.Add($msg); Write-Output "  [FAIL] $msg" }
function Read-Text([string]$rel) { return [IO.File]::ReadAllText((Join-Path $root $rel)) }

# The same PowerShell that runs this suite runs the child validator processes
$psExe = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
$validator = Join-Path $root "skills/arch-cad-workflow/scripts/Validate-ArchPlan.ps1"
$exporter  = Join-Path $root "skills/arch-cad-workflow/scripts/Export-PortableBundle.ps1"

# Run a script in a child PowerShell and capture its output + exit code.
# ErrorActionPreference is relaxed here because Windows PowerShell 5.1 turns a child's
# stderr into a terminating error under "Stop" (an expected refusal is not a test crash).
function Invoke-Child([string]$Script, [string[]]$ArgList) {
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $out = & $psExe -NoProfile -ExecutionPolicy Bypass -File $Script @ArgList 2>&1 | ForEach-Object { "$_" }
        return [PSCustomObject]@{ Code = $LASTEXITCODE; Output = @($out) }
    } finally { $ErrorActionPreference = $prev }
}

Write-Output "arch-cad-studio regression suite | PowerShell $($PSVersionTable.PSVersion) | $root"

# ------------------------------------------------------------------------------
Write-Output "1) Manifests parse and share one version"
$manifests = @("plugin.json", ".claude-plugin/plugin.json", "gemini-extension.json",
               "adapters/claude-code/plugin.json", "adapters/gemini-cli/gemini-extension.json")
$versions = @{}
foreach ($m in $manifests) {
    try {
        $j = Read-Text $m | ConvertFrom-Json
        $versions[$m] = [string]$j.version
        Pass "$m parses (version $($j.version))"
    } catch { Fail "$m does not parse: $($_.Exception.Message)" }
}
$distinct = @($versions.Values | Select-Object -Unique)
if ($distinct.Count -eq 1) { Pass "all manifests carry version $($distinct[0])" } else { Fail ("manifest versions differ: " + (($versions.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ", ")) }

# ------------------------------------------------------------------------------
Write-Output "2) Every .ps1 parses"
Get-ChildItem -Path $root -Recurse -Filter "*.ps1" -File | Where-Object { $_.FullName -notmatch '[\\/]\.git[\\/]' } | ForEach-Object {
    $errs = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$null, [ref]$errs)
    if ($errs.Count -gt 0) { Fail "$($_.Name): $($errs[0].Message)" } else { Pass "$($_.Name) parses" }
}

# ------------------------------------------------------------------------------
Write-Output "3) Mirrored files stay identical"
$mirrors = @(
    @("AGENTS.md", "rules/AGENTS.md"),
    @(".cursor/rules/arch-cad-studio.mdc", "adapters/cursor/arch-cad-studio.mdc"),
    @(".claude-plugin/plugin.json", "adapters/claude-code/plugin.json"),
    @("gemini-extension.json", "adapters/gemini-cli/gemini-extension.json")
)
foreach ($pair in $mirrors) {
    if ((Read-Text $pair[0]) -ceq (Read-Text $pair[1])) { Pass "$($pair[0]) == $($pair[1])" } else { Fail "$($pair[0]) differs from $($pair[1])" }
}
if ((Read-Text "rules/AGENTS.md").Length -lt 3072) { Pass "rules/AGENTS.md is under 3 KB" } else { Fail "rules/AGENTS.md exceeds the 3 KB budget" }

# ------------------------------------------------------------------------------
Write-Output "4) Skills and agents are platform-neutral"
function Get-Frontmatter([string]$text) {
    if ($text.Length -gt 0 -and [int]$text[0] -eq 0xFEFF) { return $null }   # a BOM breaks many frontmatter parsers
    $m = [regex]::Match($text, '^---\r?\n(.*?)\r?\n---', [Text.RegularExpressions.RegexOptions]::Singleline)
    if (-not $m.Success) { return $null }
    return $m.Groups[1].Value
}
Get-ChildItem -Path (Join-Path $root "skills") -Recurse -Filter "SKILL.md" | ForEach-Object {
    $fm = Get-Frontmatter ([IO.File]::ReadAllText($_.FullName))
    $rel = $_.FullName.Substring($root.Length + 1)
    if ($null -eq $fm) { Fail "$rel has no valid frontmatter at the very start (or starts with a BOM)"; return }
    if ($fm -match '(?m)^name:\s*\S' -and $fm -match '(?m)^description:\s*\S') { Pass "$rel has name + description" } else { Fail "$rel frontmatter lacks name or description" }
}
$platformToolNames = 'view_file|write_to_file|replace_file_content|grep_search|find_by_name|list_dir|run_command|search_web|invoke_subagent|read_file'
Get-ChildItem -Path (Join-Path $root "agents") -Filter "*.md" | ForEach-Object {
    $text = [IO.File]::ReadAllText($_.FullName)
    $fm = Get-Frontmatter $text
    if ($null -eq $fm) { Fail "agents/$($_.Name) has no valid frontmatter"; return }
    $keys = @([regex]::Matches($fm, '(?m)^([A-Za-z_]+):') | ForEach-Object { $_.Groups[1].Value })
    $extra = @($keys | Where-Object { $_ -ne "name" -and $_ -ne "description" })
    if ($extra.Count -eq 0 -and $keys -contains "name" -and $keys -contains "description") { Pass "agents/$($_.Name) frontmatter is portable" } else { Fail "agents/$($_.Name) frontmatter must be name + description only (found: $($keys -join ', '))" }
}
$neutralFiles = @(Get-ChildItem -Path (Join-Path $root "skills"), (Join-Path $root "agents") -Recurse -Filter "*.md") +
                @(Get-Item (Join-Path $root "rules/AGENTS.md"), (Join-Path $root "adapters/universal/PORTABLE_BOOTSTRAP.md"))
foreach ($f in $neutralFiles) {
    $hits = [regex]::Matches([IO.File]::ReadAllText($f.FullName), "``($platformToolNames)``")
    if ($hits.Count -gt 0) { Fail "$($f.Name) names platform-specific tools: $(@($hits | ForEach-Object { $_.Value } | Select-Object -Unique) -join ', ')" }
}
Pass "no platform-specific tool names in portable docs (checked $($neutralFiles.Count) files)"

# ------------------------------------------------------------------------------
Write-Output "5) Gate 0 behaves as each example expects"
$tmp = Join-Path ([IO.Path]::GetTempPath()) ("acs-tests-" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
    $examples = @(Get-ChildItem -Path (Join-Path $root "examples") -Filter "*.json" | Where-Object { $_.Name -match '\.(pass|fail)\.json$' })
    if ($examples.Count -eq 0) { Fail "no examples/*.pass.json or *.fail.json found" }
    foreach ($ex in $examples) {
        $spec = [IO.File]::ReadAllText($ex.FullName) | ConvertFrom-Json
        $expect = [string]$spec._test.expect
        $report = Join-Path $tmp ($ex.BaseName + ".report.json")
        $r = Invoke-Child $validator @("-SpecPath", $ex.FullName, "-ReportPath", $report)
        $out = $r.Output; $code = $r.Code
        $rep = $null
        if (Test-Path $report) { $rep = [IO.File]::ReadAllText($report) | ConvertFrom-Json }
        if ($expect -eq "PASS") {
            if ($code -eq 0 -and $null -ne $rep -and $rep.status -eq "PASS") { Pass "$($ex.Name) -> PASS" } else { Fail "$($ex.Name) expected PASS, got exit $code`n$($out -join "`n")" }
        } else {
            $ids = @()
            if ($null -ne $rep) { $ids = @($rep.errors | ForEach-Object { $_.check_id }) }
            if ($code -eq 1 -and $ids -contains $expect) { Pass "$($ex.Name) -> FAIL with $expect" } else { Fail "$($ex.Name) expected FAIL with $expect, got exit $code and [$($ids -join ', ')]" }
        }
    }

    # --------------------------------------------------------------------------
    Write-Output "6) Export-PortableBundle refuses unsafe targets"
    $r = Invoke-Child $exporter @("-TargetDir", (Join-Path $root "skills"))
    if ($r.Code -ne 0) { Pass "refuses a target inside the plugin" } else { Fail "exported into the plugin folder" }

    $foreign = Join-Path $tmp "user-folder"
    New-Item -ItemType Directory -Path $foreign | Out-Null
    Set-Content -Path (Join-Path $foreign "keep.txt") -Value "user data"
    $r = Invoke-Child $exporter @("-TargetDir", $foreign, "-Force")
    if ($r.Code -ne 0 -and (Test-Path (Join-Path $foreign "keep.txt"))) { Pass "refuses to delete a non-empty folder it did not create, even with -Force" } else { Fail "deleted or overwrote a foreign folder" }

    $bundle = Join-Path $tmp "bundle"
    $r = Invoke-Child $exporter @("-TargetDir", $bundle, "-Target", "antigravity")
    if ($r.Code -eq 0 -and (Test-Path (Join-Path $bundle "plugin.json")) -and ([IO.File]::ReadAllText((Join-Path $bundle "agents/arch-planner.md")) -match 'tools:')) { Pass "exports an Antigravity bundle with its agent tool lists" } else { Fail "Antigravity export failed" }
    $r = Invoke-Child $exporter @("-TargetDir", $bundle)
    if ($r.Code -ne 0) { Pass "refuses to overwrite an earlier export without -Force" } else { Fail "overwrote an earlier export without -Force" }
    $r = Invoke-Child $exporter @("-TargetDir", $bundle, "-Force")
    if ($r.Code -eq 0 -and -not ([IO.File]::ReadAllText((Join-Path $bundle "agents/arch-planner.md")) -match 'tools:')) { Pass "re-exports a universal bundle over its own earlier export with -Force" } else { Fail "universal re-export with -Force failed" }
} finally {
    Remove-Item -Path $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

# ------------------------------------------------------------------------------
Write-Output ""
if ($failures.Count -eq 0) {
    Write-Output "ALL TESTS PASSED ($passCount checks)"
    exit 0
}
Write-Output ("{0} TEST(S) FAILED, {1} passed" -f $failures.Count, $passCount)
exit 1
