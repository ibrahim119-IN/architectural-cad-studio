# ==============================================================================
# Validate-ArchPlan.ps1 — Deterministic 14-Invariant Geometric Clash Validator
# Pure Windows PowerShell 5.1 | Zero External Dependencies | Zero-Tolerance Gate
# ==============================================================================
param(
    [Parameter(Mandatory = $true)]
    [string]$SpecPath,
    [string]$ReportPath = "",
    [string]$ExtensionsDir = "",
    [string]$EventLogPath = "",
    [string]$ProposalId = "",
    [string]$RunName = ""
)

$ErrorActionPreference = "Stop"

# Optional Live Event Log hook (extensions/replay/event_log.ps1)
$evLoggerLoaded = $false
if (-not [string]::IsNullOrWhiteSpace($EventLogPath) -and $PSScriptRoot) {
    $evScript = Join-Path $PSScriptRoot "..\..\..\extensions\replay\event_log.ps1"
    if (Test-Path $evScript) {
        . $evScript
        $rName = if (-not [string]::IsNullOrWhiteSpace($RunName)) { $RunName } else { [System.IO.Path]::GetFileNameWithoutExtension($SpecPath) }
        Start-ArchEventLog -Path $EventLogPath -Run $rName -Proposal $ProposalId -SpecPath $SpecPath -Append
        Enter-ArchPhase -Phase "Gate 0 - Mathematical Clash Validation" -Actor "CLASH-QA" -Level "ALL"
        $evLoggerLoaded = $true
    }
}

if (-not (Test-Path $SpecPath)) {
    Write-Error "Spec file not found: $SpecPath"
    exit 2
}

try {
    $spec = Get-Content -Raw -Encoding UTF8 $SpecPath | ConvertFrom-Json
} catch {
    Write-Output "======================================================================"
    Write-Output "ARCH CLASH VALIDATION RESULT: FAIL | ERRORS=1 | WARNINGS=0 | EXTENSIONS=0"
    Write-Output "======================================================================"
    Write-Output ("  [ERROR] [CHK00_SPEC_INVALID_JSON] [SPEC] {0} -> {1}" -f $SpecPath, $_.Exception.Message)
    exit 1
}
$tol  = $null
if ($null -ne $spec -and $null -ne $spec.project) { $tol = $spec.project.tolerances }
$errors   = New-Object System.Collections.ArrayList
$warnings = New-Object System.Collections.ArrayList

function Add-Err {
    param([string]$CheckId, [string]$Floor, [string]$Entities, [string]$Msg)
    $null = $errors.Add([PSCustomObject]@{
        severity = "ERROR"
        check_id = $CheckId
        floor    = $Floor
        entities = $Entities
        message  = $Msg
    })
}

function Add-Warn {
    param([string]$CheckId, [string]$Floor, [string]$Entities, [string]$Msg)
    $null = $warnings.Add([PSCustomObject]@{
        severity = "WARN"
        check_id = $CheckId
        floor    = $Floor
        entities = $Entities
        message  = $Msg
    })
}

# --- EXACT GEOMETRIC PRIMITIVES ---
function New-RectObj([double]$x1, [double]$y1, [double]$x2, [double]$y2) {
    return [PSCustomObject]@{
        x1 = [Math]::Min($x1, $x2)
        y1 = [Math]::Min($y1, $y2)
        x2 = [Math]::Max($x1, $x2)
        y2 = [Math]::Max($y1, $y2)
    }
}

function Expand-Rect($R, [double]$pad) {
    return New-RectObj ($R.x1 - $pad) ($R.y1 - $pad) ($R.x2 + $pad) ($R.y2 + $pad)
}

function Test-RectOverlap($A, $B, [double]$eps = 0.002) {
    $ox = [Math]::Min([double]$A.x2, [double]$B.x2) - [Math]::Max([double]$A.x1, [double]$B.x1)
    $oy = [Math]::Min([double]$A.y2, [double]$B.y2) - [Math]::Max([double]$A.y1, [double]$B.y1)
    return ($ox -gt $eps -and $oy -gt $eps)
}

function Get-RectOverlapArea($A, $B) {
    $ox = [Math]::Min([double]$A.x2, [double]$B.x2) - [Math]::Max([double]$A.x1, [double]$B.x1)
    $oy = [Math]::Min([double]$A.y2, [double]$B.y2) - [Math]::Max([double]$A.y1, [double]$B.y1)
    if ($ox -le 0 -or $oy -le 0) { return 0.0 }
    return $ox * $oy
}

function Get-RectOverlapDims($A, $B) {
    $ox = [Math]::Min([double]$A.x2, [double]$B.x2) - [Math]::Max([double]$A.x1, [double]$B.x1)
    $oy = [Math]::Min([double]$A.y2, [double]$B.y2) - [Math]::Max([double]$A.y1, [double]$B.y1)
    return @{ ox = $ox; oy = $oy }
}

function Test-RectInsideAny($R, $Containers, [double]$eps = 0.002) {
    # Exact grid test if R is covered by union of Containers
    $xs = New-Object System.Collections.Generic.List[double]
    $ys = New-Object System.Collections.Generic.List[double]
    $xs.Add([double]$R.x1); $xs.Add([double]$R.x2)
    $ys.Add([double]$R.y1); $ys.Add([double]$R.y2)
    foreach ($c in $Containers) {
        if ($c.x1 -gt $R.x1 -and $c.x1 -lt $R.x2) { $xs.Add([double]$c.x1) }
        if ($c.x2 -gt $R.x1 -and $c.x2 -lt $R.x2) { $xs.Add([double]$c.x2) }
        if ($c.y1 -gt $R.y1 -and $c.y1 -lt $R.y2) { $ys.Add([double]$c.y1) }
        if ($c.y2 -gt $R.y1 -and $c.y2 -lt $R.y2) { $ys.Add([double]$c.y2) }
    }
    $xs.Sort(); $ys.Sort()
    for ($i = 0; $i -lt $xs.Count - 1; $i++) {
        if ($xs[$i+1] - $xs[$i] -lt 0.001) { continue }
        $mx = ($xs[$i] + $xs[$i+1]) * 0.5
        for ($j = 0; $j -lt $ys.Count - 1; $j++) {
            if ($ys[$j+1] - $ys[$j] -lt 0.001) { continue }
            $my = ($ys[$j] + $ys[$j+1]) * 0.5
            $covered = $false
            foreach ($c in $Containers) {
                if ($mx -ge ($c.x1 - $eps) -and $mx -le ($c.x2 + $eps) -and $my -ge ($c.y1 - $eps) -and $my -le ($c.y2 + $eps)) {
                    $covered = $true; break
                }
            }
            if (-not $covered) { return $false }
        }
    }
    return $true
}

function Test-PointInRects([double]$px, [double]$py, $Rects, [double]$eps = 0.002) {
    foreach ($r in $Rects) {
        if ($px -ge ($r.x1 - $eps) -and $px -le ($r.x2 + $eps) -and $py -ge ($r.y1 - $eps) -and $py -le ($r.y2 + $eps)) {
            return $true
        }
    }
    return $false
}

function Clamp-Val([double]$v, [double]$lo, [double]$hi) {
    if ($v -lt $lo) { return $lo }
    if ($v -gt $hi) { return $hi }
    return $v
}

function Test-CircleIntersectsRect([double]$cx, [double]$cy, [double]$rad, $Rect, [double]$eps = 0.002) {
    $px = Clamp-Val $cx $Rect.x1 $Rect.x2
    $py = Clamp-Val $cy $Rect.y1 $Rect.y2
    $d  = [Math]::Sqrt(($px - $cx) * ($px - $cx) + ($py - $cy) * ($py - $cy))
    return ($d -lt ($rad - $eps))
}

function Test-RectIntersectsQuarterDisk($R, $qd, [double]$eps = 0.002) {
    $cx1 = if ($qd.qx -gt 0) { [Math]::Max([double]$R.x1, $qd.hx) } else { [Math]::Max([double]$R.x1, $qd.hx - $qd.R) }
    $cx2 = if ($qd.qx -gt 0) { [Math]::Min([double]$R.x2, $qd.hx + $qd.R) } else { [Math]::Min([double]$R.x2, $qd.hx) }
    $cy1 = if ($qd.qy -gt 0) { [Math]::Max([double]$R.y1, $qd.hy) } else { [Math]::Max([double]$R.y1, $qd.hy - $qd.R) }
    $cy2 = if ($qd.qy -gt 0) { [Math]::Min([double]$R.y2, $qd.hy + $qd.R) } else { [Math]::Min([double]$R.y2, $qd.hy) }
    if (($cx2 - $cx1) -le $eps -or ($cy2 - $cy1) -le $eps) { return $false }
    $px = Clamp-Val $qd.hx $cx1 $cx2
    $py = Clamp-Val $qd.hy $cy1 $cy2
    $d  = [Math]::Sqrt(($px - $qd.hx) * ($px - $qd.hx) + ($py - $qd.hy) * ($py - $qd.hy))
    return ($d -lt ($qd.R - $eps))
}

# PS 5.1-safe QuarterDisk AABB + intersection
function Get-QDBox($qd) {
    $x1 = if ($qd.qx -gt 0) { $qd.hx } else { $qd.hx - $qd.R }
    $x2 = if ($qd.qx -gt 0) { $qd.hx + $qd.R } else { $qd.hx }
    $y1 = if ($qd.qy -gt 0) { $qd.hy } else { $qd.hy - $qd.R }
    $y2 = if ($qd.qy -gt 0) { $qd.hy + $qd.R } else { $qd.hy }
    return New-RectObj $x1 $y1 $x2 $y2
}

function Test-QDOverlap($q1, $q2, [double]$eps = 0.005) {
    $b1 = Get-QDBox $q1
    $b2 = Get-QDBox $q2
    if (-not (Test-RectOverlap $b1 $b2 $eps)) { return $false }
    $ix1 = [Math]::Max($b1.x1, $b2.x1); $ix2 = [Math]::Min($b1.x2, $b2.x2)
    $iy1 = [Math]::Max($b1.y1, $b2.y1); $iy2 = [Math]::Min($b1.y2, $b2.y2)
    $step = 0.02
    for ($x = $ix1 + $eps; $x -lt $ix2 - $eps; $x += $step) {
        for ($y = $iy1 + $eps; $y -lt $iy2 - $eps; $y += $step) {
            $d1 = [Math]::Sqrt(($x - $q1.hx) * ($x - $q1.hx) + ($y - $q1.hy) * ($y - $q1.hy))
            if ($d1 -lt ($q1.R - $eps)) {
                $d2 = [Math]::Sqrt(($x - $q2.hx) * ($x - $q2.hx) + ($y - $q2.hy) * ($y - $q2.hy))
                if ($d2 -lt ($q2.R - $eps)) { return $true }
            }
        }
    }
    return $false
}

function Test-SegmentIntersectsRect([double]$x1, [double]$y1, [double]$x2, [double]$y2, $R, [double]$eps = 0.002) {
    $rx1 = $R.x1 + $eps; $rx2 = $R.x2 - $eps
    $ry1 = $R.y1 + $eps; $ry2 = $R.y2 - $eps
    if ($rx1 -ge $rx2 -or $ry1 -ge $ry2) { return $false }
    $dx = $x2 - $x1; $dy = $y2 - $y1
    $t0 = 0.0; $t1 = 1.0
    $p = @(-$dx, $dx, -$dy, $dy)
    $q = @(($x1 - $rx1), ($rx2 - $x1), ($y1 - $ry1), ($ry2 - $y1))
    for ($i = 0; $i -lt 4; $i++) {
        if ([Math]::Abs($p[$i]) -lt 1e-12) {
            if ($q[$i] -lt 0) { return $false }
        } else {
            $t = $q[$i] / $p[$i]
            if ($p[$i] -lt 0) {
                if ($t -gt $t1) { return $false }
                if ($t -gt $t0) { $t0 = $t }
            } else {
                if ($t -lt $t0) { return $false }
                if ($t -lt $t1) { $t1 = $t }
            }
        }
    }
    return ($t0 -le $t1)
}

function Build-WallGrid($walls) {
    $rawX = New-Object System.Collections.Generic.List[double]
    $rawY = New-Object System.Collections.Generic.List[double]
    foreach ($w in $walls) {
        $rawX.Add([double]$w.x1); $rawX.Add([double]$w.x2)
        $rawY.Add([double]$w.y1); $rawY.Add([double]$w.y2)
    }
    $rawX.Sort(); $rawY.Sort()
    $xs = New-Object System.Collections.Generic.List[double]
    $ys = New-Object System.Collections.Generic.List[double]
    foreach ($v in $rawX) { if ($xs.Count -eq 0 -or ($v - $xs[$xs.Count - 1]) -gt 0.001) { $xs.Add($v) } }
    foreach ($v in $rawY) { if ($ys.Count -eq 0 -or ($v - $ys[$ys.Count - 1]) -gt 0.001) { $ys.Add($v) } }
    $nx = [Math]::Max(1, $xs.Count - 1)
    $ny = [Math]::Max(1, $ys.Count - 1)
    $grid = New-Object 'bool[,]' $nx, $ny
    for ($i = 0; $i -lt $nx; $i++) {
        $mx = ($xs[$i] + $xs[$i + 1]) * 0.5
        for ($j = 0; $j -lt $ny; $j++) {
            $my = ($ys[$j] + $ys[$j + 1]) * 0.5
            foreach ($w in $walls) {
                if ($mx -gt $w.x1 -and $mx -lt $w.x2 -and $my -gt $w.y1 -and $my -lt $w.y2) {
                    $grid[$i, $j] = $true; break
                }
            }
        }
    }
    return @{ xs = $xs; ys = $ys; nx = $nx; ny = $ny; grid = $grid }
}

function Query-WallGrid($wg, $R, [double]$eps = 0.002) {
    $solidArea = 0.0
    $firstCell = $null
    $reqArea = [Math]::Max(0.0, ($R.x2 - $R.x1) * ($R.y2 - $R.y1))
    for ($i = 0; $i -lt $wg.nx; $i++) {
        $cx1 = $wg.xs[$i]; $cx2 = $wg.xs[$i + 1]
        $ox = [Math]::Min($cx2, $R.x2) - [Math]::Max($cx1, $R.x1)
        if ($ox -le $eps) { continue }
        for ($j = 0; $j -lt $wg.ny; $j++) {
            if (-not $wg.grid[$i, $j]) { continue }
            $cy1 = $wg.ys[$j]; $cy2 = $wg.ys[$j + 1]
            $oy = [Math]::Min($cy2, $R.y2) - [Math]::Max($cy1, $R.y1)
            if ($oy -le $eps) { continue }
            $solidArea += ($ox * $oy)
            if ($null -eq $firstCell) { $firstCell = New-RectObj $cx1 $cy1 $cx2 $cy2 }
        }
    }
    return @{
        AnySolid  = ($solidArea -gt ($eps * $eps))
        AllSolid  = ($reqArea -gt 0 -and ([Math]::Abs($solidArea - $reqArea) -le 0.005 * [Math]::Max(1.0, $reqArea) -or ($reqArea - $solidArea) -le 0.0005))
        SolidArea = $solidArea
        ReqArea   = $reqArea
        FirstCell = $firstCell
    }
}

function Get-ColRect($col, [double]$pad = 0.0) {
    return New-RectObj ($col.cx - $col.w * 0.5 - $pad) ($col.cy - $col.d * 0.5 - $pad) ($col.cx + $col.w * 0.5 + $pad) ($col.cy + $col.d * 0.5 + $pad)
}

function Get-DoorGeometry($d) {
    $jamb = if ($null -ne $d.jamb_m) { [double]$d.jamb_m } else { 0.05 }
    $lt   = if ($null -ne $d.leaf_thick_m) { [double]$d.leaf_thick_m } else { 0.045 }
    $qds  = New-Object System.Collections.ArrayList
    $leaves = New-Object System.Collections.ArrayList
    $openRect = New-RectObj $d.x1 $d.y1 $d.x2 $d.y2

    if ($d.type -eq "sliding" -or $d.type -eq "portal") {
        return @{ OpenRect = $openRect; QuarterDisks = $qds; Leaves = $leaves; ClearW = $(if ($d.orientation -eq "H") { $d.x2 - $d.x1 } else { $d.y2 - $d.y1 }) }
    }

    if ($d.orientation -eq "H") {
        $w = $d.x2 - $d.x1
        $hy = if ($d.swing -eq "UP") { [double]$d.y2 } else { [double]$d.y1 }
        $qy = if ($d.swing -eq "UP") { 1 } else { -1 }
        if ($d.type -eq "double" -or $d.type -eq "gate") {
            $L = ($w - 2.0 * $jamb) * 0.5
            $hxL = $d.x1 + $jamb; $hxR = $d.x2 - $jamb
            $null = $qds.Add([PSCustomObject]@{ hx = $hxL; hy = $hy; R = $L; qx = 1;  qy = $qy })
            $null = $qds.Add([PSCustomObject]@{ hx = $hxR; hy = $hy; R = $L; qx = -1; qy = $qy })
            $null = $leaves.Add((New-RectObj $hxL $hy ($hxL + $lt) ($hy + $qy * $L)))
            $null = $leaves.Add((New-RectObj ($hxR - $lt) $hy $hxR ($hy + $qy * $L)))
            $clearW = $L - $lt
        } else {
            $L = $w - 2.0 * $jamb
            if ($d.hinge -eq "LEFT") {
                $hx = $d.x1 + $jamb; $qx = 1
                $null = $leaves.Add((New-RectObj $hx $hy ($hx + $lt) ($hy + $qy * $L)))
            } else {
                $hx = $d.x2 - $jamb; $qx = -1
                $null = $leaves.Add((New-RectObj ($hx - $lt) $hy $hx ($hy + $qy * $L)))
            }
            $null = $qds.Add([PSCustomObject]@{ hx = $hx; hy = $hy; R = $L; qx = $qx; qy = $qy })
            $clearW = $L - $lt
        }
    } else {
        $h = $d.y2 - $d.y1
        $hx = if ($d.swing -eq "RIGHT") { [double]$d.x2 } else { [double]$d.x1 }
        $qx = if ($d.swing -eq "RIGHT") { 1 } else { -1 }
        $L = $h - 2.0 * $jamb
        if ($d.hinge -eq "BOT") {
            $hy = $d.y1 + $jamb; $qy = 1
            $null = $leaves.Add((New-RectObj $hx $hy ($hx + $qx * $L) ($hy + $lt)))
        } else {
            $hy = $d.y2 - $jamb; $qy = -1
            $null = $leaves.Add((New-RectObj $hx ($hy - $lt) ($hx + $qx * $L) $hy))
        }
        $null = $qds.Add([PSCustomObject]@{ hx = $hx; hy = $hy; R = $L; qx = $qx; qy = $qy })
        $clearW = $L - $lt
    }
    return @{ OpenRect = $openRect; QuarterDisks = $qds; Leaves = $leaves; ClearW = $clearW }
}

# ==============================================================================
# SUMMARY & REPORT OUTPUT (shared by the CHK00 early exit and the normal run)
# ==============================================================================
$loadedExtensions = New-Object System.Collections.ArrayList
function Complete-Validation {
    $status = if ($errors.Count -eq 0) { "PASS" } else { "FAIL" }
    $summary = [PSCustomObject]@{
        status            = $status
        spec_path         = $SpecPath
        total_errors      = $errors.Count
        total_warns       = $warnings.Count
        extensions_loaded = @($loadedExtensions)
        errors            = $errors
        warnings          = $warnings
    }
    if ($ReportPath -ne "") {
        $summary | ConvertTo-Json -Depth 8 | Set-Content -Encoding UTF8 $ReportPath
    }
    if ($evLoggerLoaded) {
        $coreGroups = @(
            @{ id = "CHK01"; name = "Wall Openings & Bounds" },
            @{ id = "CHK02"; name = "Door Approach & 0.45m ADA Latch" },
            @{ id = "CHK03"; name = "Solid Wall Nibs (>= 0.10m)" },
            @{ id = "CHK04"; name = "Column Flush & Zero Intrusion" },
            @{ id = "CHK05"; name = "Column vs Swing/Fixture Clearance" },
            @{ id = "CHK06"; name = "Door 90-deg Swing vs Walls" },
            @{ id = "CHK07"; name = "Door vs Door Swing Separation" },
            @{ id = "CHK08"; name = "Door Swing vs Fixtures/Stairs" },
            @{ id = "CHK09"; name = "Sanitary Backing & Neufert Clearances" },
            @{ id = "CHK10"; name = "ADA Turning Circle (Dia 1.50m)" },
            @{ id = "CHK11"; name = "Corridor Width & Continuity" },
            @{ id = "CHK12"; name = "Stair/Elevator/Ramp & Wall Thickness" },
            @{ id = "CHK13"; name = "6-Point Door Probe & Room BFS" },
            @{ id = "CHK14"; name = "Cross-Floor GF<->FF Stacking & Egress" }
        )
        foreach ($cg in $coreGroups) {
            $grpErrs = @($errors | Where-Object { $_.check_id -like "$($cg.id)*" })
            if ($grpErrs.Count -eq 0) {
                Log-ArchCheck -CheckId $cg.id -Result "pass" -Actor "CLASH-QA" -Level "ALL" -Message ("{0}: 0 clashes" -f $cg.name)
            } else {
                foreach ($ge in $grpErrs) {
                    Log-ArchCheck -CheckId $ge.check_id -Result "fail" -Actor "CLASH-QA" -Level $ge.floor -Entities $ge.entities -Message $ge.message
                }
            }
        }
        foreach ($efName in $loadedExtensions) {
            $extPrefix = if ($efName -match '^(CHK\d+)') { $Matches[1] } else { [System.IO.Path]::GetFileNameWithoutExtension($efName) }
            $extErrs = @($errors | Where-Object { $_.check_id -like "$extPrefix*" })
            if ($extErrs.Count -eq 0) {
                Log-ArchCheck -CheckId $extPrefix -Result "pass" -Actor "CLASH-QA" -Level "ALL" -Message ("{0}: 0 clashes" -f $efName)
            } else {
                foreach ($ee in $extErrs) {
                    Log-ArchCheck -CheckId $ee.check_id -Result "fail" -Actor "CLASH-QA" -Level $ee.floor -Entities $ee.entities -Message $ee.message
                }
            }
        }
        foreach ($w in $warnings) {
            Log-ArchCheck -CheckId $w.check_id -Result "warn" -Actor "CLASH-QA" -Level $w.floor -Entities $w.entities -Message $w.message
        }
        $totChecks = $coreGroups.Count + $loadedExtensions.Count
        if ($errors.Count -eq 0) {
            Log-ArchMessage -From "CLASH-QA" -To "ALL" -Tag "fix" -Text ("Gate 0 PASS: {0}/{0} invariants verified, 0 errors, {1} warnings" -f $totChecks, $warnings.Count)
        } else {
            Log-ArchMessage -From "CLASH-QA" -To "PLANNER" -Tag "clash" -Text ("Gate 0 BLOCKED: {0} geometric error(s) detected before drafting" -f $errors.Count)
        }
        Exit-ArchPhase -Status $status -Note ("ERRORS={0} WARNINGS={1} EXT={2}" -f $errors.Count, $warnings.Count, $loadedExtensions.Count)
    }
    Write-Output "======================================================================"
    Write-Output ("ARCH CLASH VALIDATION RESULT: {0} | ERRORS={1} | WARNINGS={2} | EXTENSIONS={3}" -f $status, $errors.Count, $warnings.Count, $loadedExtensions.Count)
    Write-Output "======================================================================"
    foreach ($e in $errors) {
        Write-Output ("  [ERROR] [{0}] [{1}] {2} -> {3}" -f $e.check_id, $e.floor, $e.entities, $e.message)
    }
    foreach ($w in $warnings) {
        Write-Output ("  [WARN]  [{0}] [{1}] {2} -> {3}" -f $w.check_id, $w.floor, $w.entities, $w.message)
    }
    # Exit code is the machine-readable gate for any harness: 0 = PASS, 1 = FAIL.
    if ($errors.Count -gt 0) { exit 1 }
    exit 0
}

# ==============================================================================
# CHECK 00: SPEC COMPLETENESS GATE (runs BEFORE any geometry check)
# An empty or incomplete plan_spec.json must never PASS Gate 0.
# ==============================================================================
function Test-HasProp($Obj, [string]$Name) {
    return ($null -ne $Obj -and $null -ne $Obj.PSObject.Properties[$Name] -and $null -ne $Obj.$Name)
}
function Test-IsNumber($v) {
    if ($null -eq $v) { return $false }
    $d = 0.0
    return [double]::TryParse([string]$v, [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$d)
}
function Test-RectFields($Obj, [string]$CheckId, [string]$Floor, [string]$Label) {
    foreach ($k in @("x1", "y1", "x2", "y2")) {
        if (-not (Test-IsNumber $Obj.$k)) {
            Add-Err $CheckId $Floor $Label ("Missing or non-numeric '{0}'." -f $k)
            return $false
        }
    }
    if ([double]$Obj.x2 -le [double]$Obj.x1 -or [double]$Obj.y2 -le [double]$Obj.y1) {
        Add-Err $CheckId $Floor $Label "Rectangle must satisfy x2 > x1 and y2 > y1."
        return $false
    }
    return $true
}

$requiredTolerances = @(
    "wall_join_m", "col_align_m", "min_wall_nib_m", "min_sliver_gap_m",
    "col_fixture_clearance_m", "default_door_approach_m",
    "ada_pull_approach_m", "ada_push_approach_m", "ada_pull_latch_m",
    "min_toilet_side_m", "ada_toilet_wall_side_min_m", "ada_toilet_wall_side_max_m",
    "ada_toilet_clear_width_m", "ada_toilet_clear_depth_m",
    "min_fixture_front_m", "max_egress_travel_m", "allowed_wall_thicknesses_m"
)

if (-not (Test-HasProp $spec "project")) {
    Add-Err "CHK00_SPEC_NO_PROJECT" "SPEC" "project" "Spec has no 'project' object."
} elseif ($null -eq $tol) {
    Add-Err "CHK00_SPEC_NO_TOLERANCES" "SPEC" "project.tolerances" "Spec has no 'project.tolerances' object."
} else {
    foreach ($k in $requiredTolerances) {
        if (-not (Test-HasProp $tol $k)) {
            Add-Err "CHK00_SPEC_TOLERANCE_MISSING" "SPEC" "project.tolerances.$k" "Required tolerance is missing (every field is mandatory; see references/plan-spec-schema.md)."
        } elseif ($k -eq "allowed_wall_thicknesses_m") {
            if (@($tol.$k).Count -eq 0) { Add-Err "CHK00_SPEC_TOLERANCE_MISSING" "SPEC" "project.tolerances.$k" "List of allowed wall thicknesses is empty." }
        } elseif (-not (Test-IsNumber $tol.$k) -or [double]$tol.$k -le 0) {
            Add-Err "CHK00_SPEC_TOLERANCE_INVALID" "SPEC" "project.tolerances.$k" "Tolerance must be a positive number."
        }
    }
}

$specFloors = @()
if (Test-HasProp $spec "floors") { $specFloors = @($spec.floors) }
if ($specFloors.Count -eq 0) {
    Add-Err "CHK00_SPEC_NO_FLOORS" "SPEC" "floors" "Spec contains no floors - nothing would be validated."
}
$seenFloorIds = @{}
foreach ($fl in $specFloors) {
    $fid = if (Test-HasProp $fl "id") { [string]$fl.id } else { "" }
    if ([string]::IsNullOrWhiteSpace($fid)) {
        Add-Err "CHK00_FLOOR_NO_ID" "SPEC" "floors[]" "Every floor needs a non-empty 'id' (e.g. GF, FF, B1, F2)."
        continue
    }
    if ($seenFloorIds.ContainsKey($fid)) { Add-Err "CHK00_FLOOR_DUP_ID" $fid $fid "Duplicate floor id." }
    $seenFloorIds[$fid] = $true

    if (-not (Test-HasProp $fl "walls") -or @($fl.walls).Count -eq 0) {
        Add-Err "CHK00_FLOOR_NO_WALLS" $fid "walls" "Floor has no walls - nothing would be validated."
    }
    if (-not (Test-HasProp $fl "allowed_envelope_rects") -or @($fl.allowed_envelope_rects).Count -eq 0) {
        Add-Err "CHK00_FLOOR_NO_ENVELOPE" $fid "allowed_envelope_rects" "Floor needs at least one buildable envelope rect (plot minus setbacks)."
    } else {
        foreach ($er in $fl.allowed_envelope_rects) { $null = Test-RectFields $er "CHK00_ENVELOPE_RECT" $fid "allowed_envelope_rects" }
    }

    $seenIds = @{}
    $groups = @(
        @{ name = "walls";            rect = $true },
        @{ name = "doors";            rect = $true },
        @{ name = "windows";          rect = $true },
        @{ name = "rolling_shutters"; rect = $true },
        @{ name = "shafts";           rect = $true },
        @{ name = "driveways";        rect = $true },
        @{ name = "ramps";            rect = $true },
        @{ name = "columns";          rect = $false },
        @{ name = "fixtures";         rect = $false },
        @{ name = "stairs";           rect = $false },
        @{ name = "rooms";            rect = $false },
        @{ name = "corridors";        rect = $false },
        @{ name = "ada_circles";      rect = $false },
        @{ name = "egress_paths";     rect = $false }
    )
    foreach ($g in $groups) {
        if (-not (Test-HasProp $fl $g.name)) { continue }
        foreach ($item in @($fl.($g.name))) {
            $iid = if (Test-HasProp $item "id") { [string]$item.id } else { "" }
            if ([string]::IsNullOrWhiteSpace($iid)) {
                Add-Err "CHK00_ITEM_NO_ID" $fid $g.name "Every element needs a non-empty 'id'."
                continue
            }
            if ($seenIds.ContainsKey($iid)) { Add-Err "CHK00_ITEM_DUP_ID" $fid $iid ("Duplicate element id on this floor (also used in '{0}')." -f $seenIds[$iid]) }
            $seenIds[$iid] = $g.name
            if ($g.rect) { $null = Test-RectFields $item "CHK00_ITEM_BAD_RECT" $fid ("{0}.{1}" -f $g.name, $iid) }
        }
    }
    foreach ($col in @($fl.columns)) {
        if ($null -eq $col) { continue }
        foreach ($k in @("cx", "cy", "w", "d")) {
            if (-not (Test-IsNumber $col.$k)) { Add-Err "CHK00_COLUMN_FIELDS" $fid $col.id ("Column needs numeric '{0}'." -f $k) }
        }
    }
    foreach ($d in @($fl.doors)) {
        if ($null -eq $d) { continue }
        if ($d.orientation -ne "H" -and $d.orientation -ne "V") {
            Add-Err "CHK00_DOOR_FIELDS" $fid $d.id "Door 'orientation' must be H or V."
            continue
        }
        $types = @("single", "double", "gate", "sliding", "portal")
        if ($types -notcontains [string]$d.type) {
            Add-Err "CHK00_DOOR_FIELDS" $fid $d.id ("Door 'type' must be one of: {0}." -f ($types -join ", "))
            continue
        }
        if ($d.type -eq "sliding" -or $d.type -eq "portal") { continue }
        if ($d.orientation -eq "H" -and $d.swing -ne "UP" -and $d.swing -ne "DOWN") {
            Add-Err "CHK00_DOOR_FIELDS" $fid $d.id "Horizontal door 'swing' must be UP or DOWN."
        }
        if ($d.orientation -eq "V" -and $d.swing -ne "LEFT" -and $d.swing -ne "RIGHT") {
            Add-Err "CHK00_DOOR_FIELDS" $fid $d.id "Vertical door 'swing' must be LEFT or RIGHT."
        }
        if ($d.type -eq "single") {
            if ($d.orientation -eq "H" -and $d.hinge -ne "LEFT" -and $d.hinge -ne "RIGHT") {
                Add-Err "CHK00_DOOR_FIELDS" $fid $d.id "Horizontal single door 'hinge' must be LEFT or RIGHT."
            }
            if ($d.orientation -eq "V" -and $d.hinge -ne "TOP" -and $d.hinge -ne "BOT") {
                Add-Err "CHK00_DOOR_FIELDS" $fid $d.id "Vertical single door 'hinge' must be TOP or BOT."
            }
        }
    }
}

if ($errors.Count -gt 0) {
    # Geometry checks on an incomplete spec would produce misleading results.
    Complete-Validation
}

# ==============================================================================
# RUN PER-FLOOR INVARIANTS (CHECKS 1..13)
# ==============================================================================
$groundFloorId = if (Test-HasProp $spec.project "ground_floor_id") { [string]$spec.project.ground_floor_id } else { "GF" }
$floorsById = @{}
foreach ($fl in $spec.floors) {
    $floorsById[$fl.id] = $fl
    $fid = $fl.id
    $wg = Build-WallGrid $fl.walls

    # Combine all openings for Check 1 & 3 & 4
    $allOpenings = New-Object System.Collections.ArrayList
    foreach ($d in $fl.doors)            { $null = $allOpenings.Add(@{ kind = "door";    obj = $d }) }
    foreach ($w in $fl.windows)          { $null = $allOpenings.Add(@{ kind = "window";  obj = $w }) }
    foreach ($rs in $fl.rolling_shutters){ $null = $allOpenings.Add(@{ kind = "shutter"; obj = $rs }) }
    if ($null -ne $fl.elevator) {
        $eo = $fl.elevator.door_opening
        $null = $allOpenings.Add(@{ kind = "elev_door"; obj = [PSCustomObject]@{ id = "$($fl.elevator.id)-DOOR"; tag = "EL"; orientation = $eo.orientation; host_type = "core"; x1 = $eo.x1; y1 = $eo.y1; x2 = $eo.x2; y2 = $eo.y2 } })
    }

    # Precompute door geometry
    $doorGeom = @{}
    foreach ($d in $fl.doors) { $doorGeom[$d.id] = Get-DoorGeometry $d }

    # --------------------------------------------------------------------------
    # CHECK 1: WALL_BLOCKS_DOOR_OPENING & OPENING-VS-OPENING OVERLAP
    # --------------------------------------------------------------------------
    for ($i = 0; $i -lt $allOpenings.Count; $i++) {
        $o = $allOpenings[$i].obj
        $inner = New-RectObj ($o.x1 + 0.002) ($o.y1 + 0.002) ($o.x2 - 0.002) ($o.y2 - 0.002)
        $q = Query-WallGrid $wg $inner 0.002
        if ($q.AnySolid) {
            Add-Err "CHK01_WALL_BLOCKS_OPENING" $fid "$($o.id) ($($o.tag))" ("Solid wall occupies {0:N4} m2 INSIDE opening [{1:N3}..{2:N3}]x[{3:N3}..{4:N3}] (wall cell [{5:N3}..{6:N3}]x[{7:N3}..{8:N3}])" -f $q.SolidArea, $o.x1, $o.x2, $o.y1, $o.y2, $q.FirstCell.x1, $q.FirstCell.x2, $q.FirstCell.y1, $q.FirstCell.y2)
        }
        for ($j = $i + 1; $j -lt $allOpenings.Count; $j++) {
            $o2 = $allOpenings[$j].obj
            if (Test-RectOverlap $o $o2 0.002) {
                Add-Err "CHK01_OPENING_OVERLAP" $fid "$($o.id) vs $($o2.id)" "Two openings overlap geometrically."
            }
        }
    }

    # --------------------------------------------------------------------------
    # CHECK 2: WALL_BLOCKS_DOOR_APPROACH (+ ADA LATCH PULL CLEARANCE)
    # --------------------------------------------------------------------------
    foreach ($d in $fl.doors) {
        if ($d.type -eq "gate") { continue }
        $appD = [double]$tol.default_door_approach_m
        $appA = $appD; $appB = $appD
        if ($d.is_ada) {
            # Pull side = swing side -> 1.50m; Push side -> 1.20m
            $appPull = [double]$tol.ada_pull_approach_m
            $appPush = [double]$tol.ada_push_approach_m
            if ($d.orientation -eq "H") {
                if ($d.swing -eq "UP") { $appB = $appPull; $appA = $appPush } else { $appA = $appPull; $appB = $appPush }
            } else {
                if ($d.swing -eq "RIGHT") { $appB = $appPull; $appA = $appPush } else { $appA = $appPull; $appB = $appPush }
            }
        }
        if ($d.orientation -eq "H") {
            $boxA = New-RectObj ($d.x1 + 0.02) ($d.y1 - $appA) ($d.x2 - 0.02) ($d.y1 - 0.002)
            $boxB = New-RectObj ($d.x1 + 0.02) ($d.y2 + 0.002) ($d.x2 - 0.02) ($d.y2 + $appB)
        } else {
            $boxA = New-RectObj ($d.x1 - $appA) ($d.y1 + 0.02) ($d.x1 - 0.002) ($d.y2 - 0.02)
            $boxB = New-RectObj ($d.x2 + 0.002) ($d.y1 + 0.02) ($d.x2 + $appB) ($d.y2 - 0.02)
        }
        foreach ($sidePair in @(@("SideA", $boxA), @("SideB", $boxB))) {
            $sName = $sidePair[0]; $bRect = $sidePair[1]
            $q = Query-WallGrid $wg $bRect 0.005
            if ($q.AnySolid) {
                Add-Err "CHK02_WALL_IN_APPROACH" $fid "$($d.id) ($($d.tag)) $sName" ("Wall intrudes into {0} approach box [{1:N3}..{2:N3}]x[{3:N3}..{4:N3}] at wall [{5:N3}..{6:N3}]x[{7:N3}..{8:N3}]" -f $sName, $bRect.x1, $bRect.x2, $bRect.y1, $bRect.y2, $q.FirstCell.x1, $q.FirstCell.x2, $q.FirstCell.y1, $q.FirstCell.y2)
            }
            foreach ($rmp in $fl.ramps) {
                $rSlope = New-RectObj $rmp.x1 $rmp.y1 $rmp.x2 $rmp.y2
                if (Test-RectOverlap $bRect $rSlope 0.005) {
                    Add-Err "CHK02_RAMP_IN_APPROACH" $fid "$($d.id) vs $($rmp.id)" "Door approach overlaps sloped ramp."
                }
            }
            foreach ($st in $fl.stairs) {
                foreach ($flt in $st.flights) {
                    if (Test-RectOverlap $bRect $flt 0.005) {
                        Add-Err "CHK02_STAIR_IN_APPROACH" $fid "$($d.id) vs $($st.id).$($flt.id)" "Door approach collides with stair treads!"
                    }
                }
            }
        }
        # ADA pull-side latch clearance >= 0.45m
        if ($d.is_ada -and $d.type -eq "single") {
            $latchPad = [double]$tol.ada_pull_latch_m
            if ($d.orientation -eq "H") {
                $ly1 = if ($d.swing -eq "UP") { $d.y2 + 0.002 } else { $d.y1 - 1.20 }
                $ly2 = if ($d.swing -eq "UP") { $d.y2 + 1.20 } else { $d.y1 - 0.002 }
                $lBox = if ($d.hinge -eq "RIGHT") { New-RectObj ($d.x1 - $latchPad) $ly1 ($d.x1 - 0.002) $ly2 } else { New-RectObj ($d.x2 + 0.002) $ly1 ($d.x2 + $latchPad) $ly2 }
            } else {
                $lx1 = if ($d.swing -eq "RIGHT") { $d.x2 + 0.002 } else { $d.x1 - 1.20 }
                $lx2 = if ($d.swing -eq "RIGHT") { $d.x2 + 1.20 } else { $d.x1 - 0.002 }
                $lBox = if ($d.hinge -eq "TOP") { New-RectObj $lx1 ($d.y1 - $latchPad) $lx2 ($d.y1 - 0.002) } else { New-RectObj $lx1 ($d.y2 + 0.002) $lx2 ($d.y2 + $latchPad) }
            }
            $ql = Query-WallGrid $wg $lBox 0.005
            if ($ql.AnySolid) {
                Add-Err "CHK02_ADA_LATCH_BLOCKED" $fid "$($d.id) ($($d.tag))" ("ADA pull-side {0:N2}m latch clearance [{1:N3}..{2:N3}]x[{3:N3}..{4:N3}] blocked by wall!" -f $latchPad, $lBox.x1, $lBox.x2, $lBox.y1, $lBox.y2)
            }
        }
    }

    # --------------------------------------------------------------------------
    # CHECK 3: DOOR_HOST_WALL_CONTINUITY & MIN NIB >= 0.10m
    # --------------------------------------------------------------------------
    $minNib = [double]$tol.min_wall_nib_m
    foreach ($entry in $allOpenings) {
        $o = $entry.obj
        if ($o.host_type -eq "storefront" -or $o.host_type -eq "gate") { continue }
        if ($o.orientation -eq "H") {
            $leftProbe  = New-RectObj ($o.x1 - $minNib) ($o.y1 + 0.005) ($o.x1 - 0.002) ($o.y2 - 0.005)
            $rightProbe = New-RectObj ($o.x2 + 0.002)   ($o.y1 + 0.005) ($o.x2 + $minNib) ($o.y2 - 0.005)
        } else {
            $leftProbe  = New-RectObj ($o.x1 + 0.005) ($o.y1 - $minNib) ($o.x2 - 0.005) ($o.y1 - 0.002)
            $rightProbe = New-RectObj ($o.x1 + 0.005) ($o.y2 + 0.002)   ($o.x2 - 0.005) ($o.y2 + $minNib)
        }
        $qL = Query-WallGrid $wg $leftProbe 0.002
        $qR = Query-WallGrid $wg $rightProbe 0.002
        if (-not $qL.AllSolid) {
            Add-Err "CHK03_HOST_NIB_LEFT" $fid "$($o.id) ($($o.tag))" ("Missing solid >={0:N2}m host wall nib on Left/Bottom end [{1:N3}..{2:N3}]x[{3:N3}..{4:N3}] (solid {5:N4}/{6:N4})" -f $minNib, $leftProbe.x1, $leftProbe.x2, $leftProbe.y1, $leftProbe.y2, $qL.SolidArea, $qL.ReqArea)
        }
        if (-not $qR.AllSolid) {
            Add-Err "CHK03_HOST_NIB_RIGHT" $fid "$($o.id) ($($o.tag))" ("Missing solid >={0:N2}m host wall nib on Right/Top end [{1:N3}..{2:N3}]x[{3:N3}..{4:N3}] (solid {5:N4}/{6:N4})" -f $minNib, $rightProbe.x1, $rightProbe.x2, $rightProbe.y1, $rightProbe.y2, $qR.SolidArea, $qR.ReqArea)
        }
    }

    # --------------------------------------------------------------------------
    # CHECK 4: COL_BLOCKS_DOOR_OR_SWING (AND WINDOWS / SHUTTERS)
    # --------------------------------------------------------------------------
    foreach ($col in $fl.columns) {
        $cRect = Get-ColRect $col 0.0
        foreach ($entry in $allOpenings) {
            $o = $entry.obj
            if (Test-RectOverlap $cRect $o 0.002) {
                Add-Err "CHK04_COL_IN_OPENING" $fid "$($col.id) vs $($o.id) ($($o.tag))" ("Column [{0:N3}..{1:N3}]x[{2:N3}..{3:N3}] overlaps opening [{4:N3}..{5:N3}]x[{6:N3}..{7:N3}]!" -f $cRect.x1, $cRect.x2, $cRect.y1, $cRect.y2, $o.x1, $o.x2, $o.y1, $o.y2)
            }
        }
        foreach ($d in $fl.doors) {
            $dg = $doorGeom[$d.id]
            foreach ($qd in $dg.QuarterDisks) {
                if (Test-RectIntersectsQuarterDisk $cRect $qd 0.002) {
                    Add-Err "CHK04_COL_IN_SWING" $fid "$($col.id) vs $($d.id) ($($d.tag))" "Column obstructs door 90-degree swing arc!"
                }
            }
        }
    }

    # --------------------------------------------------------------------------
    # CHECK 5: COL_BLOCKS_FIXTURE_OR_CORRIDOR (INCLUDING ELEVATOR, STAIR, DRIVEWAY)
    # --------------------------------------------------------------------------
    $colPad = [double]$tol.col_fixture_clearance_m
    foreach ($col in $fl.columns) {
        $cExact = Get-ColRect $col 0.0
        $cPad   = Get-ColRect $col $colPad
        foreach ($fx in $fl.fixtures) {
            if (Test-RectOverlap $cPad $fx.body_rect 0.002) {
                Add-Err "CHK05_COL_HITS_FIXTURE" $fid "$($col.id) vs $($fx.id)" ("Column within {0:N2}m of fixture [{1:N3}..{2:N3}]x[{3:N3}..{4:N3}]" -f $colPad, $fx.body_rect.x1, $fx.body_rect.x2, $fx.body_rect.y1, $fx.body_rect.y2)
            }
            if ($null -ne $fx.grab_bars) {
                foreach ($gb in $fx.grab_bars) {
                    if (Test-RectOverlap $cPad $gb 0.002) {
                        Add-Err "CHK05_COL_HITS_GRABBAR" $fid "$($col.id) vs $($fx.id)" "Column collides with ADA grab bar!"
                    }
                }
            }
        }
        foreach ($sh in $fl.shafts) {
            if (Test-RectOverlap $cExact $sh 0.002) {
                Add-Err "CHK05_COL_IN_SHAFT" $fid "$($col.id) vs $($sh.id)" "Column protrudes into MEP shaft clear interior!"
            }
        }
        if ($null -ne $fl.elevator) {
            if (Test-RectOverlap $cExact $fl.elevator.shaft_clear 0.002) {
                Add-Err "CHK05_COL_IN_ELEV_SHAFT" $fid "$($col.id) vs $($fl.elevator.id)" "Column protrudes into clear elevator hoistway!"
            }
            if (Test-RectOverlap $cExact $fl.elevator.lobby_clear 0.002) {
                Add-Err "CHK05_COL_IN_ELEV_LOBBY" $fid "$($col.id) vs $($fl.elevator.id)" "Column protrudes into mandatory 1.50x1.50m elevator lobby!"
            }
        }
        foreach ($st in $fl.stairs) {
            if (Test-RectOverlap $cExact $st.enclosure_clear 0.002) {
                Add-Err "CHK05_COL_IN_STAIR" $fid "$($col.id) vs $($st.id)" "Column protrudes into clear staircase flights/landings!"
            }
        }
        foreach ($cor in $fl.corridors) {
            foreach ($cr in $cor.rects) {
                if (Test-RectOverlap $cExact $cr 0.002) {
                    Add-Err "CHK05_COL_IN_CORRIDOR" $fid "$($col.id) vs $($cor.id)" "Column encroaches into mandatory corridor clear width!"
                }
            }
        }
        foreach ($drv in $fl.driveways) {
            if (Test-RectOverlap $cExact $drv 0.002) {
                Add-Err "CHK05_COL_IN_DRIVEWAY" $fid "$($col.id) vs $($drv.id)" "Column encroaches into clear side driveway!"
            }
        }
    }

    # --------------------------------------------------------------------------
    # CHECK 6: DOOR_SWING_HITS_WALL
    # --------------------------------------------------------------------------
    foreach ($d in $fl.doors) {
        $dg = $doorGeom[$d.id]
        foreach ($qd in $dg.QuarterDisks) {
            foreach ($w in $fl.walls) {
                if (Test-RectIntersectsQuarterDisk $w $qd 0.003) {
                    Add-Err "CHK06_SWING_HITS_WALL" $fid "$($d.id) ($($d.tag)) vs $($w.id)" ("Door swing arc (hinge {0:N3},{1:N3} R={2:N3}) collides with wall [{3:N3}..{4:N3}]x[{5:N3}..{6:N3}]" -f $qd.hx, $qd.hy, $qd.R, $w.x1, $w.x2, $w.y1, $w.y2)
                }
            }
        }
    }

    # --------------------------------------------------------------------------
    # CHECK 7: DOOR_SWING_HITS_DOOR
    # --------------------------------------------------------------------------
    for ($i = 0; $i -lt $fl.doors.Count; $i++) {
        $d1 = $fl.doors[$i]; $g1 = $doorGeom[$d1.id]
        for ($j = $i + 1; $j -lt $fl.doors.Count; $j++) {
            $d2 = $fl.doors[$j]; $g2 = $doorGeom[$d2.id]
            foreach ($q1 in $g1.QuarterDisks) {
                foreach ($q2 in $g2.QuarterDisks) {
                    if (Test-QDOverlap $q1 $q2 0.005) {
                        Add-Err "CHK07_DOOR_VS_DOOR" $fid "$($d1.id) ($($d1.tag)) vs $($d2.id) ($($d2.tag))" "Two door swing arcs intersect!"
                    }
                }
            }
        }
    }

    # --------------------------------------------------------------------------
    # CHECK 8: DOOR_SWING_HITS_FIXTURE (INCLUDING RAMPS & STAIR FLIGHTS)
    # --------------------------------------------------------------------------
    foreach ($d in $fl.doors) {
        $dg = $doorGeom[$d.id]
        foreach ($qd in $dg.QuarterDisks) {
            foreach ($fx in $fl.fixtures) {
                if (Test-RectIntersectsQuarterDisk $fx.body_rect $qd 0.003) {
                    Add-Err "CHK08_SWING_HITS_FIXTURE" $fid "$($d.id) ($($d.tag)) vs $($fx.id)" "Door swing collides with sanitary fixture!"
                }
                if ($null -ne $fx.grab_bars) {
                    foreach ($gb in $fx.grab_bars) {
                        if (Test-RectIntersectsQuarterDisk $gb $qd 0.003) {
                            Add-Err "CHK08_SWING_HITS_GRAB" $fid "$($d.id) ($($d.tag)) vs $($fx.id)" "Door swing collides with ADA grab bar!"
                        }
                    }
                }
            }
            foreach ($rmp in $fl.ramps) {
                if (Test-RectIntersectsQuarterDisk (New-RectObj $rmp.x1 $rmp.y1 $rmp.x2 $rmp.y2) $qd 0.003) {
                    Add-Err "CHK08_SWING_HITS_RAMP" $fid "$($d.id) vs $($rmp.id)" "Door swings directly onto sloped ramp!"
                }
            }
            foreach ($st in $fl.stairs) {
                foreach ($flt in $st.flights) {
                    if (Test-RectIntersectsQuarterDisk $flt $qd 0.003) {
                        Add-Err "CHK08_SWING_HITS_STAIR" $fid "$($d.id) vs $($st.id).$($flt.id)" "Door swings into stair flight!"
                    }
                }
            }
        }
    }

    # --------------------------------------------------------------------------
    # CHECK 9: FIXTURE_CLEARANCES (WALLS, BACKING, SIDE, FRONT, ADA TRANSFER)
    # --------------------------------------------------------------------------
    for ($i = 0; $i -lt $fl.fixtures.Count; $i++) {
        $fx = $fl.fixtures[$i]
        $br = $fx.body_rect
        # 9A: Overlap with walls
        $qw = Query-WallGrid $wg $br 0.003
        if ($qw.AnySolid) {
            Add-Err "CHK09A_FIXTURE_IN_WALL" $fid $fx.id ("Fixture [{0:N3}..{1:N3}]x[{2:N3}..{3:N3}] overlaps solid wall!" -f $br.x1, $br.x2, $br.y1, $br.y2)
        }
        # 9B: Overlap with other fixtures
        for ($j = $i + 1; $j -lt $fl.fixtures.Count; $j++) {
            $fx2 = $fl.fixtures[$j]
            if (Test-RectOverlap $br $fx2.body_rect 0.002) {
                Add-Err "CHK09B_FIXTURE_OVERLAP" $fid "$($fx.id) vs $($fx2.id)" "Two sanitary fixtures overlap!"
            }
        }
        # 9C: Solid backing wall behind fixture (NO window/door behind toilet or vanity!)
        if ($fx.wall_face -eq "TOP") {
            $backProbe = New-RectObj ($br.x1 + 0.02) ($fx.anchor_y + 0.02) ($br.x2 - 0.02) ($fx.anchor_y + 0.08)
        } elseif ($fx.wall_face -eq "BOT") {
            $backProbe = New-RectObj ($br.x1 + 0.02) ($fx.anchor_y - 0.08) ($br.x2 - 0.02) ($fx.anchor_y - 0.02)
        } elseif ($fx.wall_face -eq "LEFT") {
            $backProbe = New-RectObj ($fx.anchor_x - 0.08) ($br.y1 + 0.02) ($fx.anchor_x - 0.02) ($br.y2 - 0.02)
        } else {
            $backProbe = New-RectObj ($fx.anchor_x + 0.02) ($br.y1 + 0.02) ($fx.anchor_x + 0.08) ($br.y2 - 0.02)
        }
        $qb = Query-WallGrid $wg $backProbe 0.002
        if (-not $qb.AllSolid) {
            Add-Err "CHK09C_NO_SOLID_BACKING" $fid $fx.id ("Fixture backing [{0:N3}..{1:N3}]x[{2:N3}..{3:N3}] is NOT 100% solid wall (possible window/door/void behind toilet/vanity)!" -f $backProbe.x1, $backProbe.x2, $backProbe.y1, $backProbe.y2)
        }
        # 9D & 9E: Front & Side Clearance Boxes
        $frontD = [double]$tol.min_fixture_front_m
        if ($fx.kind -eq "toilet") {
            $cx = ($br.x1 + $br.x2) * 0.5
            $cy = ($br.y1 + $br.y2) * 0.5
            $sideMin = [double]$tol.min_toilet_side_m
            if ($fx.wall_face -eq "TOP" -or $fx.wall_face -eq "BOT") {
                # Check side clearance [cx - sideMin, cx + sideMin] across bowl depth
                $sideBox = New-RectObj ($cx - $sideMin + 0.005) ($br.y1 + 0.02) ($cx + $sideMin - 0.005) ($br.y2 - 0.02)
                $fBox = if ($fx.wall_face -eq "TOP") {
                    New-RectObj ($cx - 0.36) ($br.y1 - $frontD) ($cx + 0.36) ($br.y1 - 0.005)
                } else {
                    New-RectObj ($cx - 0.36) ($br.y2 + 0.005) ($cx + 0.36) ($br.y2 + $frontD)
                }
            } else {
                $sideBox = New-RectObj ($br.x1 + 0.02) ($cy - $sideMin + 0.005) ($br.x2 - 0.02) ($cy + $sideMin - 0.005)
                $fBox = if ($fx.wall_face -eq "LEFT") {
                    New-RectObj ($br.x2 + 0.005) ($cy - 0.36) ($br.x2 + $frontD) ($cy + 0.36)
                } else {
                    New-RectObj ($br.x1 - $frontD) ($cy - 0.36) ($br.x1 - 0.005) ($cy + 0.36)
                }
            }
            $qs = Query-WallGrid $wg $sideBox 0.005
            if ($qs.AnySolid) {
                Add-Err "CHK09D_TOILET_SIDE_WALL" $fid $fx.id ("Toilet side clearance < {0:N2}m from centerline (wall intrudes into side box)!" -f $sideMin)
            }
            foreach ($fx2 in $fl.fixtures) {
                if ($fx2.id -eq $fx.id) { continue }
                if (Test-RectOverlap $sideBox $fx2.body_rect 0.005) {
                    Add-Err "CHK09D_TOILET_SIDE_FIX" $fid "$($fx.id) vs $($fx2.id)" ("Fixture encroaches within {0:N2}m of toilet centerline!" -f $sideMin)
                }
                if (Test-RectOverlap $fBox $fx2.body_rect 0.005) {
                    Add-Err "CHK09E_TOILET_FRONT_FIX" $fid "$($fx.id) vs $($fx2.id)" ("Fixture intrudes into {0:N2}m toilet front knee space!" -f $frontD)
                }
            }
            $qf = Query-WallGrid $wg $fBox 0.005
            if ($qf.AnySolid) {
                Add-Err "CHK09E_TOILET_FRONT_WALL" $fid $fx.id ("Wall intrudes into {0:N2}m toilet front knee space!" -f $frontD)
            }
            # ADA 604.3.1 Clear Floor Space (1.525m W x 1.42m D from rear wall)
            if ($fx.is_ada -and $fx.wall_face -ne "TOP") {
                Add-Warn "CHK09E_ADA_NOT_CHECKED" $fid $fx.id ("ADA transfer-space check currently supports wall_face=TOP only (got '{0}'); verify this toilet manually or add a CHK15+ extension." -f $fx.wall_face)
            }
            if ($fx.is_ada) {
                $adaW = [double]$tol.ada_toilet_clear_width_m
                $adaD = [double]$tol.ada_toilet_clear_depth_m
                if ($fx.wall_face -eq "TOP") {
                    $adaBox = if ($fx.transfer_side -eq "RIGHT") {
                        New-RectObj ($cx - 0.45 + 0.005) ($fx.anchor_y - $adaD) ($cx - 0.45 + $adaW - 0.005) ($fx.anchor_y - 0.005)
                    } else {
                        New-RectObj ($cx + 0.45 - $adaW + 0.005) ($fx.anchor_y - $adaD) ($cx + 0.45 - 0.005) ($fx.anchor_y - 0.005)
                    }
                    # Verify wall-side distance in [0.405, 0.455]
                    $wallCheckX = if ($fx.transfer_side -eq "RIGHT") { $cx - 0.45 } else { $cx + 0.45 }
                    $wcProbe = if ($fx.transfer_side -eq "RIGHT") {
                        New-RectObj ($wallCheckX - 0.05) ($fx.anchor_y - 0.60) ($wallCheckX - 0.005) ($fx.anchor_y - 0.15)
                    } else {
                        New-RectObj ($wallCheckX + 0.005) ($fx.anchor_y - 0.60) ($wallCheckX + 0.05) ($fx.anchor_y - 0.15)
                    }
                    $qwc = Query-WallGrid $wg $wcProbe 0.002
                    if (-not $qwc.AllSolid) {
                        Add-Err "CHK09D_ADA_SIDEWALL" $fid $fx.id "ADA toilet centerline is not 0.45m from solid grab-bar side wall!"
                    }
                    foreach ($fx2 in $fl.fixtures) {
                        if ($fx2.id -eq $fx.id) { continue }
                        if (Test-RectOverlap $adaBox $fx2.body_rect 0.005) {
                            Add-Err "CHK09E_ADA_TRANSFER_BLOCKED" $fid "$($fx.id) vs $($fx2.id)" "Fixture intrudes into mandatory 1.525x1.42m ADA toilet clear transfer space!"
                        }
                    }
                    $qa = Query-WallGrid $wg $adaBox 0.005
                    if ($qa.AnySolid) {
                        Add-Err "CHK09E_ADA_TRANSFER_WALL" $fid $fx.id "Wall intrudes into mandatory 1.525x1.42m ADA toilet clear transfer space!"
                    }
                }
            }
        } elseif ($fx.kind -eq "vanity" -or $fx.kind -eq "counter") {
            if ($fx.wall_face -eq "TOP") {
                $vBox = New-RectObj ($br.x1 + 0.02) ($br.y1 - $frontD) ($br.x2 - 0.02) ($br.y1 - 0.005)
            } elseif ($fx.wall_face -eq "BOT") {
                $vBox = New-RectObj ($br.x1 + 0.02) ($br.y2 + 0.005) ($br.x2 - 0.02) ($br.y2 + $frontD)
            } elseif ($fx.wall_face -eq "LEFT") {
                $vBox = New-RectObj ($br.x2 + 0.005) ($br.y1 + 0.02) ($br.x2 + $frontD) ($br.y2 - 0.02)
            } else {
                $vBox = New-RectObj ($br.x1 - $frontD) ($br.y1 + 0.02) ($br.x1 - 0.005) ($br.y2 - 0.02)
            }
            $qv = Query-WallGrid $wg $vBox 0.005
            if ($qv.AnySolid) {
                Add-Err "CHK09E_VANITY_FRONT_WALL" $fid $fx.id ("Wall intrudes into {0:N2}m vanity/counter front standing clearance!" -f $frontD)
            }
        }
    }

    # --------------------------------------------------------------------------
    # CHECK 10: ADA_CIRCLE_UNOBSTRUCTED (Ø1.50m TURNING CIRCLE)
    # --------------------------------------------------------------------------
    foreach ($ac in $fl.ada_circles) {
        foreach ($w in $fl.walls) {
            if (Test-CircleIntersectsRect $ac.cx $ac.cy $ac.radius_m $w 0.003) {
                Add-Err "CHK10_ADA_CIRCLE_WALL" $fid "$($ac.id) vs $($w.id)" "ADA Ø1.50m turning circle intersects wall!"
            }
        }
        foreach ($col in $fl.columns) {
            if (Test-CircleIntersectsRect $ac.cx $ac.cy $ac.radius_m (Get-ColRect $col 0.0) 0.003) {
                Add-Err "CHK10_ADA_CIRCLE_COL" $fid "$($ac.id) vs $($col.id)" "ADA Ø1.50m turning circle intersects column!"
            }
        }
        foreach ($fx in $fl.fixtures) {
            if (Test-CircleIntersectsRect $ac.cx $ac.cy $ac.radius_m $fx.body_rect 0.003) {
                Add-Err "CHK10_ADA_CIRCLE_FIX" $fid "$($ac.id) vs $($fx.id)" "ADA Ø1.50m turning circle collides with fixture!"
            }
        }
        foreach ($d in $fl.doors) {
            $dg = $doorGeom[$d.id]
            foreach ($lf in $dg.Leaves) {
                if (Test-CircleIntersectsRect $ac.cx $ac.cy $ac.radius_m $lf 0.003) {
                    Add-Err "CHK10_ADA_CIRCLE_DOOR" $fid "$($ac.id) vs $($d.id)" "Open door leaf collides with ADA Ø1.50m turning circle!"
                }
            }
        }
    }

    # --------------------------------------------------------------------------
    # CHECK 11: CORRIDOR_CONTINUITY
    # --------------------------------------------------------------------------
    foreach ($cor in $fl.corridors) {
        foreach ($cr in $cor.rects) {
            $cw = [Math]::Min([double]($cr.x2 - $cr.x1), [double]($cr.y2 - $cr.y1))
            if ($cw -lt ($cor.min_width_m - 0.002)) {
                Add-Err "CHK11_CORRIDOR_NARROW" $fid $cor.id ("Corridor width {0:N3}m < min {1:N3}m!" -f $cw, $cor.min_width_m)
            }
            $qc = Query-WallGrid $wg $cr 0.003
            if ($qc.AnySolid) {
                Add-Err "CHK11_CORRIDOR_WALL" $fid $cor.id ("Solid wall intrudes into clear corridor [{0:N3}..{1:N3}]x[{2:N3}..{3:N3}]!" -f $cr.x1, $cr.x2, $cr.y1, $cr.y2)
            }
            foreach ($sh in $fl.shafts) {
                if (Test-RectOverlap $cr $sh 0.003) {
                    Add-Err "CHK11_CORRIDOR_SHAFT" $fid "$($cor.id) vs $($sh.id)" "MEP shaft intrudes into clear corridor!"
                }
            }
        }
    }

    # --------------------------------------------------------------------------
    # CHECK 12: CORE_LANDING_AND_SLIVERS (ELEVATOR, STAIRS, RAMPS, WALL THICKNESS, BADGES)
    # --------------------------------------------------------------------------
    if ($null -ne $fl.elevator) {
        $el = $fl.elevator
        $lw = $el.lobby_clear.x2 - $el.lobby_clear.x1
        $ld = $el.lobby_clear.y2 - $el.lobby_clear.y1
        if ($lw -lt 1.498 -or $ld -lt 1.498) {
            Add-Err "CHK12A_ELEV_LOBBY" $fid $el.id ("Elevator clear lobby {0:N3}x{1:N3}m < mandatory 1.50x1.50m!" -f $lw, $ld)
        }
        $qel = Query-WallGrid $wg $el.lobby_clear 0.003
        if ($qel.AnySolid) {
            Add-Err "CHK12A_ELEV_LOBBY_WALL" $fid $el.id "Wall intrudes into 1.50x1.50m elevator lobby!"
        }
        # Cab depth along entry direction >= 1.40m, width >= 1.10m
        $cabX = $el.cab.x2 - $el.cab.x1; $cabY = $el.cab.y2 - $el.cab.y1
        $entryD = if ($el.door_opening.orientation -eq "V") { $cabX } else { $cabY }
        $entryW = if ($el.door_opening.orientation -eq "V") { $cabY } else { $cabX }
        if ($entryD -lt 1.398 -or $entryW -lt 1.098) {
            Add-Err "CHK12A_ELEV_CAB_SIZE" $fid $el.id ("ADA elevator cab {0:N2}m depth x {1:N2}m width fails EN 81-70 min 1.40m D x 1.10m W!" -f $entryD, $entryW)
        }
        if (-not (Test-RectInsideAny $el.cab @($el.shaft_clear) -0.04)) {
            Add-Err "CHK12A_ELEV_CAB_FIT" $fid $el.id "Elevator cab lacks >=4cm clearance inside clear shaft!"
        }
        if (Test-RectOverlap $el.cab $el.counterweight 0.002) {
            Add-Err "CHK12A_ELEV_CWT_CLASH" $fid $el.id "Elevator cab overlaps counterweight!"
        }
    }

    foreach ($st in $fl.stairs) {
        $riserH = [double]$fl.floor_to_floor_h_m / [double]$st.total_risers
        if ($riserH -gt 0.1785 -or $riserH -lt 0.145) {
            Add-Err "CHK12B_STAIR_RISER" $fid $st.id ("Riser height {0:N4}m outside SBC [0.145, 0.178]m!" -f $riserH)
        }
        $maxFltW = 0.0
        foreach ($flt in $st.flights) {
            if ($flt.width_m -gt $maxFltW) { $maxFltW = [double]$flt.width_m }
            if ($flt.width_m -lt 1.118) {
                Add-Err "CHK12B_STAIR_WIDTH" $fid "$($st.id).$($flt.id)" ("Flight width {0:N3}m < 1.12m SBC min!" -f $flt.width_m)
            }
            if ($flt.tread_m -lt 0.279) {
                Add-Err "CHK12B_STAIR_TREAD" $fid "$($st.id).$($flt.id)" ("Tread {0:N3}m < 0.28m SBC min!" -f $flt.tread_m)
            }
        }
        foreach ($lnd in $st.landings) {
            $ld = [Math]::Min([double]($lnd.x2 - $lnd.x1), [double]($lnd.y2 - $lnd.y1))
            if ($ld -lt ($maxFltW - 0.002)) {
                Add-Err "CHK12B_STAIR_LANDING" $fid "$($st.id).$($lnd.id)" ("Landing depth {0:N3}m < flight width {1:N3}m (SBC 1011.6)!" -f $ld, $maxFltW)
            }
        }
    }

    foreach ($rmp in $fl.ramps) {
        $run = if ($rmp.run_axis -eq "X") { $rmp.x2 - $rmp.x1 } else { $rmp.y2 - $rmp.y1 }
        $slope = [double]$rmp.rise_m / $run
        if ($slope -gt (1.0 / 11.95)) {
            Add-Err "CHK12C_RAMP_SLOPE" $fid $rmp.id ("Ramp slope 1:{0:N2} ({1:N3}m rise / {2:N3}m run) exceeds SBC 1:12 max!" -f (1.0 / $slope), $rmp.rise_m, $run)
        }
        if ($rmp.clear_width_m -lt 1.198) {
            Add-Err "CHK12C_RAMP_WIDTH" $fid $rmp.id ("Ramp clear width {0:N2}m < 1.20m SBC min!" -f $rmp.clear_width_m)
        }
        foreach ($lp in @(@("TopLanding", $rmp.top_landing), @("BotLanding", $rmp.bot_landing))) {
            $lr = $lp[1]
            $ll = [Math]::Max([double]($lr.x2 - $lr.x1), [double]($lr.y2 - $lr.y1))
            $lw = [Math]::Min([double]($lr.x2 - $lr.x1), [double]($lr.y2 - $lr.y1))
            if ($ll -lt 1.498 -or $lw -lt 1.198) {
                Add-Err "CHK12C_RAMP_LANDING" $fid "$($rmp.id).$($lp[0])" ("Ramp landing {0:N2}x{1:N2}m < 1.50x1.20m min!" -f $ll, $lw)
            }
        }
    }

    # 12D: Allowed wall thicknesses
    $allowedThk = @($tol.allowed_wall_thicknesses_m)
    foreach ($w in $fl.walls) {
        $thk = [Math]::Round([Math]::Min([double]($w.x2 - $w.x1), [double]($w.y2 - $w.y1)), 3)
        $okThk = $false
        foreach ($at in $allowedThk) { if ([Math]::Abs($thk - [double]$at) -le 0.005) { $okThk = $true; break } }
        if (-not $okThk) {
            Add-Err "CHK12D_WALL_THK" $fid $w.id ("Non-standard wall thickness {0:N3}m (allowed: {1})" -f $thk, ($allowedThk -join ", "))
        }
    }

    # 12E: Door clear opening width + Badge-vs-Swing & Badge-vs-Col check
    foreach ($d in $fl.doors) {
        $dg = $doorGeom[$d.id]
        if ($d.is_ada -and $dg.ClearW -lt 0.898) {
            Add-Err "CHK12E_ADA_DOOR_CLEAR" $fid "$($d.id) ($($d.tag))" ("ADA door clear width {0:N3}m < 0.900m SBC min!" -f $dg.ClearW)
        }
        if ($null -ne $d.tag_pos) {
            $tb = New-RectObj ($d.tag_pos.x - $d.tag_pos.r) ($d.tag_pos.y - $d.tag_pos.r) ($d.tag_pos.x + $d.tag_pos.r) ($d.tag_pos.y + $d.tag_pos.r)
            foreach ($col in $fl.columns) {
                if (Test-RectOverlap $tb (Get-ColRect $col 0.0) 0.005) {
                    Add-Err "CHK12E_BADGE_HITS_COL" $fid "$($d.id) badge vs $($col.id)" "Door tag badge overlaps structural column!"
                }
            }
            $qtb = Query-WallGrid $wg $tb 0.005
            if ($qtb.AnySolid) {
                Add-Err "CHK12E_BADGE_HITS_WALL" $fid "$($d.id) badge" "Door tag badge overlaps solid wall!"
            }
            foreach ($d2 in $fl.doors) {
                foreach ($qd2 in $doorGeom[$d2.id].QuarterDisks) {
                    if (Test-RectIntersectsQuarterDisk $tb $qd2 0.005) {
                        Add-Err "CHK12E_BADGE_IN_SWING" $fid "$($d.id) badge vs $($d2.id) swing" "Door tag badge sits inside a door swing arc!"
                    }
                }
            }
            foreach ($fx in $fl.fixtures) {
                if (Test-RectOverlap $tb $fx.body_rect 0.005) {
                    Add-Err "CHK12E_BADGE_HITS_FIX" $fid "$($d.id) badge vs $($fx.id)" "Door tag badge overlaps sanitary fixture!"
                }
            }
        }
    }

    # --------------------------------------------------------------------------
    # CHECK 13: ROOM_REACHABILITY (6-POINT GEOMETRIC DOOR PROBE + BFS!)
    # --------------------------------------------------------------------------
    $roomById = @{}
    foreach ($rm in $fl.rooms) {
        $roomById[$rm.id] = $rm
        foreach ($rr in $rm.rects) {
            $qrr = Query-WallGrid $wg $rr 0.005
            if ($qrr.AnySolid) {
                Add-Err "CHK13_ROOM_WALL_OVERLAP" $fid $rm.id ("Room clear rect [{0:N3}..{1:N3}]x[{2:N3}..{3:N3}] overlaps solid wall!" -f $rr.x1, $rr.x2, $rr.y1, $rr.y2)
            }
        }
    }

    $adj = @{}
    function Add-Edge($u, $v) {
        if (-not $adj.ContainsKey($u)) { $adj[$u] = New-Object System.Collections.Generic.HashSet[string] }
        if (-not $adj.ContainsKey($v)) { $adj[$v] = New-Object System.Collections.Generic.HashSet[string] }
        $null = $adj[$u].Add($v); $null = $adj[$v].Add($u)
    }

    foreach ($d in $fl.doors) {
        if ($null -eq $d.connects -or $d.connects.Count -lt 2) { continue }
        $rA = $d.connects[0]; $rB = $d.connects[1]
        # 6-point geometric probe across door opening (20%, 50%, 80% on both sides!)
        $probeOk = $true
        foreach ($frac in @(0.20, 0.50, 0.80)) {
            if ($d.orientation -eq "H") {
                $px = $d.x1 + ($d.x2 - $d.x1) * $frac
                $p1 = @($px, ($d.y1 - 0.30))
                $p2 = @($px, ($d.y2 + 0.30))
            } else {
                $py = $d.y1 + ($d.y2 - $d.y1) * $frac
                $p1 = @(($d.x1 - 0.30), $py)
                $p2 = @(($d.x2 + 0.30), $py)
            }
            $hitA1 = ($rA -eq "EXTERIOR") -or ($roomById.ContainsKey($rA) -and (Test-PointInRects $p1[0] $p1[1] $roomById[$rA].rects 0.02))
            $hitB2 = ($rB -eq "EXTERIOR") -or ($roomById.ContainsKey($rB) -and (Test-PointInRects $p2[0] $p2[1] $roomById[$rB].rects 0.02))
            $hitB1 = ($rB -eq "EXTERIOR") -or ($roomById.ContainsKey($rB) -and (Test-PointInRects $p1[0] $p1[1] $roomById[$rB].rects 0.02))
            $hitA2 = ($rA -eq "EXTERIOR") -or ($roomById.ContainsKey($rA) -and (Test-PointInRects $p2[0] $p2[1] $roomById[$rA].rects 0.02))
            if (-not (($hitA1 -and $hitB2) -or ($hitB1 -and $hitA2))) {
                $probeOk = $false
                Add-Err "CHK13_DOOR_PROBE_MISMATCH" $fid "$($d.id) ($($d.tag))" ("Door probe at {0:P0} fails to connect {1} <-> {2} (possible wall bisecting door or misaligned room)!" -f $frac, $rA, $rB)
                break
            }
        }
        if ($probeOk) { Add-Edge $rA $rB }
    }
    # Upper/lower floors are entered from the vertical core (stair/elevator/corridor rooms)
    if ($fid -ne $groundFloorId) {
        foreach ($rm in $fl.rooms) {
            if ($rm.id -match "STAIR|CORRIDOR|ELEV|CORE") { Add-Edge "VERTICAL_CORE" $rm.id }
        }
    }
    $startNode = if ($fid -eq $groundFloorId) { "EXTERIOR" } else { "VERTICAL_CORE" }
    $visited = New-Object System.Collections.Generic.HashSet[string]
    $qBfs = New-Object System.Collections.Generic.Queue[string]
    $null = $visited.Add($startNode); $qBfs.Enqueue($startNode)
    while ($qBfs.Count -gt 0) {
        $cur = $qBfs.Dequeue()
        if ($adj.ContainsKey($cur)) {
            foreach ($nb in $adj[$cur]) {
                if ($visited.Add($nb)) { $qBfs.Enqueue($nb) }
            }
        }
    }
    foreach ($rm in $fl.rooms) {
        if ($rm.requires_access -and (-not $visited.Contains($rm.id))) {
            Add-Err "CHK13_ROOM_UNREACHABLE" $fid $rm.id "Room cannot be reached via valid unobstructed doors!"
        }
    }

    # --------------------------------------------------------------------------
    # CHECK 14C & 14D (PER-FLOOR): ENVELOPE BOUNDS + EGRESS PATHS + WAREHOUSE EXIT SEPARATION
    # --------------------------------------------------------------------------
    foreach ($w in $fl.walls) {
        if (-not (Test-RectInsideAny $w $fl.allowed_envelope_rects 0.005)) {
            Add-Err "CHK14C_WALL_OUT_OF_BOUNDS" $fid $w.id ("Wall [{0:N3}..{1:N3}]x[{2:N3}..{3:N3}] violates plot/setback/overhang envelope!" -f $w.x1, $w.x2, $w.y1, $w.y2)
        }
    }
    foreach ($col in $fl.columns) {
        $cr = Get-ColRect $col 0.0
        if (-not (Test-RectInsideAny $cr $fl.allowed_envelope_rects 0.005)) {
            Add-Err "CHK14C_COL_OUT_OF_BOUNDS" $fid $col.id ("Column [{0:N3}..{1:N3}]x[{2:N3}..{3:N3}] violates plot/setback envelope!" -f $cr.x1, $cr.x2, $cr.y1, $cr.y2)
        }
    }
    foreach ($win in $fl.windows) {
        if ($win.roshan_depth_m -gt 0 -and ($win.y1 - $win.roshan_depth_m) -lt ([double]$spec.project.ff_max_overhang_y - 0.002)) {
            Add-Err "CHK14C_ROSHAN_OVERHANG" $fid $win.id ("Roshan projection Y={0:N3} exceeds legal 1.25m limit Y={1:N3}!" -f ($win.y1 - $win.roshan_depth_m), $spec.project.ff_max_overhang_y)
        }
    }
    foreach ($ep in $fl.egress_paths) {
        $len = 0.0
        for ($k = 0; $k -lt $ep.points.Count - 1; $k++) {
            $p1 = $ep.points[$k]; $p2 = $ep.points[$k + 1]
            $len += [Math]::Sqrt(([double]$p2[0] - [double]$p1[0]) * ([double]$p2[0] - [double]$p1[0]) + ([double]$p2[1] - [double]$p1[1]) * ([double]$p2[1] - [double]$p1[1]))
            foreach ($w in $fl.walls) {
                if (Test-SegmentIntersectsRect $p1[0] $p1[1] $p2[0] $p2[1] $w 0.005) {
                    Add-Err "CHK14D_EGRESS_HITS_WALL" $fid "$($ep.id) vs $($w.id)" ("Egress segment ({0:N2},{1:N2})->({2:N2},{3:N2}) cuts through solid wall!" -f $p1[0], $p1[1], $p2[0], $p2[1])
                }
            }
            foreach ($col in $fl.columns) {
                if (Test-SegmentIntersectsRect $p1[0] $p1[1] $p2[0] $p2[1] (Get-ColRect $col 0.0) 0.005) {
                    Add-Err "CHK14D_EGRESS_HITS_COL" $fid "$($ep.id) vs $($col.id)" "Egress path cuts through structural column!"
                }
            }
        }
        if ($len -gt [double]$ep.max_length_m) {
            Add-Err "CHK14D_EGRESS_TOO_LONG" $fid $ep.id ("Actual egress path {0:N2}m exceeds SBC max {1:N2}m!" -f $len, $ep.max_length_m)
        }
    }
    # Warehouse 1/2 diagonal exit remoteness check (ground floor)
    if ($fid -eq $groundFloorId) {
        $feDoors = @($fl.doors | Where-Object { $_.tag -match "^FE[12]$" })
        if ($feDoors.Count -eq 2) {
            $c1x = ($feDoors[0].x1 + $feDoors[0].x2) * 0.5; $c1y = ($feDoors[0].y1 + $feDoors[0].y2) * 0.5
            $c2x = ($feDoors[1].x1 + $feDoors[1].x2) * 0.5; $c2y = ($feDoors[1].y1 + $feDoors[1].y2) * 0.5
            $distFE = [Math]::Sqrt(($c2x - $c1x) * ($c2x - $c1x) + ($c2y - $c1y) * ($c2y - $c1y))
            $whEnv = @($fl.allowed_envelope_rects | Where-Object { $_.id -eq "GF_WAREHOUSE" })[0]
            if ($null -ne $whEnv) {
                $diag = [Math]::Sqrt(($whEnv.x2 - $whEnv.x1) * ($whEnv.x2 - $whEnv.x1) + ($whEnv.y2 - $whEnv.y1) * ($whEnv.y2 - $whEnv.y1))
                if ($distFE -lt ($diag * 0.5)) {
                    Add-Err "CHK14D_WH_EXIT_SEP" $fid "FE1 vs FE2" ("Warehouse exits {0:N2}m apart < 1/2 diagonal ({1:N2}m) SBC 1007.1.1!" -f $distFE, ($diag * 0.5))
                }
            }
        }
    }
}

# ==============================================================================
# CHECK 14A & 14B: CROSS-FLOOR VERTICAL ALIGNMENT (every lower <-> upper floor pair)
# ==============================================================================
# Order floors by ffl_m (stable insertion sort: PowerShell 5.1 has no Sort-Object -Stable).
# Floors without ffl_m keep their file order.
$orderedFloors = New-Object System.Collections.ArrayList
foreach ($f in @($spec.floors)) {
    $key = if (Test-IsNumber $f.ffl_m) { [double]$f.ffl_m } else { $null }
    $pos = $orderedFloors.Count
    if ($null -ne $key) {
        while ($pos -gt 0) {
            $prev = $orderedFloors[$pos - 1]
            $pk = if (Test-IsNumber $prev.ffl_m) { [double]$prev.ffl_m } else { $null }
            if ($null -ne $pk -and $pk -gt $key) { $pos-- } else { break }
        }
    }
    $orderedFloors.Insert($pos, $f)
}
for ($fi = 0; $fi -lt $orderedFloors.Count - 1; $fi++) {
    $gf = $orderedFloors[$fi]; $ff = $orderedFloors[$fi + 1]
    $pairLabel = "$($gf.id)<->$($ff.id)"
    $cTol = [double]$tol.col_align_m
    foreach ($fc in $ff.columns) {
        $matched = $false
        foreach ($gc in $gf.columns) {
            $d = [Math]::Sqrt(($fc.cx - $gc.cx) * ($fc.cx - $gc.cx) + ($fc.cy - $gc.cy) * ($fc.cy - $gc.cy))
            if ($d -le $cTol) { $matched = $true; break }
        }
        if (-not $matched) {
            Add-Err "CHK14A_COL_UNSTACKED" $pairLabel $fc.id ("Column ({0:N3},{1:N3}) on {2} has NO matching column on {3} below within {4:N2}m!" -f $fc.cx, $fc.cy, $ff.id, $gf.id, $cTol)
        }
    }
    foreach ($fsh in $ff.shafts) {
        $matched = $false
        foreach ($gsh in $gf.shafts) {
            if ($gsh.stack_id -eq $fsh.stack_id) {
                $dx = [Math]::Abs($fsh.x1 - $gsh.x1) + [Math]::Abs($fsh.x2 - $gsh.x2)
                $dy = [Math]::Abs($fsh.y1 - $gsh.y1) + [Math]::Abs($fsh.y2 - $gsh.y2)
                if ($dx -le 0.05 -and $dy -le 0.05) { $matched = $true; break }
            }
        }
        if (-not $matched) {
            Add-Err "CHK14B_SHAFT_UNSTACKED" $pairLabel $fsh.id ("MEP shaft on {0} does not stack directly over a matching shaft (same stack_id) on {1}!" -f $ff.id, $gf.id)
        }
    }
    if ($null -ne $gf.elevator -and $null -ne $ff.elevator) {
        $dx = [Math]::Abs($gf.elevator.shaft_clear.x1 - $ff.elevator.shaft_clear.x1) + [Math]::Abs($gf.elevator.shaft_clear.x2 - $ff.elevator.shaft_clear.x2)
        $dy = [Math]::Abs($gf.elevator.shaft_clear.y1 - $ff.elevator.shaft_clear.y1) + [Math]::Abs($gf.elevator.shaft_clear.y2 - $ff.elevator.shaft_clear.y2)
        if ($dx -gt 0.02 -or $dy -gt 0.02) {
            Add-Err "CHK14B_ELEV_UNSTACKED" $pairLabel "ELEVATOR" ("Elevator shafts on {0} and {1} are misaligned!" -f $gf.id, $ff.id)
        }
    }
}

# ==============================================================================
# CUSTOM PLUGIN VALIDATOR EXTENSIONS (CHK15+ AUTO-DISCOVERY)
# ==============================================================================
$resolvedExtDir = $ExtensionsDir
if ([string]::IsNullOrWhiteSpace($resolvedExtDir) -and $PSScriptRoot) {
    $candidateExtDir = Join-Path $PSScriptRoot "..\..\..\extensions\validators"
    if (Test-Path $candidateExtDir) {
        $resolvedExtDir = (Resolve-Path $candidateExtDir).Path
    }
}
if (-not [string]::IsNullOrWhiteSpace($resolvedExtDir) -and (Test-Path $resolvedExtDir)) {
    $extFiles = Get-ChildItem -Path $resolvedExtDir -Filter "*.ps1" -File | Where-Object { $_.Name -notlike "_*" } | Sort-Object Name
    foreach ($ef in $extFiles) {
        $null = $loadedExtensions.Add($ef.Name)
        try {
            . $ef.FullName
        } catch {
            Add-Err "EXT_VALIDATOR_RUNTIME_ERROR" "EXT" $ef.Name ("Custom validator extension failed: {0}" -f $_.Exception.Message)
        }
    }
}

# ==============================================================================
# SUMMARY & REPORT OUTPUT
# ==============================================================================
Complete-Validation
