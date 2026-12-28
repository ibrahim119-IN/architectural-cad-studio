# ==============================================================================
# Import-SchematicDxf.ps1 — Deterministic Rough Schematic DXF -> Stage 1.5 Intake
# Pure Windows PowerShell 5.1 & PowerShell 7+ | Zero External Dependencies
#
# Parses an architect's rough schematic ASCII .dxf (LINE, LWPOLYLINE, TEXT, MTEXT),
# auto-detects $INSUNITS (mm / cm / m), snaps coordinates to a clean grid, matches
# Arabic/English room labels to closed room zones, and writes:
#   1. schematic_intent.json  (Stage 1.5 locked_zones for architect confirmation)
#   2. plan_spec.draft.json   (Starter skeleton for Stage 2 specialists & Gate 0)
# ==============================================================================
param(
    [Parameter(Mandatory = $true)]
    [string]$DxfPath,

    [Parameter(Mandatory = $true)]
    [string]$OutDir,

    [string]$ProjectName = "Architectural Schematic Project",
    [string]$FloorId = "GF",
    [string]$Language = "en",
    [double]$SnapStepM = 0.05,
    [double]$DefaultWallThicknessM = 0.20,
    [switch]$KeepOrigin
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path $DxfPath)) { throw "DXF file not found: $DxfPath" }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

function Clean-DxfText([string]$Raw) {
    if ([string]::IsNullOrWhiteSpace($Raw)) { return "" }
    $s = $Raw -replace '\\P', ' '
    $s = $s -replace '\\[A-Za-z][^;]*;', ''
    $s = $s -replace '[{}]', ''
    return ($s -replace '\s+', ' ').Trim()
}

function Snap-Coord([double]$Val, [double]$Step) {
    if ($Step -le 0.0) { return [Math]::Round($Val, 3) }
    return [Math]::Round([Math]::Round($Val / $Step) * $Step, 3)
}

# Read ASCII DXF into (code, value) pairs
$lines = [IO.File]::ReadAllLines($DxfPath, [Text.Encoding]::UTF8)
if ($lines.Length -lt 10) { throw "DXF file appears empty or invalid: $DxfPath" }

$insUnits = 0
$inHeader = $false
$inEntities = $false
$curHeaderVar = ""

$rawLines = New-Object System.Collections.ArrayList
$rawPolys = New-Object System.Collections.ArrayList
$rawTexts = New-Object System.Collections.ArrayList

$curEnt = $null
function Flush-Entity {
    if ($null -eq $script:curEnt) { return }
    $e = $script:curEnt
    $script:curEnt = $null
    switch ($e.Type) {
        "LINE" {
            if ($e.HasP1 -and $e.HasP2) { $null = $script:rawLines.Add($e) }
        }
        "LWPOLYLINE" {
            if ($e.Points.Count -ge 2) { $null = $script:rawPolys.Add($e) }
        }
        "TEXT" {
            if (-not [string]::IsNullOrWhiteSpace($e.Text)) { $null = $script:rawTexts.Add($e) }
        }
        "MTEXT" {
            if (-not [string]::IsNullOrWhiteSpace($e.Text)) { $null = $script:rawTexts.Add($e) }
        }
    }
}

$i = 0
while ($i + 1 -lt $lines.Length) {
    $codeStr = $lines[$i].Trim()
    $valStr  = $lines[$i + 1].Trim()
    $i += 2

    $code = 0
    if (-not [int]::TryParse($codeStr, [ref]$code)) { continue }

    if ($code -eq 0 -and $valStr -eq "SECTION") {
        if ($i + 1 -lt $lines.Length -and $lines[$i].Trim() -eq "2") {
            $secName = $lines[$i + 1].Trim().ToUpperInvariant()
            $i += 2
            $inHeader   = ($secName -eq "HEADER")
            $inEntities = ($secName -eq "ENTITIES")
        }
        continue
    }
    if ($code -eq 0 -and $valStr -eq "ENDSEC") {
        Flush-Entity
        $inHeader = $false; $inEntities = $false
        continue
    }

    if ($inHeader) {
        if ($code -eq 9) { $curHeaderVar = $valStr.ToUpperInvariant() }
        elseif ($curHeaderVar -eq '$INSUNITS' -and $code -eq 70) {
            [void][int]::TryParse($valStr, [ref]$insUnits)
        }
        continue
    }

    if (-not $inEntities) { continue }

    if ($code -eq 0) {
        Flush-Entity
        $et = $valStr.ToUpperInvariant()
        if ($et -in @("LINE", "LWPOLYLINE", "TEXT", "MTEXT")) {
            $curEnt = [PSCustomObject]@{
                Type   = $et
                Layer  = "0"
                X1     = 0.0; Y1 = 0.0; X2 = 0.0; Y2 = 0.0
                HasP1  = $false; HasP2 = $false
                Closed = $false
                Points = (New-Object System.Collections.ArrayList)
                CurPx  = $null
                Text   = ""
            }
        }
        continue
    }

    if ($null -eq $curEnt) { continue }

    if ($code -eq 8) { $curEnt.Layer = $valStr; continue }

    switch ($curEnt.Type) {
        "LINE" {
            if     ($code -eq 10) { $curEnt.X1 = [double]::Parse($valStr, [Globalization.CultureInfo]::InvariantCulture); $curEnt.HasP1 = $true }
            elseif ($code -eq 20) { $curEnt.Y1 = [double]::Parse($valStr, [Globalization.CultureInfo]::InvariantCulture) }
            elseif ($code -eq 11) { $curEnt.X2 = [double]::Parse($valStr, [Globalization.CultureInfo]::InvariantCulture); $curEnt.HasP2 = $true }
            elseif ($code -eq 21) { $curEnt.Y2 = [double]::Parse($valStr, [Globalization.CultureInfo]::InvariantCulture) }
        }
        "LWPOLYLINE" {
            if ($code -eq 70) {
                $flag = 0
                if ([int]::TryParse($valStr, [ref]$flag)) { $curEnt.Closed = (($flag -band 1) -eq 1) }
            } elseif ($code -eq 10) {
                $curEnt.CurPx = [double]::Parse($valStr, [Globalization.CultureInfo]::InvariantCulture)
            } elseif ($code -eq 20 -and $null -ne $curEnt.CurPx) {
                $py = [double]::Parse($valStr, [Globalization.CultureInfo]::InvariantCulture)
                $null = $curEnt.Points.Add(@([double]$curEnt.CurPx, [double]$py))
                $curEnt.CurPx = $null
            }
        }
        { $_ -in @("TEXT", "MTEXT") } {
            if     ($code -eq 10) { $curEnt.X1 = [double]::Parse($valStr, [Globalization.CultureInfo]::InvariantCulture); $curEnt.HasP1 = $true }
            elseif ($code -eq 20) { $curEnt.Y1 = [double]::Parse($valStr, [Globalization.CultureInfo]::InvariantCulture) }
            elseif ($code -in @(1, 3)) { $curEnt.Text += $valStr }
        }
    }
}
Flush-Entity

# Collect raw coordinates to determine unit scale & origin
$allX = New-Object System.Collections.Generic.List[double]
$allY = New-Object System.Collections.Generic.List[double]
foreach ($l in $rawLines) { $allX.Add($l.X1); $allX.Add($l.X2); $allY.Add($l.Y1); $allY.Add($l.Y2) }
foreach ($p in $rawPolys) { foreach ($pt in $p.Points) { $allX.Add($pt[0]); $allY.Add($pt[1]) } }
foreach ($t in $rawTexts) { if ($t.HasP1) { $allX.Add($t.X1); $allY.Add($t.Y1) } }

if ($allX.Count -eq 0) { throw "No LINE, LWPOLYLINE, or TEXT geometry found in DXF: $DxfPath" }

$rawMinX = ($allX | Measure-Object -Minimum).Minimum
$rawMaxX = ($allX | Measure-Object -Maximum).Maximum
$rawMinY = ($allY | Measure-Object -Minimum).Minimum
$rawMaxY = ($allY | Measure-Object -Maximum).Maximum
$rawSpan = [Math]::Max($rawMaxX - $rawMinX, $rawMaxY - $rawMinY)

$scale = 1.0
$unitName = "m"
switch ($insUnits) {
    4 { $scale = 0.001; $unitName = "mm" }
    5 { $scale = 0.01;  $unitName = "cm" }
    6 { $scale = 1.0;   $unitName = "m" }
    default {
        if ($rawSpan -gt 3000.0)     { $scale = 0.001; $unitName = "mm (inferred)" }
        elseif ($rawSpan -gt 300.0)  { $scale = 0.01;  $unitName = "cm (inferred)" }
        else                         { $scale = 1.0;   $unitName = "m (inferred)" }
    }
}

$offX = if ($KeepOrigin) { 0.0 } else { $rawMinX }
$offY = if ($KeepOrigin) { 0.0 } else { $rawMinY }

function Tx([double]$v) { return Snap-Coord (($v - $offX) * $scale) $SnapStepM }
function Ty([double]$v) { return Snap-Coord (($v - $offY) * $scale) $SnapStepM }

$plotW = [Math]::Round(($rawMaxX - $rawMinX) * $scale, 2)
$plotH = [Math]::Round(($rawMaxY - $rawMinY) * $scale, 2)

# Normalize labels
$labels = New-Object System.Collections.ArrayList
foreach ($t in $rawTexts) {
    $clean = Clean-DxfText $t.Text
    if ([string]::IsNullOrWhiteSpace($clean)) { continue }
    $null = $labels.Add([PSCustomObject]@{
        text  = $clean
        x     = (Tx $t.X1)
        y     = (Ty $t.Y1)
        layer = $t.Layer
        used  = $false
    })
}

# Extract draft walls (from LINEs & open wall LWPOLYLINEs) and draft rooms (from closed LWPOLYLINEs)
$draftWalls = New-Object System.Collections.ArrayList
$draftRooms = New-Object System.Collections.ArrayList
$lockedZones = New-Object System.Collections.ArrayList
$wallIdx = 0
$roomIdx = 0

function Add-DraftWall([double]$ax, [double]$ay, [double]$bx, [double]$by, [string]$lay) {
    $dx = [Math]::Abs($bx - $ax); $dy = [Math]::Abs($by - $ay)
    if ([Math]::Max($dx, $dy) -lt 0.25) { return }
    $halfT = $DefaultWallThicknessM * 0.5
    $script:wallIdx++
    if ($dx -ge $dy) {
        $ym = ($ay + $by) * 0.5
        $null = $script:draftWalls.Add([PSCustomObject]@{
            id = ("{0}_W{1:D2}" -f $FloorId, $script:wallIdx)
            x1 = [Math]::Min($ax, $bx); y1 = [Math]::Round($ym - $halfT, 3)
            x2 = [Math]::Max($ax, $bx); y2 = [Math]::Round($ym + $halfT, 3)
            source_layer = $lay
        })
    } else {
        $xm = ($ax + $bx) * 0.5
        $null = $script:draftWalls.Add([PSCustomObject]@{
            id = ("{0}_W{1:D2}" -f $FloorId, $script:wallIdx)
            x1 = [Math]::Round($xm - $halfT, 3); y1 = [Math]::Min($ay, $by)
            x2 = [Math]::Round($xm + $halfT, 3); y2 = [Math]::Max($ay, $by)
            source_layer = $lay
        })
    }
}

foreach ($l in $rawLines) {
    if ($l.Layer -imatch 'GRID|DIM|ANNO|TEXT|FURN|HATCH') { continue }
    Add-DraftWall (Tx $l.X1) (Ty $l.Y1) (Tx $l.X2) (Ty $l.Y2) $l.Layer
}

foreach ($p in $rawPolys) {
    $pts = @($p.Points | ForEach-Object { ,@((Tx $_[0]), (Ty $_[1])) })
    $xs = @($pts | ForEach-Object { $_[0] })
    $ys = @($pts | ForEach-Object { $_[1] })
    $px1 = ($xs | Measure-Object -Minimum).Minimum
    $px2 = ($xs | Measure-Object -Maximum).Maximum
    $py1 = ($ys | Measure-Object -Minimum).Minimum
    $py2 = ($ys | Measure-Object -Maximum).Maximum
    $pw = $px2 - $px1; $ph = $py2 - $py1
    $area = $pw * $ph

    $isPlot = ($p.Layer -imatch 'PLOT|SITE|BNDY|BOUNDARY') -or ($pw -ge ($plotW * 0.94) -and $ph -ge ($plotH * 0.94) -and $rawPolys.Count -gt 1)
    if ($isPlot) { continue }

    $isClosedGeom = $p.Closed -or ($pts.Count -ge 4 -and [Math]::Abs($pts[0][0] - $pts[-1][0]) -lt 0.08 -and [Math]::Abs($pts[0][1] - $pts[-1][1]) -lt 0.08)
    $isRoomLayer  = ($p.Layer -imatch 'ROOM|SPACE|ZONE|AREA|PROG') -or ($isClosedGeom -and $pw -ge 1.0 -and $ph -ge 1.0 -and $area -ge 1.5 -and $p.Layer -notmatch 'COL|SHAFT|FURN|DOOR|WIN')

    if ($isRoomLayer -and $isClosedGeom) {
        $roomIdx++
        # Match nearest unused text label inside room bounding box
        $matchedText = ""
        foreach ($lb in $labels) {
            if ($lb.used) { continue }
            if ($lb.x -ge ($px1 - 0.15) -and $lb.x -le ($px2 + 0.15) -and $lb.y -ge ($py1 - 0.15) -and $lb.y -le ($py2 + 0.15)) {
                $matchedText = $lb.text
                $lb.used = $true
                break
            }
        }
        if ([string]::IsNullOrWhiteSpace($matchedText)) { $matchedText = ("ROOM_{0:D2}" -f $roomIdx) }
        $hasAr = ($matchedText -match '[\u0600-\u06FF]')
        $rid = ("{0}_R{1:D2}" -f $FloorId, $roomIdx)
        $rObj = [PSCustomObject]@{
            id    = $rid
            name  = $matchedText
            rects = @([PSCustomObject]@{ x1 = $px1; y1 = $py1; x2 = $px2; y2 = $py2 })
        }
        if ($hasAr) { $rObj | Add-Member -NotePropertyName "name_ar" -NotePropertyValue $matchedText }
        $null = $draftRooms.Add($rObj)
        $null = $lockedZones.Add([PSCustomObject]@{
            id            = $rid
            floor         = $FloorId
            name          = $matchedText
            position_note = ("Imported from DXF layer '{0}' ({1:N2}m x {2:N2}m = {3:N1} m2)" -f $p.Layer, $pw, $ph, $area)
            approx_rect_m = [PSCustomObject]@{ x1 = $px1; y1 = $py1; x2 = $px2; y2 = $py2 }
        })
    } else {
        # Treat polyline segments as rough schematic walls
        for ($k = 0; $k -lt $pts.Count - 1; $k++) {
            Add-DraftWall $pts[$k][0] $pts[$k][1] $pts[$k + 1][0] $pts[$k + 1][1] $p.Layer
        }
        if ($p.Closed -and $pts.Count -ge 3) {
            Add-DraftWall $pts[-1][0] $pts[-1][1] $pts[0][0] $pts[0][1] $p.Layer
        }
    }
}

$intentObj = [PSCustomObject]@{
    schema_version            = "schematic-intent/1"
    source_type               = "dxf_schematic"
    source_file               = (Split-Path -Leaf $DxfPath)
    detected_units            = $unitName
    language                  = $Language
    architect_override_policy = "preserve_unless_code_violation"
    confirmed_by_architect    = $false
    plot_summary              = [PSCustomObject]@{
        width_m  = $plotW
        depth_m  = $plotH
        note     = "Confirm street side, setbacks, and North orientation from legal survey."
    }
    locked_zones              = $lockedZones.ToArray()
    flexible_zones            = @()
    unmatched_labels          = @($labels | Where-Object { -not $_.used } | ForEach-Object { [PSCustomObject]@{ text = $_.text; x = $_.x; y = $_.y; layer = $_.layer } })
}

$draftSpec = [PSCustomObject]@{
    _status = "STAGE_1_5_DRAFT_NEEDS_STAGE2_ENGINEERING"
    project = [PSCustomObject]@{
        name        = $ProjectName
        language    = $Language
        plot_bounds = [PSCustomObject]@{ x1 = 0.0; y1 = 0.0; x2 = $plotW; y2 = $plotH }
        tolerances  = [PSCustomObject]@{
            wall_overlap_eps_m = 0.002
            door_wall_tol_m    = 0.03
            min_door_nib_m     = 0.10
            fixture_clear_m    = 0.01
            ada_circle_r_m     = 0.75
            col_align_m        = 0.06
        }
    }
    floors = @(
        [PSCustomObject]@{
            id                     = $FloorId
            ffl_m                  = 0.30
            floor_to_floor_h_m     = 3.80
            allowed_envelope_rects = @([PSCustomObject]@{ id = "${FloorId}_ENV"; x1 = 0.0; y1 = 0.0; x2 = $plotW; y2 = $plotH })
            walls                  = $draftWalls.ToArray()
            columns                = @()
            doors                  = @()
            windows                = @()
            shafts                 = @()
            fixtures               = @()
            rooms                  = $draftRooms.ToArray()
            corridors              = @()
            egress_paths           = @()
        }
    )
}

$intentPath = Join-Path $OutDir "schematic_intent.json"
$draftPath  = Join-Path $OutDir "plan_spec.draft.json"
$intentObj | ConvertTo-Json -Depth 10 | Set-Content -Path $intentPath -Encoding UTF8
$draftSpec | ConvertTo-Json -Depth 10 | Set-Content -Path $draftPath -Encoding UTF8

Write-Output ("SCHEMATIC DXF IMPORT COMPLETE | Units={0} | Plot={1:N2}x{2:N2}m | Rooms={3} | DraftWalls={4} | Labels={5}" -f $unitName, $plotW, $plotH, $draftRooms.Count, $draftWalls.Count, $labels.Count)
Write-Output ("  Intent -> {0}" -f $intentPath)
Write-Output ("  Draft  -> {0}" -f $draftPath)
