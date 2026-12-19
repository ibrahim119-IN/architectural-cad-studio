# ==============================================================================
# Render-ArchPlan.ps1 — Universal Data-Driven AutoCAD Architectural Plan Engine
# Reads ANY Gate-0-validated plan_spec.json and renders ALL floors, grids,
# dimensions, site utilities/parking, auto-synced schedules + 1:10 details,
# elevation, true-cut section, and 4 study graphs into clean AutoCAD DWG(s)
# + outputs sheet_manifest.json for Export-SheetPackage.ps1.
#
# Requires: Windows PowerShell 5.1 + AutoCAD COM (use powershell.exe, not pwsh 7)
# ==============================================================================
param(
    [Parameter(Mandatory = $true)]
    [string]$SpecPath,

    [Parameter(Mandatory = $true)]
    [string]$OutDir,

    [string]$DocName = "",
    [string]$CompanionDocName = "",
    [double]$SectionX = -9999.0,
    [switch]$SkipGate0,
    [switch]$IncludeCompanionSheets
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path $SpecPath)) { throw "SpecPath not found: $SpecPath" }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

# ------------------------------------------------------------------------------
# GATE 0: HARD-BLOCKING MATHEMATICAL VALIDATION (NEVER DRAFT AN UNVALIDATED SPEC)
# ------------------------------------------------------------------------------
if (-not $SkipGate0) {
    $valScript = Join-Path $PSScriptRoot "Validate-ArchPlan.ps1"
    $repPath   = Join-Path $OutDir "validation_report.json"
    Write-Output "[RENDER] Running blocking Gate 0 validator..."
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $valScript -SpecPath $SpecPath -ReportPath $repPath
    $valCode = $LASTEXITCODE
    $ErrorActionPreference = $prevPref
    if ($valCode -ne 0) {
        throw "GATE 0 FAILED (exit $valCode). Fix every error in $repPath before drafting CAD."
    }
}

$spec = Get-Content -Raw -Encoding UTF8 $SpecPath | ConvertFrom-Json
$projName = if ($null -ne $spec.project -and $null -ne $spec.project.PSObject.Properties['name'] -and -not [string]::IsNullOrWhiteSpace([string]$spec.project.name)) {
    [string]$spec.project.name
} else { "ARCHITECTURAL DESIGN PACKAGE" }
$optCode = if ($null -ne $spec.PSObject.Properties['option_code'] -and -not [string]::IsNullOrWhiteSpace([string]$spec.option_code)) {
    [string]$spec.option_code
} else { "A" }
$safeSlug = ($projName -replace '[^A-Za-z0-9]+', '_').Trim('_')
if ([string]::IsNullOrWhiteSpace($safeSlug)) { $safeSlug = "Project" }

if ([string]::IsNullOrWhiteSpace($DocName))          { $DocName = "${safeSlug}_Proposal_${optCode}_Plans.dwg" }
if ([string]::IsNullOrWhiteSpace($CompanionDocName)) { $CompanionDocName = "${safeSlug}_Proposal_${optCode}_Elev_Sect_Graphs.dwg" }

# Dot-source bundled CAD libraries + any active extension block packs
. (Join-Path $PSScriptRoot "cad_helpers.ps1")
. (Join-Path $PSScriptRoot "cad_walls_blocks.ps1")
. (Join-Path $PSScriptRoot "cad_arch_primitives.ps1")
. (Join-Path $PSScriptRoot "cad_elev_sect.ps1")
. (Join-Path $PSScriptRoot "cad_graphs.ps1")
Get-ArchBlockExtensionPaths | ForEach-Object { . $_ }

$siteObj = if ($null -ne $spec.PSObject.Properties['site'] -and $null -ne $spec.site) { $spec.site } elseif ($null -ne $spec.PSObject.Properties['_site'] -and $null -ne $spec._site) { $spec._site } else { $null }
$streetSide = Get-SpecStreetSide -Spec $spec

# Determine coordinated Section A-A cut line coordinate across plans & section!
$resolvedSectionCoord = $SectionX
if ($resolvedSectionCoord -lt -9000.0) {
    if ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['section_AA_x'] -and $null -ne $siteObj.section_AA_x) {
        $resolvedSectionCoord = [double]$siteObj.section_AA_x
    } elseif ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['section_AA_y'] -and $null -ne $siteObj.section_AA_y) {
        $resolvedSectionCoord = [double]$siteObj.section_AA_y
    }
}

# ------------------------------------------------------------------------------
# HELPER: Safe non-overlapping tag badge placer (uses spec tag_pos or smart auto-pos)
# ------------------------------------------------------------------------------
function Place-OpeningTagBadge {
    param($MS, [double]$ox, [double]$oy, $Opening, [string]$Kind, [System.Collections.ArrayList]$PlacedBadges)
    $tag = [string]$Opening.tag
    if ([string]::IsNullOrWhiteSpace($tag)) { return }

    $bx = 0.0; $by = 0.0; $br = 0.24
    if ($null -ne $Opening.PSObject.Properties['tag_pos'] -and $null -ne $Opening.tag_pos) {
        $bx = $ox + [double]$Opening.tag_pos.x
        $by = $oy + [double]$Opening.tag_pos.y
        if ($null -ne $Opening.tag_pos.PSObject.Properties['r'] -and [double]$Opening.tag_pos.r -gt 0.08) {
            $br = [double]$Opening.tag_pos.r
        }
    } else {
        $x1 = $ox + [double]$Opening.x1; $y1 = $oy + [double]$Opening.y1
        $x2 = $ox + [double]$Opening.x2; $y2 = $oy + [double]$Opening.y2
        $ori = [string]$Opening.orientation
        if ($ori -eq "V") {
            $by = ($y1 + $y2) * 0.5
            $sw = if ($null -ne $Opening.PSObject.Properties['swing']) { [string]$Opening.swing } else { "" }
            $bx = if ($sw -eq "LEFT") { $x2 + 0.44 } elseif ($sw -eq "RIGHT") { $x1 - 0.44 } else { $x2 + 0.42 }
        } else {
            $bx = ($x1 + $x2) * 0.5
            $sw = if ($null -ne $Opening.PSObject.Properties['swing']) { [string]$Opening.swing } else { "" }
            $by = if ($sw -eq "UP") { $y1 - 0.44 } elseif ($sw -eq "DOWN") { $y2 + 0.44 } else { $y1 - 0.42 }
        }
        # De-conflict auto-placed badges if within 0.56m of an already-placed badge
        $offsets = @(@(0.0,0.0), @(0.0,0.58), @(0.0,-0.58), @(0.58,0.0), @(-0.58,0.0), @(0.58,0.58), @(-0.58,-0.58))
        foreach ($off in $offsets) {
            $cx = $bx + [double]$off[0]; $cy = $by + [double]$off[1]
            $clash = $false
            foreach ($pb in $PlacedBadges) {
                $dist = [Math]::Sqrt([Math]::Pow($cx - $pb.x, 2) + [Math]::Pow($cy - $pb.y, 2))
                if ($dist -lt ($br + $pb.r + 0.08)) { $clash = $true; break }
            }
            if (-not $clash) { $bx = $cx; $by = $cy; break }
        }
    }
    Add-TagBadge $MS $bx $by $tag $br
    $null = $PlacedBadges.Add([PSCustomObject]@{ x = $bx; y = $by; r = $br })
}

# ------------------------------------------------------------------------------
# HELPER: Render one complete floor from plan_spec.json at offset ($ox, $oy)
# ------------------------------------------------------------------------------
function Render-SpecFloor {
    param($MS, $Doc, $Spec, $Floor, [double]$ox, [double]$oy, [bool]$IsGround, [bool]$HasProBlocks, $SiteObj, [string]$StreetSide, [double]$SectionCoord)

    $fid = [string]$Floor.id
    $bnd = Get-SpecFloorBounds -Floor $Floor -Project $Spec.project -Pad 0.0
    $placedBadges = New-Object System.Collections.ArrayList

    # 1. Plot boundary, mandatory front setback & street strip (on ground floor)
    if ($IsGround -and $null -ne $Spec.project.PSObject.Properties['plot_bounds'] -and $null -ne $Spec.project.plot_bounds) {
        $pb = $Spec.project.plot_bounds
        $px1 = $ox + [double]$pb.x1; $py1 = $oy + [double]$pb.y1
        $px2 = $ox + [double]$pb.x2; $py2 = $oy + [double]$pb.y2
        Add-Rect $MS $px1 $py1 $px2 $py2 "A-SITE-BNDY" 0.05 0.6 | Out-Null

        if ($null -ne $Spec.project.PSObject.Properties['front_setback_y'] -and [double]$Spec.project.front_setback_y -gt ([double]$pb.y1 + 0.1)) {
            $sy = [double]$Spec.project.front_setback_y
            Add-Line $MS $px1 ($oy + $sy) $px2 ($oy + $sy) "A-SITE-SETB" 0.6 | Out-Null
            Add-Label $MS (($px1 + $px2) * 0.5) ($oy + $sy - 0.24) ("MANDATORY FRONT SETBACK ({0:N2}m)" -f ($sy - [double]$pb.y1)) 0.18 ($px2 - $px1 - 2.0) "A-SITE-SETB" "ARCH_BOLD" 5 | Out-Null
        } elseif ($null -ne $Spec.project.PSObject.Properties['front_setback_x'] -and [double]$Spec.project.front_setback_x -gt ([double]$pb.x1 + 0.1)) {
            $sx = [double]$Spec.project.front_setback_x
            Add-Line $MS ($ox + $sx) $py1 ($ox + $sx) $py2 "A-SITE-SETB" 0.6 | Out-Null
        }

        # Street label outside main frontage
        $stW = if ($null -ne $SiteObj -and $null -ne $SiteObj.PSObject.Properties['street_width_m'] -and $null -ne $SiteObj.street_width_m) { [double]$SiteObj.street_width_m } else { 0.0 }
        if ($stW -gt 0.0) {
            $stTxt = ("MAIN COMMERCIAL STREET (WIDTH = {0:N1}m)" -f $stW)
            if ($StreetSide -eq "S") {
                Add-Line $MS ($px1 - 1.5) ($py1 - 1.2) ($px2 + 1.5) ($py1 - 1.2) "A-SITE-ROAD" | Out-Null
                Add-Label $MS (($px1 + $px2) * 0.5) ($py1 - 0.65) $stTxt 0.28 ($px2 - $px1) "A-SITE-ROAD" "ARCH_BOLD" 5 | Out-Null
            } elseif ($StreetSide -eq "W") {
                Add-Line $MS ($px1 - 1.2) ($py1 - 1.5) ($px1 - 1.2) ($py2 + 1.5) "A-SITE-ROAD" | Out-Null
                Add-Label $MS ($px1 - 0.65) (($py1 + $py2) * 0.5) $stTxt 0.28 ($py2 - $py1) "A-SITE-ROAD" "ARCH_BOLD" 5 90.0 | Out-Null
            }
        }
    }

    # 2. Seamless merged walls (Emit-MergedWalls -> crisp black outer boundary + solid gray poché fill!)
    $wc = New-WallCollector
    foreach ($w in @($Floor.walls)) {
        if ($null -eq $w) { continue }
        Add-WallSeg $wc ($ox + [double]$w.x1) ($oy + [double]$w.y1) ($ox + [double]$w.x2) ($oy + [double]$w.y2)
    }
    Emit-MergedWalls $MS $wc "A-WALL" "A-WALL-PATT" | Out-Null

    # 3. Structural columns (flush solid dark hatch)
    foreach ($col in @($Floor.columns)) {
        if ($null -eq $col) { continue }
        Add-Column $MS ($ox + [double]$col.cx) ($oy + [double]$col.cy) ([double]$col.w) ([double]$col.d)
    }

    # 4. MEP Shafts (hatched cross box + compact centered label)
    foreach ($sh in @($Floor.shafts)) {
        if ($null -eq $sh) { continue }
        $sx1 = $ox + [double]$sh.x1; $sy1 = $oy + [double]$sh.y1
        $sx2 = $ox + [double]$sh.x2; $sy2 = $oy + [double]$sh.y2
        Add-Rect $MS $sx1 $sy1 $sx2 $sy2 "A-SANR" | Out-Null
        Add-Line $MS $sx1 $sy1 $sx2 $sy2 "A-FURN" | Out-Null
        Add-Line $MS $sx1 $sy2 $sx2 $sy1 "A-FURN" | Out-Null
        $sw = $sx2 - $sx1; $shh = $sy2 - $sy1
        $sLbl = if ($null -ne $sh.PSObject.Properties['stack_id'] -and -not [string]::IsNullOrWhiteSpace([string]$sh.stack_id)) { [string]$sh.stack_id } else { "MEP" }
        $th = [Math]::Max(0.09, [Math]::Min(0.13, [Math]::Min($sw, $shh) * 0.28))
        Add-Label $MS (($sx1 + $sx2) * 0.5) (($sy1 + $sy2) * 0.5) $sLbl $th ([Math]::Max(0.4, $sw - 0.05)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    }

    # 5. Doors (both H & V single/double/sliding/gate/portal + auto tag badges!)
    foreach ($d in @($Floor.doors)) {
        if ($null -eq $d) { continue }
        $x1 = $ox + [double]$d.x1; $y1 = $oy + [double]$d.y1
        $x2 = $ox + [double]$d.x2; $y2 = $oy + [double]$d.y2
        $tp = [string]$d.type
        $ori = [string]$d.orientation
        $showTh = if ($null -ne $d.PSObject.Properties['show_threshold']) { [bool]$d.show_threshold } else { $false }
        if ($tp -eq "portal") {
            if ($ori -eq "V") {
                Add-HatchRect $MS $x1 $y1 $x2 ($y1 + 0.04) "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
                Add-HatchRect $MS $x1 ($y2 - 0.04) $x2 $y2 "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
                Add-Line $MS $x1 $y1 $x1 $y2 "A-SITE-SETB" 0.5 | Out-Null
                Add-Line $MS $x2 $y1 $x2 $y2 "A-SITE-SETB" 0.5 | Out-Null
            } else {
                Add-HatchRect $MS $x1 $y1 ($x1 + 0.04) $y2 "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
                Add-HatchRect $MS ($x2 - 0.04) $y1 $x2 $y2 "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
                Add-Line $MS $x1 $y1 $x2 $y1 "A-SITE-SETB" 0.5 | Out-Null
                Add-Line $MS $x1 $y2 $x2 $y2 "A-SITE-SETB" 0.5 | Out-Null
            }
        } elseif ($tp -eq "sliding" -or $tp -eq "gate") {
            if ($ori -eq "V") {
                $xm = ($x1 + $x2) * 0.5
                Add-Rect $MS ($xm - 0.04) $y1 ($xm + 0.04) $y2 "A-DOOR" 0.02 | Out-Null
                Add-Line $MS $x1 $y1 $x1 $y2 "A-FURN" | Out-Null
                Add-Line $MS $x2 $y1 $x2 $y2 "A-FURN" | Out-Null
            } else {
                $ym = ($y1 + $y2) * 0.5
                Add-Rect $MS $x1 ($ym - 0.04) $x2 ($ym + 0.04) "A-DOOR" 0.02 | Out-Null
                Add-Line $MS $x1 $y1 $x2 $y1 "A-FURN" | Out-Null
                Add-Line $MS $x1 $y2 $x2 $y2 "A-FURN" | Out-Null
            }
        } elseif ($tp -eq "double") {
            if ($ori -eq "V") {
                Add-ArchDoubleDoorV $MS $x1 $x2 $y1 $y2 ([string]$d.swing) $showTh ""
            } else {
                Add-ArchDoubleDoorH $MS $x1 $x2 $y1 $y2 ([string]$d.swing) $showTh ""
            }
        } elseif ($ori -eq "H") {
            Add-ArchDoorH $MS $x1 $x2 $y1 $y2 ([string]$d.hinge) ([string]$d.swing) $showTh ""
        } else {
            Add-ArchDoorV $MS $x1 $x2 $y1 $y2 ([string]$d.hinge) ([string]$d.swing) $showTh ""
        }
        Place-OpeningTagBadge -MS $MS -ox $ox -oy $oy -Opening $d -Kind "door" -PlacedBadges $placedBadges
    }

    # 6. Windows, Roshan Bays & Rolling Shutters (both H & V + auto tag badges!)
    foreach ($win in @($Floor.windows)) {
        if ($null -eq $win) { continue }
        $x1 = $ox + [double]$win.x1; $y1 = $oy + [double]$win.y1
        $x2 = $ox + [double]$win.x2; $y2 = $oy + [double]$win.y2
        $rd = if ($null -ne $win.PSObject.Properties['roshan_depth_m']) { [double]$win.roshan_depth_m } else { 0.0 }
        if ([string]$win.orientation -eq "H") {
            Add-ArchWindowH $MS $x1 $x2 $y1 $y2
            if ($rd -gt 0.0) {
                $ry1 = if ($StreetSide -eq "N") { $y2 } else { $y1 - $rd }
                $ry2 = if ($StreetSide -eq "N") { $y2 + $rd } else { $y1 }
                Add-Rect $MS $x1 $ry1 $x2 $ry2 "A-ELEV-ROSH" | Out-Null
                for ($rx = $x1 + 0.35; $rx -lt ($x2 - 0.15); $rx += 0.35) {
                    Add-Line $MS $rx $ry1 $rx $ry2 "A-ELEV-ROSH" | Out-Null
                }
            }
        } else {
            Add-ArchWindowV $MS $x1 $x2 $y1 $y2
            if ($rd -gt 0.0) {
                $rx1 = if ($StreetSide -eq "E") { $x2 } else { $x1 - $rd }
                $rx2 = if ($StreetSide -eq "E") { $x2 + $rd } else { $x1 }
                Add-Rect $MS $rx1 $y1 $rx2 $y2 "A-ELEV-ROSH" | Out-Null
                for ($ry = $y1 + 0.35; $ry -lt ($y2 - 0.15); $ry += 0.35) {
                    Add-Line $MS $rx1 $ry $rx2 $ry "A-ELEV-ROSH" | Out-Null
                }
            }
        }
        Place-OpeningTagBadge -MS $MS -ox $ox -oy $oy -Opening $win -Kind "window" -PlacedBadges $placedBadges
    }
    foreach ($rs in @($Floor.rolling_shutters)) {
        if ($null -eq $rs) { continue }
        $x1 = $ox + [double]$rs.x1; $y1 = $oy + [double]$rs.y1
        $x2 = $ox + [double]$rs.x2; $y2 = $oy + [double]$rs.y2
        if ([string]$rs.orientation -eq "V") {
            Add-RollingShutterV $MS $x1 $x2 $y1 $y2
        } else {
            Add-RollingShutterH $MS $x1 $x2 $y1 $y2
        }
        Place-OpeningTagBadge -MS $MS -ox $ox -oy $oy -Opening $rs -Kind "shutter" -PlacedBadges $placedBadges
    }

    # 7. Elevator (cab, counterweight, label)
    if ($null -ne $Floor.PSObject.Properties['elevator'] -and $null -ne $Floor.elevator) {
        $el = $Floor.elevator
        $c = $el.cab
        $cx1 = $ox + [double]$c.x1; $cy1 = $oy + [double]$c.y1; $cx2 = $ox + [double]$c.x2; $cy2 = $oy + [double]$c.y2
        Add-Rect $MS $cx1 $cy1 $cx2 $cy2 "A-STAIR" | Out-Null
        Add-Rect $MS ($cx1 + 0.05) ($cy1 + 0.05) ($cx2 - 0.05) ($cy2 - 0.05) "A-FURN" | Out-Null
        Add-Line $MS ($cx1 + 0.05) ($cy1 + 0.05) ($cx2 - 0.05) ($cy2 - 0.05) "A-FURN" | Out-Null
        Add-Line $MS ($cx1 + 0.05) ($cy2 - 0.05) ($cx2 - 0.05) ($cy1 + 0.05) "A-FURN" | Out-Null
        if ($null -ne $el.counterweight) {
            $cw = $el.counterweight
            Add-HatchRect $MS ($ox + [double]$cw.x1) ($oy + [double]$cw.y1) ($ox + [double]$cw.x2) ($oy + [double]$cw.y2) "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
            Add-Rect      $MS ($ox + [double]$cw.x1) ($oy + [double]$cw.y1) ($ox + [double]$cw.x2) ($oy + [double]$cw.y2) "A-STAIR" | Out-Null
        }
        Add-Label $MS (($cx1 + $cx2) * 0.5) (($cy1 + $cy2) * 0.5) ("ADA ELEV\P{0:N2}x{1:N2}" -f ($cx2 - $cx1), ($cy2 - $cy1)) 0.13 ([Math]::Max(0.8, $cx2 - $cx1 - 0.1)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    }

    # 8. Stairs (supports BOTH Y-running and X-running flights, arrowheads, 45-deg cut line, clean landing label!)
    $stairBoxes = New-Object System.Collections.ArrayList
    foreach ($st in @($Floor.stairs)) {
        if ($null -eq $st -or $null -eq $st.flights -or @($st.flights).Count -eq 0) { continue }
        if ($null -ne $st.enclosure_clear) { $null = $stairBoxes.Add($st.enclosure_clear) }
        $f0 = $st.flights[0]
        $tread = if ($null -ne $f0.PSObject.Properties['tread_m'] -and [double]$f0.tread_m -gt 0.1) { [double]$f0.tread_m } else { 0.28 }
        $fIdx = 0
        foreach ($flt in @($st.flights)) {
            $fx1 = $ox + [double]$flt.x1; $fy1 = $oy + [double]$flt.y1
            $fx2 = $ox + [double]$flt.x2; $fy2 = $oy + [double]$flt.y2
            $isHorizRun = (($fx2 - $fx1) -gt ($fy2 - $fy1))
            if ($isHorizRun) {
                $nT = [Math]::Max(1, [int][Math]::Round(($fx2 - $fx1) / $tread))
                for ($ti = 0; $ti -le $nT; $ti++) {
                    $tx = $fx1 + $ti * (($fx2 - $fx1) / [double]$nT)
                    Add-Line $MS $tx $fy1 $tx $fy2 "A-STAIR" | Out-Null
                }
                $my = ($fy1 + $fy2) * 0.5
                if ($fIdx -eq 0) { Add-ArrowLine $MS $fx1 $my $fx2 $my "A-STAIR" 0.22 }
                else             { Add-ArrowLine $MS $fx2 $my $fx1 $my "A-STAIR" 0.22 }
            } else {
                $nT = [Math]::Max(1, [int][Math]::Round(($fy2 - $fy1) / $tread))
                for ($ti = 0; $ti -le $nT; $ti++) {
                    $ty = $fy1 + $ti * (($fy2 - $fy1) / [double]$nT)
                    Add-Line $MS $fx1 $ty $fx2 $ty "A-STAIR" | Out-Null
                }
                $mx = ($fx1 + $fx2) * 0.5
                if ($fIdx -eq 0) { Add-ArrowLine $MS $mx $fy1 $mx $fy2 "A-STAIR" 0.22 }
                else             { Add-ArrowLine $MS $mx $fy2 $mx $fy1 "A-STAIR" 0.22 }
            }
            $fIdx++
        }
        # 45-deg architectural cut break line on first flight of ground floor
        if ($IsGround) {
            $fx1 = $ox + [double]$f0.x1; $fy1 = $oy + [double]$f0.y1
            $fx2 = $ox + [double]$f0.x2; $fy2 = $oy + [double]$f0.y2
            if (($fx2 - $fx1) -gt ($fy2 - $fy1)) {
                $cx1 = $fx1 + 0.55 * ($fx2 - $fx1)
                Add-Line $MS $cx1 ($fy1 - 0.05) ($cx1 + 0.35) ($fy2 + 0.05) "A-ANNO-TEXT" | Out-Null
                Add-Line $MS ($cx1 + 0.12) ($fy1 - 0.05) ($cx1 + 0.47) ($fy2 + 0.05) "A-ANNO-TEXT" | Out-Null
            } else {
                $cy1 = $fy1 + 0.55 * ($fy2 - $fy1)
                Add-Line $MS ($fx1 - 0.05) $cy1 ($fx2 + 0.05) ($cy1 + 0.35) "A-ANNO-TEXT" | Out-Null
                Add-Line $MS ($fx1 - 0.05) ($cy1 + 0.12) ($fx2 + 0.05) ($cy1 + 0.47) "A-ANNO-TEXT" | Out-Null
            }
        }
        $ec = $st.enclosure_clear
        if ($null -ne $ec) {
            # Place unified stair label cleanly in the upper landing zone (NEVER overlapped by room tag!)
            $lblSt = if ($IsGround) { "FIRE STAIR\PUP ($($st.total_risers)R)" } else { "FIRE STAIR\PDN / UP ($($st.total_risers)R)" }
            $ecCx = $ox + ([double]$ec.x1 + [double]$ec.x2) * 0.5
            $ecTop = $oy + [double]$ec.y2
            $fltTop = $oy + (($st.flights | Measure-Object -Property y2 -Maximum).Maximum)
            $landMidY = if (($ecTop - $fltTop) -ge 0.65) { ($fltTop + $ecTop) * 0.5 } else { $ecTop - 0.45 }
            Add-Label $MS $ecCx $landMidY $lblSt 0.15 ([Math]::Max(1.4, [double]$ec.x2 - [double]$ec.x1 - 0.15)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
        }
    }

    # 9. Ramps (1:12 slope arrow + handrails)
    foreach ($rmp in @($Floor.ramps)) {
        if ($null -eq $rmp) { continue }
        $rx1 = $ox + [double]$rmp.x1; $ry1 = $oy + [double]$rmp.y1
        $rx2 = $ox + [double]$rmp.x2; $ry2 = $oy + [double]$rmp.y2
        Add-Rect $MS $rx1 $ry1 $rx2 $ry2 "A-STAIR" | Out-Null
        if ([string]$rmp.run_axis -eq "X") {
            Add-ArrowLine $MS ($rx1 + 0.25) (($ry1 + $ry2) * 0.5) ($rx2 - 0.25) (($ry1 + $ry2) * 0.5) "A-STAIR" 0.22
        } else {
            Add-ArrowLine $MS (($rx1 + $rx2) * 0.5) ($ry1 + 0.25) (($rx1 + $rx2) * 0.5) ($ry2 - 0.25) "A-STAIR" 0.22
        }
        Add-Label $MS (($rx1 + $rx2) * 0.5) (($ry1 + $ry2) * 0.5 + 0.28) "RAMP 1:12" 0.15 ([Math]::Max(1.1, $rx2 - $rx1)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    }

    # 10. Fixtures (AutoCAD DesignCenter blocks when available, clean fallback otherwise!), Grab Bars & ADA Turning Circles
    foreach ($fx in @($Floor.fixtures)) {
        if ($null -eq $fx -or $null -eq $fx.body_rect) { continue }
        $br = $fx.body_rect
        $bx1 = $ox + [double]$br.x1; $by1 = $oy + [double]$br.y1
        $bx2 = $ox + [double]$br.x2; $by2 = $oy + [double]$br.y2
        $knd = ([string]$fx.kind).ToLower()
        $wFace = if ($null -ne $fx.PSObject.Properties['wall_face'] -and -not [string]::IsNullOrWhiteSpace([string]$fx.wall_face)) { ([string]$fx.wall_face).ToUpper() } else { "TOP" }
        if ($knd -eq "toilet") {
            $cx = ($bx1 + $bx2) * 0.5; $cy = ($by1 + $by2) * 0.5
            if ($HasProBlocks) {
                $wallX = switch ($wFace) { "LEFT" { $bx1 } "RIGHT" { $bx2 } default { $cx } }
                $wallY = switch ($wFace) { "TOP" { $by2 } "BOT" { $by1 } default { $cy } }
                Place-WallMountedToilet $MS $wallX $wallY $wFace $false
            } else {
                $face = switch ($wFace) { "TOP" { "DOWN" } "BOT" { "UP" } "LEFT" { "RIGHT" } "RIGHT" { "LEFT" } default { "DOWN" } }
                Add-SanitaryWC $MS $cx $cy $face $false
            }
        } elseif ($knd -eq "vanity" -or $knd -eq "basin") {
            if ($HasProBlocks -and ($wFace -eq "TOP" -or $wFace -eq "LEFT" -or $wFace -eq "RIGHT")) {
                $spanV = if ($wFace -eq "TOP" -or $wFace -eq "BOT") { $bx2 - $bx1 } else { $by2 - $by1 }
                $bCnt = if ($spanV -ge 1.35) { 2 } else { 1 }
                Place-VanityWithBasin $MS $bx1 $by1 $bx2 $by2 $wFace $bCnt
            } else {
                Add-Rect $MS $bx1 $by1 $bx2 $by2 "A-SANR" | Out-Null
                Add-Basin $MS (($bx1 + $bx2) * 0.5) (($by1 + $by2) * 0.5)
            }
        } else {
            Add-Rect $MS $bx1 $by1 $bx2 $by2 "A-FURN" | Out-Null
        }
        if ($null -ne $fx.PSObject.Properties['grab_bars'] -and $null -ne $fx.grab_bars) {
            foreach ($gb in @($fx.grab_bars)) {
                Add-Rect $MS ($ox + [double]$gb.x1) ($oy + [double]$gb.y1) ($ox + [double]$gb.x2) ($oy + [double]$gb.y2) "A-ADA" 0.02 | Out-Null
            }
        }
    }
    foreach ($ac in @($Floor.ada_circles)) {
        if ($null -eq $ac) { continue }
        $ar = if ($null -ne $ac.PSObject.Properties['radius_m']) { [double]$ac.radius_m } elseif ($null -ne $ac.PSObject.Properties['r']) { [double]$ac.r } else { 0.75 }
        Add-Circle $MS ($ox + [double]$ac.cx) ($oy + [double]$ac.cy) $ar "A-ADA" 0.6 | Out-Null
        Add-Label  $MS ($ox + [double]$ac.cx) ($oy + [double]$ac.cy - $ar * 0.45) ("D{0:N2}" -f (2.0 * $ar)) 0.13 1.1 "A-ADA" "ARCH_BOLD" 5 | Out-Null
    }

    # 11. Site features on Ground Floor (Parking bays, U.G. Tanks, Sewer/ICs, Truck Swept Path on A-SITE-ARROW!)
    if ($IsGround -and $null -ne $SiteObj) {
        if ($null -ne $SiteObj.PSObject.Properties['parking'] -and $null -ne $SiteObj.parking) {
            foreach ($pk in @($SiteObj.parking)) {
                if ($null -eq $pk) { continue }
                $isAdaPk = if ($null -ne $pk.PSObject.Properties['ada']) { [bool]$pk.ada } elseif ($null -ne $pk.PSObject.Properties['is_ada']) { [bool]$pk.is_ada } else { $false }
                Add-ParkingBay $MS ($ox + [double]$pk.x) ($oy + [double]$pk.y) ([double]$pk.w) ([double]$pk.d) ([string]$pk.id) $isAdaPk $true $false
            }
        }
        if ($null -ne $SiteObj.PSObject.Properties['tanks'] -and $null -ne $SiteObj.tanks) {
            foreach ($tk in @($SiteObj.tanks)) {
                $tr = Get-TankRect -Tank $tk
                if ($null -eq $tr) { continue }
                $tx1 = $ox + $tr.x1; $ty1 = $oy + $tr.y1; $tx2 = $ox + $tr.x2; $ty2 = $oy + $tr.y2
                Add-Rect $MS $tx1 $ty1 $tx2 $ty2 "A-ADA" 0 0.6 | Out-Null
                $tLbl = [string]$tk.id
                if ($null -ne $tk.PSObject.Properties['vol_m3'] -and [double]$tk.vol_m3 -gt 0) {
                    $tLbl = ("{0}\P{1:N0} m3" -f $tLbl, [double]$tk.vol_m3)
                }
                Add-Label $MS (($tx1 + $tx2) * 0.5) (($ty1 + $ty2) * 0.5) $tLbl 0.17 ([Math]::Max(1.4, $tx2 - $tx1 - 0.2)) "A-AREA-IDEN" "ARCH_BOLD" 5 | Out-Null
            }
        }
        if ($null -ne $SiteObj.PSObject.Properties['sewer_route'] -and $null -ne $SiteObj.sewer_route) {
            $sPts = New-Object System.Collections.Generic.List[double]
            foreach ($p in $SiteObj.sewer_route) { $sPts.Add($ox + [double]$p[0]); $sPts.Add($oy + [double]$p[1]) }
            if ($sPts.Count -ge 4) { Add-Poly $MS ($sPts.ToArray()) "A-SITE-ARROW" $false 0.03 0.6 | Out-Null }
        }
        if ($null -ne $SiteObj.PSObject.Properties['sewer_branches'] -and $null -ne $SiteObj.sewer_branches) {
            foreach ($br in $SiteObj.sewer_branches) {
                $bPts = New-Object System.Collections.Generic.List[double]
                foreach ($p in $br) { $bPts.Add($ox + [double]$p[0]); $bPts.Add($oy + [double]$p[1]) }
                if ($bPts.Count -ge 4) { Add-Poly $MS ($bPts.ToArray()) "A-SITE-ARROW" $false 0.02 0.6 | Out-Null }
            }
        }
        if ($null -ne $SiteObj.PSObject.Properties['inspection_chambers'] -and $null -ne $SiteObj.inspection_chambers) {
            foreach ($ic in $SiteObj.inspection_chambers) {
                $sHalf = if ($null -ne $ic.PSObject.Properties['s']) { [double]$ic.s * 0.5 } else { 0.30 }
                $icx = $ox + [double]$ic.cx; $icy = $oy + [double]$ic.cy
                Add-Rect $MS ($icx - $sHalf) ($icy - $sHalf) ($icx + $sHalf) ($icy + $sHalf) "A-SITE-ARROW" | Out-Null
                Add-Label $MS ($icx + $sHalf + 0.22) ($icy + $sHalf + 0.10) ([string]$ic.id) 0.15 1.0 "A-SITE-ARROW" "ARCH_BOLD" 7 | Out-Null
            }
        }
        if ($null -ne $SiteObj.PSObject.Properties['truck'] -and $null -ne $SiteObj.truck) {
            foreach ($pName in @("path_fwd", "path_rev", "path_out")) {
                if ($null -ne $SiteObj.truck.PSObject.Properties[$pName] -and $null -ne $SiteObj.truck.$pName) {
                    $tPts = New-Object System.Collections.Generic.List[double]
                    foreach ($p in $SiteObj.truck.$pName) { $tPts.Add($ox + [double]$p[0]); $tPts.Add($oy + [double]$p[1]) }
                    # Distinct layer A-SITE-SETB (magenta dashed) so truck swept path never looks like red fire egress!
                    if ($tPts.Count -ge 4) { Add-Poly $MS ($tPts.ToArray()) "A-SITE-SETB" $false 0.02 0.8 | Out-Null }
                }
            }
        }
    }

    # 12. Validated Egress Paths strictly from plan_spec.json (NEVER ad-hoc lines cutting walls!)
    foreach ($ep in @($Floor.egress_paths)) {
        if ($null -eq $ep -or $null -eq $ep.points -or $ep.points.Count -lt 2) { continue }
        $ePts = New-Object System.Collections.Generic.List[double]
        foreach ($p in $ep.points) { $ePts.Add($ox + [double]$p[0]); $ePts.Add($oy + [double]$p[1]) }
        Add-Poly $MS ($ePts.ToArray()) "A-EGRESS" $false 0.02 0.7 | Out-Null
    }

    # 13. Room Tags auto-sized & obstacle-aware (avoids stair landings, shafts, toilets & ADA circles!)
    foreach ($rm in @($Floor.rooms)) {
        if ($null -eq $rm -or $null -eq $rm.rects -or @($rm.rects).Count -eq 0) { continue }
        $rName = if ($null -ne $rm.PSObject.Properties['name'] -and -not [string]::IsNullOrWhiteSpace([string]$rm.name)) { ([string]$rm.name).ToUpper() } else { ([string]$rm.id).ToUpper() }
        # Skip duplicate tag inside stair enclosure (already labeled cleanly on landing!)
        if ($rName -match "STAIR" -and $stairBoxes.Count -gt 0) { continue }

        $totArea = 0.0; $bestRect = $null; $bestArea = -1.0
        foreach ($rr in @($rm.rects)) {
            $a = ([double]$rr.x2 - [double]$rr.x1) * ([double]$rr.y2 - [double]$rr.y1)
            $totArea += $a
            if ($a -gt $bestArea) { $bestArea = $a; $bestRect = $rr }
        }
        $rx1 = [double]$bestRect.x1; $ry1 = [double]$bestRect.y1
        $rx2 = [double]$bestRect.x2; $ry2 = [double]$bestRect.y2
        $rw = $rx2 - $rx1; $rh = $ry2 - $ry1

        $lx = if ($null -ne $rm.PSObject.Properties['label_pos'] -and $null -ne $rm.label_pos) { [double]$rm.label_pos.x } else { ($rx1 + $rx2) * 0.5 }
        $ly = if ($null -ne $rm.PSObject.Properties['label_pos'] -and $null -ne $rm.label_pos) { [double]$rm.label_pos.y } else { ($ry1 + $ry2) * 0.5 }

        # If no manual label_pos, test 5 candidate vertical/horizontal slots inside bestRect to avoid fixtures, shafts & ADA circles!
        if ($null -eq $rm.PSObject.Properties['label_pos'] -or $null -eq $rm.label_pos) {
            $cands = @(
                @($lx, $ly),
                @($lx, ($ry1 + $rh * 0.72)),
                @($lx, ($ry1 + $rh * 0.28)),
                @(($rx1 + $rw * 0.30), $ly),
                @(($rx1 + $rw * 0.70), $ly)
            )
            $bestScore = [double]::PositiveInfinity
            foreach ($cd in $cands) {
                $cx = [double]$cd[0]; $cy = [double]$cd[1]
                $pen = 0.0
                foreach ($fx in @($Floor.fixtures)) {
                    if ($null -eq $fx -or $null -eq $fx.body_rect) { continue }
                    $fb = $fx.body_rect
                    if ($cx -ge ([double]$fb.x1 - 0.35) -and $cx -le ([double]$fb.x2 + 0.35) -and $cy -ge ([double]$fb.y1 - 0.35) -and $cy -le ([double]$fb.y2 + 0.35)) { $pen += 5.0 }
                }
                foreach ($sh in @($Floor.shafts)) {
                    if ($null -eq $sh) { continue }
                    if ($cx -ge ([double]$sh.x1 - 0.45) -and $cx -le ([double]$sh.x2 + 0.45) -and $cy -ge ([double]$sh.y1 - 0.45) -and $cy -le ([double]$sh.y2 + 0.45)) { $pen += 6.0 }
                }
                foreach ($ac in @($Floor.ada_circles)) {
                    if ($null -eq $ac) { continue }
                    $dist = [Math]::Sqrt([Math]::Pow($cx - [double]$ac.cx, 2) + [Math]::Pow($cy - [double]$ac.cy, 2))
                    if ($dist -lt 0.65) { $pen += 3.0 }
                }
                if ($pen -lt $bestScore) { $bestScore = $pen; $lx = $cx; $ly = $cy }
                if ($pen -eq 0.0) { break }
            }
        }

        $availW = [Math]::Max(0.65, $rw - 0.30)
        $maxWordLen = ($rName -split '[\s/]+' | ForEach-Object { $_.Length } | Measure-Object -Maximum).Maximum
        if ($maxWordLen -lt 4) { $maxWordLen = 4 }
        $nameH = [Math]::Max(0.11, [Math]::Min(0.28, [Math]::Min($rh * 0.13, $availW / ([Math]::Max($maxWordLen, 6) * 0.68))))
        $areaH = [Math]::Max(0.09, $nameH * 0.78)
        $gapY  = [Math]::Max(0.08, $nameH * 0.65)
        # Keep label safely away from top/bottom room walls even in compact WCs!
        $padY = [Math]::Min($rh * 0.32, [Math]::Max(0.32, $nameH * 2.4))
        if ($ly -gt ($ry2 - $padY)) { $ly = $ry2 - $padY }
        if ($ly -lt ($ry1 + $padY)) { $ly = $ry1 + $padY }
        Add-Label $MS ($ox + $lx) ($oy + $ly + $gapY) $rName $nameH $availW "A-ANNO-TEXT" "ARCH_BOLD" 8 | Out-Null
        Add-Label $MS ($ox + $lx) ($oy + $ly - $gapY) ("{0:N2} m2" -f $totArea) $areaH $availW "A-AREA-IDEN" "ARCH_EN" 2 | Out-Null
    }

    # 14. Auto-extracted Structural Grid Lines + FULL Perimeter Overall Dimensions
    $gxSet = New-Object System.Collections.Generic.List[double]
    $gySet = New-Object System.Collections.Generic.List[double]
    foreach ($col in @($Floor.columns)) {
        $cx = [Math]::Round([double]$col.cx, 2); $cy = [Math]::Round([double]$col.cy, 2)
        if (-not ($gxSet | Where-Object { [Math]::Abs($_ - $cx) -lt 0.12 })) { $gxSet.Add($cx) }
        if (-not ($gySet | Where-Object { [Math]::Abs($_ - $cy) -lt 0.12 })) { $gySet.Add($cy) }
    }
    $gxSorted = @($gxSet | Sort-Object)
    $gySorted = @($gySet | Sort-Object)
    $gTopY = $oy + $bnd.y2 + 2.2; $gBotY = $oy + $bnd.y1 - 2.2
    $gLeftX = $ox + $bnd.x1 - 2.2; $gRightX = $ox + $bnd.x2 + 2.2

    for ($gi = 0; $gi -lt $gxSorted.Count; $gi++) {
        $tag = [string][char](65 + ($gi % 26))
        Add-GridLineV $MS ($ox + $gxSorted[$gi]) $gBotY $gTopY $tag $true $true 0.45
        if ($gi -gt 0) {
            Add-DimAligned $MS ($ox + $gxSorted[$gi - 1]) ($oy + $bnd.y2) ($ox + $gxSorted[$gi]) ($oy + $bnd.y2) ($ox + ($gxSorted[$gi - 1] + $gxSorted[$gi]) * 0.5) ($oy + $bnd.y2 + 1.10) | Out-Null
        }
    }
    # Overall X dimension covering full plot/floor width (not truncated if last bay has no column!)
    if ($bnd.w -gt 0.5) {
        Add-DimAligned $MS ($ox + $bnd.x1) ($oy + $bnd.y2) ($ox + $bnd.x2) ($oy + $bnd.y2) ($ox + ($bnd.x1 + $bnd.x2) * 0.5) ($oy + $bnd.y2 + 1.80) | Out-Null
    }
    for ($gj = 0; $gj -lt $gySorted.Count; $gj++) {
        $tag = "$($gj + 1)"
        Add-GridLineH $MS ($oy + $gySorted[$gj]) $gLeftX $gRightX $tag $true $true 0.45
        if ($gj -gt 0) {
            Add-DimAligned $MS ($ox + $bnd.x1) ($oy + $gySorted[$gj - 1]) ($ox + $bnd.x1) ($oy + $gySorted[$gj]) ($ox + $bnd.x1 - 1.10) ($oy + ($gySorted[$gj - 1] + $gySorted[$gj]) * 0.5) | Out-Null
        }
    }
    # Overall Y dimension covering full plot/floor depth!
    if ($bnd.h -gt 0.5) {
        Add-DimAligned $MS ($ox + $bnd.x1) ($oy + $bnd.y1) ($ox + $bnd.x1) ($oy + $bnd.y2) ($ox + $bnd.x1 - 1.80) ($oy + ($bnd.y1 + $bnd.y2) * 0.5) | Out-Null
    }

    # 15. Coordinated Section A-A Cut Line & True North Compass!
    if ($SectionCoord -gt -9000.0) {
        if ($StreetSide -eq "W" -or $StreetSide -eq "E") {
            Add-SectionCutLine $MS ($ox + $bnd.x1 - 1.1) ($oy + $SectionCoord) ($ox + $bnd.x2 + 1.1) ($oy + $SectionCoord) "A" 1.0
        } else {
            Add-SectionCutLine $MS ($ox + $SectionCoord) ($oy + $bnd.y1 - 1.1) ($ox + $SectionCoord) ($oy + $bnd.y2 + 1.1) "A" 1.0
        }
    }
    $northAz = if ($null -ne $SiteObj -and $null -ne $SiteObj.PSObject.Properties['north_azimuth_deg'] -and $null -ne $SiteObj.north_azimuth_deg) { [double]$SiteObj.north_azimuth_deg } else { 0.0 }
    Add-NorthArrow $MS ($gRightX + 0.1) ($gTopY + 1.2) 0.72 $northAz

    # Plan title cleanly above grid bubbles
    $planTitle = ("{0} FLOOR PLAN (PROPOSAL {1} - 1:100)" -f $fid.ToUpper(), $optCode)
    Add-Label $MS ($ox + ($bnd.x1 + $bnd.x2) * 0.5) ($gTopY + 1.45) $planTitle 0.44 ($bnd.w + 4.0) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    return [PSCustomObject]@{
        FloorId = $fid
        x1 = $gLeftX - 1.1; y1 = $gBotY - 1.1
        x2 = $gRightX + 1.3; y2 = $gTopY + 2.3
    }
}

# ------------------------------------------------------------------------------
# OPEN AUTOCAD COM SAFELY & RENDER ALL FLOORS + SCHEDULES INTO PLANS DWG
# ------------------------------------------------------------------------------
$ctx = Open-OrCreateDraftDoc -DocName $DocName -OutDir $OutDir
$doc = $ctx.Doc; $ms = $ctx.MS
$doc.SetVariable("REGENMODE", 0)
$doc.SetVariable("BACKGROUNDPLOT", 0)
for ($i = $ms.Count - 1; $i -ge 0; $i--) { try { $ms.Item($i).Delete() } catch {} }
Init-CadStandards $doc

# Auto-import official Autodesk DesignCenter sanitary blocks if available (graceful fallback if absent)
$hasProBlocks = $false
try {
    Import-OfficialCadBlocks $doc
    $null = $doc.Blocks.Item("Toilet - top")
    $null = $doc.Blocks.Item("Sink - Oval top")
    $hasProBlocks = $true
    Write-Output "[RENDER] Loaded Autodesk DesignCenter architectural blocks."
} catch {
    Write-Output "[RENDER] DesignCenter sample blocks unavailable; using vector primitives."
}

$floorsSorted = @($spec.floors | Sort-Object { if ($null -ne $_.ffl_m) { [double]$_.ffl_m } else { 0.0 } })
$gfId = if ($null -ne $spec.project.PSObject.Properties['ground_floor_id']) { [string]$spec.project.ground_floor_id } else { [string]$floorsSorted[0].id }

$sheets = New-Object System.Collections.Generic.List[object]
$cursorX = 0.0
$sheetIdx = 101

foreach ($fl in $floorsSorted) {
    $isGf = ([string]$fl.id -eq $gfId)
    $fb = Get-SpecFloorBounds -Floor $fl -Project $spec.project -Pad 0.0
    $ox = $cursorX - $fb.x1
    $oy = 0.0 - $fb.y1
    Write-Output "[RENDER] Drafting floor $($fl.id) at origin ($ox, $oy)..."
    $box = Render-SpecFloor -MS $ms -Doc $doc -Spec $spec -Floor $fl -ox $ox -oy $oy -IsGround $isGf -HasProBlocks $hasProBlocks -SiteObj $siteObj -StreetSide $streetSide -SectionCoord $resolvedSectionCoord

    # Tight per-floor frame & compact bottom title strip (75-95% sheet fill!)
    $frame = Add-SheetFrameAndTitleBlock -MS $ms `
        -x1 ($box.x1 - 0.6) -y1 ($box.y1 - 3.8) -x2 ($box.x2 + 0.6) -y2 ($box.y2 + 0.6) `
        -ProjectTitle $projName -Subtitle ("PROPOSAL $optCode — PURE ARCHITECTURAL PACKAGE") `
        -SheetTitle ("$($fl.id) ARCHITECTURAL PLAN") -SheetNo ("A-$sheetIdx") -ScaleText "1:100"

    $sheets.Add([PSCustomObject]@{
        SheetNo = "A-$sheetIdx"; Title = "$($fl.id) Plan"; DwgPath = $ctx.Path
        LL = $frame.PlotLL; UR = $frame.PlotUR
    })
    $cursorX = $box.x2 + 12.0
    $sheetIdx++
}

# ------------------------------------------------------------------------------
# SCHEDULES & TYPICAL DETAILS SHEET (A-401):
# Left Col: Door + Window/Shutter Schedules | Right Col: Area/Zoning + Tanks + 1:10 Details
# ------------------------------------------------------------------------------
$sched   = Get-SpecOpeningSchedule -Spec $spec
$metrics = Get-SpecBuiltAreaMetrics -Spec $spec
$schX1 = $cursorX; $colW = 24.0; $colGap = 1.6; $schTopY = 38.0
$col2X = $schX1 + $colW + $colGap

$dRows = @($sched.Doors | ForEach-Object { ,@($_.Tag, $_.Qty, ("{0:N2} x {1:N2}" -f $_.Width, $_.Height), (($_.Floors) -join "/"), $_.Desc) })
if ($dRows.Count -eq 0) { $dRows = @(,@("-", "0", "-", "-", "No doors defined")) }
$t1 = Add-RuledScheduleTable $ms $schX1 $schTopY $colW "DOOR SCHEDULE (AUTO-SYNCED TO PLAN)" @("TAG","QTY","W x H (m)","FLR","TYPE / HARDWARE") @(1.2, 0.9, 2.2, 1.3, 5.4) $dRows 0.72 0.90 1.05 0.22

$wRows = @($sched.Windows | ForEach-Object { ,@($_.Tag, $_.Qty, ("{0:N2} x {1:N2}" -f $_.Width, $_.Height), ("{0:N2}" -f $_.Sill), $_.Desc) })
if ($wRows.Count -eq 0) { $wRows = @(,@("-", "0", "-", "-", "No windows or shutters defined")) }
$t2 = Add-RuledScheduleTable $ms $schX1 ($t1.y1 - 1.2) $colW "WINDOW & ROLLING SHUTTER SCHEDULE" @("TAG","QTY","W x H (m)","SILL","SPECIFICATION") @(1.2, 0.9, 2.2, 1.1, 5.6) $wRows 0.72 0.90 1.05 0.22

# Right column: Zoning & Built-Up Area Compliance Schedule
$areaRows = New-Object System.Collections.ArrayList
$null = $areaRows.Add(@("Site Plot Area", ("{0:N2}" -f $metrics.PlotArea), "100.0%", "Per Survey Bounds"))
foreach ($fm in @($metrics.Floors)) {
    $null = $areaRows.Add(@("Floor $($fm.FloorId) Gross Built-Up", ("{0:N2}" -f $fm.BuiltArea), ("{0:N1}%" -f $fm.CoveragePct), ("Net Rooms: {0:N1} m2" -f $fm.NetRoomArea)))
}
if ($metrics.WarehouseArea -gt 0.5) {
    $null = $areaRows.Add(@("  - Rear Warehouse Component", ("{0:N2}" -f $metrics.WarehouseArea), ("{0:N1}%" -f (100.0 * $metrics.WarehouseArea / $metrics.PlotArea)), "Included in GF BUA"))
}
$null = $areaRows.Add(@("TOTAL BUILDING BUA", ("{0:N2}" -f $metrics.TotalBua), ("FAR {0:N2}" -f $metrics.Far), "Permit Summary"))
$null = $areaRows.Add(@("Open Yard, Drive & Setback", ("{0:N2}" -f $metrics.OpenSiteArea), ("{0:N1}%" -f $metrics.OpenSitePct), "Unbuilt Open Site"))
if ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['parking'] -and @($siteObj.parking).Count -gt 0) {
    $nPk = @($siteObj.parking).Count
    $nAdaPk = @($siteObj.parking | Where-Object { ($null -ne $_.PSObject.Properties['ada'] -and $_.ada) -or ($null -ne $_.PSObject.Properties['is_ada'] -and $_.is_ada) }).Count
    $null = $areaRows.Add(@("Provided On-Site Parking", "$nPk Cars", "$nAdaPk ADA", "Per Site Layout"))
}
$t3 = Add-RuledScheduleTable $ms $col2X $schTopY $colW "ZONING & BUILT-UP AREA SCHEDULE" @("COMPONENT","AREA (m2)","% / FAR","NOTES") @(4.6, 1.8, 1.7, 3.2) ($areaRows.ToArray()) 0.76 0.90 1.05 0.22

$rightCurY = $t3.y1 - 1.2
# Optional Underground Tanks & Site Utilities Schedule
if ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['tanks'] -and @($siteObj.tanks).Count -gt 0) {
    $tkRows = New-Object System.Collections.ArrayList
    foreach ($tk in @($siteObj.tanks)) {
        $tr = Get-TankRect -Tank $tk
        $dimStr = if ($null -ne $tr) { ("{0:N1} x {1:N1}" -f ($tr.x2 - $tr.x1), ($tr.y2 - $tr.y1)) } else { "-" }
        $volStr = if ($null -ne $tk.PSObject.Properties['vol_m3'] -and $null -ne $tk.vol_m3) { ("{0:N1} m3" -f [double]$tk.vol_m3) } else { "-" }
        $depStr = if ($null -ne $tk.PSObject.Properties['depth_m'] -and $null -ne $tk.depth_m) { ("{0:N1} m" -f [double]$tk.depth_m) } else { "-" }
        $nmStr  = if ($null -ne $tk.PSObject.Properties['name'] -and -not [string]::IsNullOrWhiteSpace([string]$tk.name)) { [string]$tk.name } else { "Underground RC Tank" }
        $null = $tkRows.Add(@([string]$tk.id, $dimStr, $depStr, $volStr, $nmStr))
    }
    $t4 = Add-RuledScheduleTable $ms $col2X $rightCurY $colW "UNDERGROUND UTILITIES & TANKS SCHEDULE" @("ID","PLAN (m)","DEPTH","VOL","SPECIFICATION") @(1.3, 1.8, 1.1, 1.4, 5.4) ($tkRows.ToArray()) 0.74 0.90 1.05 0.21
    $rightCurY = $t4.y1 - 1.2
}

# Scaled 1:10 Architectural Construction Details right below Area/Tank schedules!
$detBotY = $rightCurY - 12.2
Draw-V4ConstructionDetails $ms $col2X ($col2X + $colW) $detBotY $rightCurY

$schBotY = [Math]::Min($t2.y1, $detBotY)
$schFrame = Add-SheetFrameAndTitleBlock -MS $ms `
    -x1 ($schX1 - 1.0) -y1 ($schBotY - 4.2) -x2 ($col2X + $colW + 1.0) -y2 ($schTopY + 1.2) `
    -ProjectTitle $projName -Subtitle ("PROPOSAL $optCode — SCHEDULES & DETAILS") `
    -SheetTitle "SCHEDULES, AREA SUMMARY & CONSTRUCTION DETAILS" -SheetNo "A-401" -ScaleText "N.T.S. / 1:10"
$sheets.Add([PSCustomObject]@{
    SheetNo = "A-401"; Title = "Schedules & Details"; DwgPath = $ctx.Path
    LL = $schFrame.PlotLL; UR = $schFrame.PlotUR
})

$doc.SetVariable("REGENMODE", 1)
Invoke-Retry { $doc.Regen(1) } | Out-Null
Invoke-Retry { $doc.Save() } | Out-Null
Write-Output "[RENDER] Saved Plans DWG: $($ctx.Path)"

# ------------------------------------------------------------------------------
# OPTIONAL COMPANION SHEETS (ELEVATION + TRUE-CUT SECTION + 4 DESIGN STUDY GRAPHS)
# ------------------------------------------------------------------------------
if ($IncludeCompanionSheets) {
    $ctx2 = Open-OrCreateDraftDoc -DocName $CompanionDocName -OutDir $OutDir
    $doc2 = $ctx2.Doc; $ms2 = $ctx2.MS
    $doc2.SetVariable("REGENMODE", 0)
    $doc2.SetVariable("BACKGROUNDPLOT", 0)
    for ($i = $ms2.Count - 1; $i -ge 0; $i--) { try { $ms2.Item($i).Delete() } catch {} }
    Init-CadStandards $doc2

    Write-Output "[RENDER] Drafting synced Street Elevation & True-Cut Section A-A..."
    $elBox = Draw-SpecElevation -MS $ms2 -Spec $spec -OriginX 6.0 -OriginY 22.0
    $scBox = Draw-SpecSection   -MS $ms2 -Spec $spec -SectionX $resolvedSectionCoord -OriginX 6.0 -OriginY 2.0
    $esX1 = [Math]::Min($elBox.x1, $scBox.x1) - 1.0
    $esX2 = [Math]::Max($elBox.x2, $scBox.x2) + 1.0
    $esY1 = $scBox.y1 - 4.0
    $esY2 = $elBox.y2 + 1.0
    $esFrame = Add-SheetFrameAndTitleBlock -MS $ms2 -x1 $esX1 -y1 $esY1 -x2 $esX2 -y2 $esY2 `
        -ProjectTitle $projName -Subtitle ("PROPOSAL $optCode — ELEVATION & SECTION") `
        -SheetTitle "MAIN ELEVATION & LONGITUDINAL SECTION A-A" -SheetNo "A-201" -ScaleText "1:100"
    $sheets.Add([PSCustomObject]@{
        SheetNo = "A-201"; Title = "Elevation & Section"; DwgPath = $ctx2.Path
        LL = $esFrame.PlotLL; UR = $esFrame.PlotUR
    })

    Write-Output "[RENDER] Drafting 4 Data-Driven Architectural Design Study Graphs..."
    $gOx = $esX2 + 14.0
    $gBox = Draw-SpecStudyGraphs -MS $ms2 -Spec $spec -OriginX $gOx -OriginY 4.0 -Width 52.0 -Height 32.0
    $gFrame = Add-SheetFrameAndTitleBlock -MS $ms2 -x1 ($gBox.x1 - 0.8) -y1 ($gBox.y1 - 3.8) -x2 ($gBox.x2 + 0.8) -y2 ($gBox.y2 + 0.8) `
        -ProjectTitle $projName -Subtitle ("PROPOSAL $optCode — DESIGN STUDY") `
        -SheetTitle "ARCHITECTURAL DESIGN STUDY & COMPLIANCE GRAPHS" -SheetNo "A-301" -ScaleText "N.T.S."
    $sheets.Add([PSCustomObject]@{
        SheetNo = "A-301"; Title = "Design Study Graphs"; DwgPath = $ctx2.Path
        LL = $gFrame.PlotLL; UR = $gFrame.PlotUR
    })

    $doc2.SetVariable("REGENMODE", 1)
    Invoke-Retry { $doc2.Regen(1) } | Out-Null
    Invoke-Retry { $doc2.Save() } | Out-Null
    Write-Output "[RENDER] Saved Companion DWG: $($ctx2.Path)"
}

# Write sheet_manifest.json for Export-SheetPackage.ps1 (use .ToArray() for PS 5.1 safety!)
$manifestPath = Join-Path $OutDir "sheet_manifest.json"
$manifestObj = [PSCustomObject]@{
    project_name = $projName
    option_code  = $optCode
    spec_path    = (Resolve-Path $SpecPath).Path
    sheets       = $sheets.ToArray()
}
$manifestObj | ConvertTo-Json -Depth 6 | Set-Content -Path $manifestPath -Encoding UTF8
Write-Output "[RENDER] Wrote sheet manifest ($($sheets.Count) sheets): $manifestPath"
