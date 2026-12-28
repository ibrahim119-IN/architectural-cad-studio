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

    # --------------------------------------------------------------------------
    Write-Output "7) Universal rendering helpers, docs links & Client-Clean contracts"
    $exStarter = Join-Path $root "examples/plan_spec.example.json"
    if (Test-Path $exStarter) {
        $rEx = Invoke-Child $validator @("-SpecPath", $exStarter, "-ReportPath", (Join-Path $tmp "starter.report.json"))
        if ($rEx.Code -eq 0) { Pass "examples/plan_spec.example.json exists and passes Gate 0" } else { Fail "examples/plan_spec.example.json failed Gate 0" }
    } else {
        Fail "examples/plan_spec.example.json is missing (referenced by docs)"
    }

    . (Join-Path $root "skills/arch-cad-workflow/scripts/cad_helpers.ps1")

    # Test built-area union never double-counts overlapping envelopes & section spans skip open yards
    $madinahSpec = [IO.File]::ReadAllText((Join-Path $root "examples/ada_grab_bar_short.fail.json")) | ConvertFrom-Json
    $bm = Get-SpecBuiltAreaMetrics -Spec $madinahSpec
    if ($bm.GfCoveragePct -gt 20.0 -and $bm.GfCoveragePct -le 65.0 -and $bm.OpenSiteArea -gt 200.0) {
        Pass ("Get-SpecBuiltAreaMetrics avoids envelope double-count (GF={0}%, Open={1} m2)" -f $bm.GfCoveragePct, $bm.OpenSiteArea)
    } else {
        Fail ("Get-SpecBuiltAreaMetrics returned invalid coverage (GF={0}%, Open={1} m2)" -f $bm.GfCoveragePct, $bm.OpenSiteArea)
    }
    $donutSum = [Math]::Round($bm.WarehouseArea + $bm.UpperTotalArea + $bm.GfRetailArea + $bm.GfCoreArea, 1)
    if ([Math]::Abs($donutSum - [Math]::Round($bm.TotalBua, 1)) -le 0.2 -and $bm.GfRetailArea -gt 0.0) {
        Pass ("Get-SpecBuiltAreaMetrics 4-slice BUA program reconciles to TotalBua ({0} m2)" -f $donutSum)
    } else {
        Fail ("Get-SpecBuiltAreaMetrics 4-slice BUA mismatch (sum=$donutSum vs total=$($bm.TotalBua))")
    }
    $secSpans = @(Get-SpecSectionSpans -Floor $madinahSpec.floors[0] -CutCoord 13.375 -CutAxis "X")
    if ($secSpans.Count -eq 2) {
        Pass "Get-SpecSectionSpans splits front block and rear warehouse across open courtyard (2 spans)"
    } else {
        Fail "Get-SpecSectionSpans expected 2 spans across courtyard, got $($secSpans.Count)"
    }
    $schedTest = Get-SpecOpeningSchedule -Spec $madinahSpec
    $rsRow = @($schedTest.Windows | Where-Object { $_.Tag -eq "RS1" } | Select-Object -First 1)
    if ($rsRow.Count -eq 1 -and [double]$rsRow[0].Sill -eq 0.0 -and $rsRow[0].Desc -match "shutter") {
        Pass "Get-SpecOpeningSchedule classifies RS1 rolling shutter with Sill=0.00m"
    } else {
        Fail "Get-SpecOpeningSchedule misclassified RS1 rolling shutter"
    }
    $tRect = Get-TankRect -Tank $madinahSpec._site.tanks[0]
    if ($null -ne $tRect -and ($tRect.x2 - $tRect.x1) -gt 1.0) {
        Pass "Get-TankRect parses nested rect.{x1,y1,x2,y2} tanks cleanly"
    } else {
        Fail "Get-TankRect failed on nested tank.rect"
    }
    # Test PS 5.1 List[object] -> .ToArray() manifest serialization
    $testList = New-Object System.Collections.Generic.List[object]
    $testList.Add([PSCustomObject]@{ SheetNo = "A-101"; LL = @(0.0, 0.0); UR = @(10.0, 10.0) })
    try {
        $testMan = [PSCustomObject]@{ project_name = "Clean Test"; sheets = $testList.ToArray() } | ConvertTo-Json -Depth 4
        if ($testMan -match "A-101") { Pass "Manifest List[object].ToArray() serializes cleanly" } else { Fail "Manifest serialization missing sheet" }
    } catch {
        Fail ("Manifest serialization threw: " + $_.Exception.Message)
    }
    # Test v1.5.0 pure-architectural universal helpers (polygon area, typology profile, basement+typical_count, spec_desc, label collision)
    $polyArea = Get-PolygonArea -Points @(@(0,0), @(20,0), @(20,10), @(5,10), @(0,5))
    if ([Math]::Abs($polyArea - 187.5) -lt 0.1) {
        Pass ("Get-PolygonArea computes exact chamfered polygon area ({0} m2)" -f $polyArea)
    } else {
        Fail ("Get-PolygonArea expected 187.5, got $polyArea")
    }

    $synthVilla = [PSCustomObject]@{
        project = [PSCustomObject]@{
            name = "Test Villa"
            typology = "villa"
            plot_bounds = [PSCustomObject]@{ x1 = 0; y1 = 0; x2 = 20; y2 = 15 }
            plot_polygon = @(@(0,15), @(20,15), @(20,0), @(5,0), @(0,5))
            setbacks = [PSCustomObject]@{ N = 1.5; S = 4.0; E = 2.0; W = 2.0 }
            code_profile = [PSCustomObject]@{ name = "SBC 1101 Test"; max_gf_coverage_pct = 60.0 }
        }
        site = [PSCustomObject]@{
            streets = @(
                [PSCustomObject]@{ side = "S"; width_m = 15; name = "SOUTH ST" },
                [PSCustomObject]@{ side = "W"; width_m = 15; name = "WEST ST" }
            )
        }
        floors = @(
            [PSCustomObject]@{
                id = "B1"; ffl_m = -3.2; floor_to_floor_h_m = 3.2; is_basement = $true
                walls = @(); doors = @(); windows = @(); rolling_shutters = @()
                rooms = @([PSCustomObject]@{ id = "B1_PARK"; name = "BASEMENT PARKING"; rects = @([PSCustomObject]@{ x1 = 2; y1 = 4; x2 = 12; y2 = 12 }) })
            },
            [PSCustomObject]@{
                id = "GF"; ffl_m = 0.45; floor_to_floor_h_m = 4.0
                walls = @()
                doors = @([PSCustomObject]@{ id = "D_MAIN"; tag = "D1"; orientation = "H"; type = "double"; swing = "UP"; x1 = 5.0; y1 = 4.0; x2 = 6.6; y2 = 4.2; height_m = 2.4; spec_desc = "Solid oak carved main villa door" })
                windows = @(); rolling_shutters = @()
                egress_paths = @([PSCustomObject]@{ id = "E1"; points = @(@(6.0, 8.0), @(10.0, 8.0)) })
                rooms = @(
                    [PSCustomObject]@{ id = "R_LIV"; name = "LIVING HALL"; rects = @([PSCustomObject]@{ x1 = 2; y1 = 4; x2 = 12; y2 = 12 }) },
                    [PSCustomObject]@{ id = "R_OUT"; name = "OPEN TERRACE"; is_outdoor = $true; rects = @([PSCustomObject]@{ x1 = 12; y1 = 4; x2 = 18; y2 = 12 }) }
                )
            },
            [PSCustomObject]@{
                id = "TYP"; ffl_m = 4.45; floor_to_floor_h_m = 3.7; typical_count = 3
                walls = @()
                doors = @([PSCustomObject]@{ id = "D_BED"; tag = "D2"; orientation = "H"; type = "single"; swing = "UP"; x1 = 5.0; y1 = 4.0; x2 = 5.9; y2 = 4.2; height_m = 2.2; spec_desc = "Acoustic walnut bedroom door" })
                windows = @(); rolling_shutters = @()
                rooms = @([PSCustomObject]@{ id = "R_BED"; name = "MASTER BEDROOM"; rects = @([PSCustomObject]@{ x1 = 2; y1 = 4; x2 = 12; y2 = 12 }) })
            }
        )
    }
    $vp = Get-SpecProfile -Spec $synthVilla
    if ($vp.Typology -eq "villa" -and $vp.IsCornerPlot -and $vp.HasBasement -and $vp.HasPolygon -and $vp.CodeName -eq "SBC 1101 Test") {
        Pass "Get-SpecProfile resolves villa typology, corner streets, basement, polygon & code_profile"
    } else {
        Fail "Get-SpecProfile failed to resolve villa metadata"
    }
    $vbm = Get-SpecBuiltAreaMetrics -Spec $synthVilla
    # Plot polygon area = 300 - 12.5 = 287.5; B1=80, GF=80 (R_OUT skipped!), TYP=80*3=240 -> TotalBua = 400.0
    if ([Math]::Abs($vbm.PlotArea - 287.5) -lt 0.2 -and [Math]::Abs($vbm.BasementArea - 80.0) -lt 0.2 -and [Math]::Abs($vbm.GfBuiltArea - 80.0) -lt 0.2 -and [Math]::Abs($vbm.UpperTotalArea - 240.0) -lt 0.2 -and [Math]::Abs($vbm.TotalBua - 400.0) -lt 0.2) {
        Pass ("Get-SpecBuiltAreaMetrics handles plot_polygon, basement, typical_count=3 & is_outdoor skip (BUA={0} m2)" -f $vbm.TotalBua)
    } else {
        Fail ("Get-SpecBuiltAreaMetrics mismatch on villa+B1+TYP*3 (Plot=$($vbm.PlotArea), B1=$($vbm.BasementArea), GF=$($vbm.GfBuiltArea), Up=$($vbm.UpperTotalArea), Tot=$($vbm.TotalBua))")
    }
    $vSch = Get-SpecOpeningSchedule -Spec $synthVilla
    $d2Row = @($vSch.Doors | Where-Object { $_.Tag -eq "D2" } | Select-Object -First 1)
    if ($d2Row.Count -eq 1 -and $d2Row[0].Qty -eq 3 -and $d2Row[0].Desc -eq "Acoustic walnut bedroom door") {
        Pass "Get-SpecOpeningSchedule multiplies typical_count quantities and preserves custom spec_desc"
    } else {
        Fail "Get-SpecOpeningSchedule failed typical_count or spec_desc"
    }
    $placedLabels = New-Object System.Collections.ArrayList
    $lpos = Find-ClearRoomLabelPos -rx1 2.0 -ry1 4.0 -rx2 12.0 -ry2 12.0 -ox 0.0 -oy 0.0 -Floor $synthVilla.floors[1] -PlacedBadges @() -PlacedLabels $placedLabels
    # Center (7,8) sits right on egress path y=8 -> solver must move label off y=8!
    if ([Math]::Abs($lpos.y - 8.0) -gt 0.55 -and $placedLabels.Count -eq 1) {
        Pass ("Find-ClearRoomLabelPos shifts room label clear of egress polyline (y={0:N2})" -f $lpos.y)
    } else {
        Fail ("Find-ClearRoomLabelPos failed to move off egress path y=8 (got y=$($lpos.y))")
    }

    # Test v2.0.0 3D elevation depth-plane extraction (coplanar merging + Guard House detection)
    . (Join-Path $root "skills/arch-cad-workflow/scripts/cad_elev_sect.ps1")
    $elevFloor = [PSCustomObject]@{
        walls = @()
        rooms = @(
            [PSCustomObject]@{ id = "GF_LIVING"; name = "LIVING HALL"; rects = @([PSCustomObject]@{ x1 = 5.0; y1 = 4.6; x2 = 15.0; y2 = 14.0 }) },
            [PSCustomObject]@{ id = "GF_GUARD";  name = "GUARD ROOM";  rects = @([PSCustomObject]@{ x1 = 12.0; y1 = 0.2; x2 = 15.0; y2 = 2.4 }) }
        )
    }
    $ePlanes = @(Get-FloorElevationPlanes -Floor $elevFloor -UseYFront $false -DepthOrigin 0.0)
    $detGuard = @($ePlanes | Where-Object { $_.isDetached })
    if ($ePlanes.Count -eq 2 -and $detGuard.Count -eq 1 -and [Math]::Abs($detGuard[0].d1 - 0.2) -lt 0.1) {
        Pass "Get-FloorElevationPlanes separates foreground Guard House from recessed main villa mass (2 planes)"
    } else {
        Fail ("Get-FloorElevationPlanes expected 2 planes with 1 detached Guard House, got count=$($ePlanes.Count), det=$($detGuard.Count)")
    }

    # Test Export-SheetPackage Client-Clean Gate rejects dirty output filename before touching AutoCAD
    $dummyMan = Join-Path $tmp "clean_test_manifest.json"
    [PSCustomObject]@{ project_name = "Clean"; option_code = "A"; sheets = @() } | ConvertTo-Json | Set-Content -Path $dummyMan -Encoding UTF8
    $rClean = Invoke-Child (Join-Path $root "skills/arch-cad-workflow/scripts/Export-SheetPackage.ps1") @("-ManifestPath", $dummyMan, "-OutPdfPath", (Join-Path $tmp "Project_V6_ZERO-CLASH.pdf"))
    if ($rClean.Code -ne 0 -and (($rClean.Output -join " ") -match "CLIENT-CLEAN GATE FAILED")) {
        Pass "Export-SheetPackage rejects dirty client filenames (V6 / ZERO-CLASH)"
    } else {
        Fail "Export-SheetPackage did not reject dirty filename"
    }

    # Test v2.1.0 Live Event Log emission (Validate-ArchPlan.ps1 -EventLogPath -> valid build-events/1 JSONL)
    $evOut = Join-Path $tmp "gate0_test.events.jsonl"
    $exPass = Join-Path $root "examples/plan_spec.example.json"
    $rEv = Invoke-Child $validator @("-SpecPath", $exPass, "-EventLogPath", $evOut, "-ProposalId", "A", "-RunName", "RegressionTest")
    if ($rEv.Code -eq 0 -and (Test-Path $evOut)) {
        $evRows = @(Get-Content -Path $evOut -Encoding UTF8 | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | ForEach-Object { $_ | ConvertFrom-Json })
        $hasStart = (@($evRows | Where-Object { $_.action -eq "run_start" -and $_.schema -eq "build-events/1" }).Count -ge 1)
        $hasChecks = (@($evRows | Where-Object { $_.action -eq "check_pass" }).Count -ge 14)
        $hasEnd = (@($evRows | Where-Object { $_.action -eq "phase_end" -and $_.status -eq "PASS" }).Count -ge 1)
        if ($hasStart -and $hasChecks -and $hasEnd) {
            Pass ("Validate-ArchPlan -EventLogPath emits valid build-events/1 JSONL ({0} events)" -f $evRows.Count)
        } else {
            Fail ("Event log missing expected records (start=$hasStart, checks=$hasChecks, end=$hasEnd)")
        }
    } else {
        Fail ("Validate-ArchPlan -EventLogPath failed (exit $($rEv.Code))")
    }

    # --------------------------------------------------------------------------
    Write-Output "8) v2.2.0 Arabic i18n, design-rules.md file loading & DXF schematic intake"
    $arSpec = [IO.File]::ReadAllText((Join-Path $root "examples/arabic_bilingual_villa.pass.json"), [Text.Encoding]::UTF8) | ConvertFrom-Json
    $langBi = Initialize-ArchI18n -Spec $arSpec -LanguageOverride "bilingual"
    $dispMajlis = Format-ArchRoomDisplayName -Room $arSpec.floors[0].rooms[0]
    $dispShop01 = Format-ArchRoomDisplayName -Room ([PSCustomObject]@{ name = "SHOP 01" })
    $areaBi     = Format-ArchAreaLine -Area 42.56 -Ffl 0.30
    $uiScale    = Get-ArchText -Key "scale" -Fallback "SCALE"
    if ($langBi -eq "bilingual" -and $dispMajlis -match 'MEN MAJLIS' -and $dispMajlis -match '[\u0600-\u06FF]' -and $dispShop01 -match '01' -and $dispShop01 -match '[\u0600-\u06FF]' -and $areaBi -match '42\.6' -and $uiScale -match '[\u0600-\u06FF]') {
        Pass "Arabic & bilingual i18n helpers resolve room names, numbered rooms, area lines, and UI keys"
    } else {
        Fail ("Arabic i18n helpers returned unexpected output (lang=$langBi, majlis=$dispMajlis, shop=$dispShop01, ui=$uiScale)")
    }
    $langAr = Initialize-ArchI18n -Spec $arSpec -LanguageOverride "ar"
    $dispArOnly = Format-ArchRoomDisplayName -Room $arSpec.floors[0].rooms[0]
    if ($langAr -eq "ar" -and $dispArOnly -match '[\u0600-\u06FF]' -and $dispArOnly -notmatch 'MEN MAJLIS') {
        Pass "Arabic-only mode ('ar') renders pure Arabic room display names"
    } else {
        Fail ("Arabic-only mode failed (got '$dispArOnly')")
    }
    $null = Initialize-ArchI18n -Spec $null -LanguageOverride "en"

    # Test project-local design-rules.md markdown extraction via CHK27
    $drDir = Join-Path $tmp "dr_proj"
    New-Item -ItemType Directory -Path $drDir | Out-Null
    Copy-Item -Path (Join-Path $root "examples/two_storey_clean.pass.json") -Destination (Join-Path $drDir "plan_spec.json") -Force
    $drMd = @"
# Project Custom Design Rules
``````json
{
  "enabled": true,
  "forbid_direct_door_between": [ ["SHOP", "OFFICE"] ]
}
``````
"@
    [IO.File]::WriteAllText((Join-Path $drDir "design-rules.md"), $drMd, [Text.Encoding]::UTF8)
    $drRepPath = Join-Path $tmp "dr_md.report.json"
    $rDr = Invoke-Child $validator @("-SpecPath", (Join-Path $drDir "plan_spec.json"), "-ReportPath", $drRepPath)
    $drIds = @()
    if (Test-Path $drRepPath) { $drIds = @(([IO.File]::ReadAllText($drRepPath) | ConvertFrom-Json).errors | ForEach-Object { $_.check_id }) }
    if ($rDr.Code -eq 1 -and $drIds -contains "CHK27_CUSTOM_FORBIDDEN_ADJACENCY") {
        Pass "CHK27_custom_design_rules loads project-local design-rules.md and blocks forbidden door adjacency"
    } else {
        Fail ("Project-local design-rules.md test failed (code=$($rDr.Code), ids=[$($drIds -join ', ')])")
    }

    # Test Stage 1.5 deterministic ASCII DXF schematic importer (Import-SchematicDxf.ps1)
    $dxfDir = Join-Path $tmp "dxf_intake"
    New-Item -ItemType Directory -Path $dxfDir | Out-Null
    $dxfFile = Join-Path $dxfDir "rough_villa.dxf"
    $dxfContent = @(
        "0","SECTION","2","HEADER",
        "9",'$INSUNITS',"70","4",
        "0","ENDSEC",
        "0","SECTION","2","ENTITIES",
        "0","LWPOLYLINE","8","PLOT_BNDY","70","1",
        "10","0","20","0","10","12000","20","0","10","12000","20","8000","10","0","20","8000",
        "0","LWPOLYLINE","8","ROOM_ZONES","70","1",
        "10","200","20","200","10","6000","20","200","10","6000","20","7800","10","200","20","7800",
        "0","LWPOLYLINE","8","ROOM_ZONES","70","1",
        "10","6200","20","200","10","11800","20","200","10","11800","20","7800","10","6200","20","7800",
        "0","LINE","8","A-WALL","10","6100","20","200","11","6100","21","7800",
        "0","MTEXT","8","ROOM_TEXT","10","3000","20","4000","1","مجلس الرجال",
        "0","MTEXT","8","ROOM_TEXT","10","9000","20","4000","1","FAMILY LIVING",
        "0","ENDSEC","0","EOF"
    ) -join "`r`n"
    [IO.File]::WriteAllText($dxfFile, $dxfContent, [Text.Encoding]::UTF8)
    $dxfOut = Join-Path $dxfDir "out"
    $dxfImporter = Join-Path $root "skills/arch-cad-workflow/scripts/Import-SchematicDxf.ps1"
    $rDxf = Invoke-Child $dxfImporter @("-DxfPath", $dxfFile, "-OutDir", $dxfOut, "-Language", "bilingual")
    $intentFile = Join-Path $dxfOut "schematic_intent.json"
    $draftFile  = Join-Path $dxfOut "plan_spec.draft.json"
    if ($rDxf.Code -eq 0 -and (Test-Path $intentFile) -and (Test-Path $draftFile)) {
        $intentJson = [IO.File]::ReadAllText($intentFile, [Text.Encoding]::UTF8) | ConvertFrom-Json
        $draftJson  = [IO.File]::ReadAllText($draftFile, [Text.Encoding]::UTF8) | ConvertFrom-Json
        $hasArabicRoom = (@($intentJson.locked_zones | Where-Object { $_.name -match '[\u0600-\u06FF]' }).Count -ge 1)
        if ($intentJson.detected_units -eq "mm" -and @($intentJson.locked_zones).Count -eq 2 -and $hasArabicRoom -and @($draftJson.floors[0].walls).Count -ge 1) {
            Pass "Import-SchematicDxf parses mm DXF with Arabic/English labels into schematic_intent.json + plan_spec.draft.json"
        } else {
            Fail ("Import-SchematicDxf output incomplete (units=$($intentJson.detected_units), zones=$(@($intentJson.locked_zones).Count), ar=$hasArabicRoom)")
        }
    } else {
        Fail ("Import-SchematicDxf failed (code=$($rDxf.Code)): $($rDxf.Output -join ' ')")
    }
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
