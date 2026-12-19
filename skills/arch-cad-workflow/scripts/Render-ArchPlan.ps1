# ==============================================================================
# Render-ArchPlan.ps1 — Universal Data-Driven AutoCAD Architectural Plan Engine
# Reads ANY Gate-0-validated plan_spec.json and renders ALL floors, grids,
# dimensions, schedules, elevation, true-cut section, and 4 study graphs into
# clean AutoCAD DWG(s) + outputs sheet_manifest.json for Export-SheetPackage.ps1.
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

# ------------------------------------------------------------------------------
# HELPER: Render one complete floor from plan_spec.json at offset ($ox, $oy)
# ------------------------------------------------------------------------------
function Render-SpecFloor {
    param($MS, $Spec, $Floor, [double]$ox, [double]$oy, [bool]$IsGround)

    $fid = [string]$Floor.id
    $bnd = Get-SpecFloorBounds -Floor $Floor -Project $Spec.project -Pad 0.0

    # 1. Plot boundary & mandatory front setback (on ground floor)
    if ($IsGround -and $null -ne $Spec.project.PSObject.Properties['plot_bounds'] -and $null -ne $Spec.project.plot_bounds) {
        $pb = $Spec.project.plot_bounds
        Add-Rect $MS ($ox + [double]$pb.x1) ($oy + [double]$pb.y1) ($ox + [double]$pb.x2) ($oy + [double]$pb.y2) "A-SITE-BNDY" 0.05 0.6 | Out-Null
        if ($null -ne $Spec.project.PSObject.Properties['front_setback_y'] -and [double]$Spec.project.front_setback_y -gt ([double]$pb.y1 + 0.1)) {
            $sy = [double]$Spec.project.front_setback_y
            Add-Line $MS ($ox + [double]$pb.x1) ($oy + $sy) ($ox + [double]$pb.x2) ($oy + $sy) "A-SITE-SETB" 0.6 | Out-Null
            Add-Label $MS ($ox + ([double]$pb.x1 + [double]$pb.x2) * 0.5) ($oy + $sy - 0.32) ("MANDATORY FRONT SETBACK ({0:N2}m)" -f ($sy - [double]$pb.y1)) 0.20 ([double]$pb.x2 - [double]$pb.x1 - 2.0) "A-SITE-SETB" "ARCH_BOLD" 5 | Out-Null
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

    # 4. MEP Shafts (hatched cross box + label)
    foreach ($sh in @($Floor.shafts)) {
        if ($null -eq $sh) { continue }
        $sx1 = $ox + [double]$sh.x1; $sy1 = $oy + [double]$sh.y1
        $sx2 = $ox + [double]$sh.x2; $sy2 = $oy + [double]$sh.y2
        Add-Rect $MS $sx1 $sy1 $sx2 $sy2 "A-SANR" | Out-Null
        Add-Line $MS $sx1 $sy1 $sx2 $sy2 "A-FURN" | Out-Null
        Add-Line $MS $sx1 $sy2 $sx2 $sy1 "A-FURN" | Out-Null
        $sw = $sx2 - $sx1; $shh = $sy2 - $sy1
        $sLbl = if ($null -ne $sh.PSObject.Properties['stack_id'] -and -not [string]::IsNullOrWhiteSpace([string]$sh.stack_id)) { [string]$sh.stack_id } else { "MEP" }
        $th = [Math]::Min(0.14, [Math]::Min($sw, $shh) * 0.36)
        Add-Label $MS (($sx1 + $sx2) * 0.5) (($sy1 + $sy2) * 0.5) $sLbl $th ([Math]::Max($sw, $shh)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    }

    # 5. Doors (5cm jambs, 4.5cm leaf, crisp 90-deg swing arcs, sliding gates & portals)
    foreach ($d in @($Floor.doors)) {
        if ($null -eq $d) { continue }
        $x1 = $ox + [double]$d.x1; $y1 = $oy + [double]$d.y1
        $x2 = $ox + [double]$d.x2; $y2 = $oy + [double]$d.y2
        $tp = [string]$d.type
        $showTh = if ($null -ne $d.PSObject.Properties['show_threshold']) { [bool]$d.show_threshold } else { $false }
        if ($tp -eq "portal") {
            Add-HatchRect $MS $x1 $y1 ($x1 + 0.04) $y2 "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
            Add-HatchRect $MS ($x2 - 0.04) $y1 $x2 $y2 "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
            Add-Line $MS $x1 $y1 $x2 $y1 "A-SITE-SETB" 0.5 | Out-Null
            Add-Line $MS $x1 $y2 $x2 $y2 "A-SITE-SETB" 0.5 | Out-Null
        } elseif ($tp -eq "sliding" -or $tp -eq "gate") {
            $ym = ($y1 + $y2) * 0.5
            Add-Rect $MS $x1 ($ym - 0.04) $x2 ($ym + 0.04) "A-DOOR" 0.02 | Out-Null
            Add-Line $MS $x1 $y1 $x2 $y1 "A-FURN" | Out-Null
            Add-Line $MS $x1 $y2 $x2 $y2 "A-FURN" | Out-Null
        } elseif ($tp -eq "double") {
            Add-ArchDoubleDoorH $MS $x1 $x2 $y1 $y2 ([string]$d.swing) $showTh ""
        } elseif ([string]$d.orientation -eq "H") {
            Add-ArchDoorH $MS $x1 $x2 $y1 $y2 ([string]$d.hinge) ([string]$d.swing) $showTh ""
        } else {
            Add-ArchDoorV $MS $x1 $x2 $y1 $y2 ([string]$d.hinge) ([string]$d.swing) $showTh ""
        }
        if ($null -ne $d.PSObject.Properties['tag_pos'] -and $null -ne $d.tag_pos) {
            Add-TagBadge $MS ($ox + [double]$d.tag_pos.x) ($oy + [double]$d.tag_pos.y) ([string]$d.tag) ([double]$d.tag_pos.r)
        }
    }

    # 6. Windows, Roshan Bays & Rolling Shutters
    foreach ($win in @($Floor.windows)) {
        if ($null -eq $win) { continue }
        $x1 = $ox + [double]$win.x1; $y1 = $oy + [double]$win.y1
        $x2 = $ox + [double]$win.x2; $y2 = $oy + [double]$win.y2
        if ([string]$win.orientation -eq "H") {
            Add-ArchWindowH $MS $x1 $x2 $y1 $y2
            $rd = if ($null -ne $win.PSObject.Properties['roshan_depth_m']) { [double]$win.roshan_depth_m } else { 0.0 }
            if ($rd -gt 0.0) {
                Add-Rect $MS $x1 ($y1 - $rd) $x2 $y1 "A-ELEV-ROSH" | Out-Null
                for ($rx = $x1 + 0.35; $rx -lt ($x2 - 0.15); $rx += 0.35) {
                    Add-Line $MS $rx ($y1 - $rd) $rx $y1 "A-ELEV-ROSH" | Out-Null
                }
            }
        } else {
            Add-ArchWindowV $MS $x1 $x2 $y1 $y2
        }
        if ($null -ne $win.PSObject.Properties['tag_pos'] -and $null -ne $win.tag_pos) {
            Add-TagBadge $MS ($ox + [double]$win.tag_pos.x) ($oy + [double]$win.tag_pos.y) ([string]$win.tag) ([double]$win.tag_pos.r)
        }
    }
    foreach ($rs in @($Floor.rolling_shutters)) {
        if ($null -eq $rs) { continue }
        Add-RollingShutterH $MS ($ox + [double]$rs.x1) ($ox + [double]$rs.x2) ($oy + [double]$rs.y1) ($oy + [double]$rs.y2)
        if ($null -ne $rs.PSObject.Properties['tag_pos'] -and $null -ne $rs.tag_pos) {
            Add-TagBadge $MS ($ox + [double]$rs.tag_pos.x) ($oy + [double]$rs.tag_pos.y) ([string]$rs.tag) ([double]$rs.tag_pos.r)
        }
    }

    # 7. Elevator (cab, counterweight, telescopic door, label)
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
        Add-Label $MS (($cx1 + $cx2) * 0.5) (($cy1 + $cy2) * 0.5) ("ADA ELEV\P{0:N2}x{1:N2}" -f ($cx2 - $cx1), ($cy2 - $cy1)) 0.14 ([Math]::Max(0.8, $cx2 - $cx1 - 0.1)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    }

    # 8. Stairs (3D-consistent treads, 45-deg cut break line on GF, UP/DN arrows)
    foreach ($st in @($Floor.stairs)) {
        if ($null -eq $st -or $null -eq $st.flights -or @($st.flights).Count -eq 0) { continue }
        $f0 = $st.flights[0]
        $f1 = if (@($st.flights).Count -gt 1) { $st.flights[1] } else { $null }
        $tread = if ($null -ne $f0.PSObject.Properties['tread_m']) { [double]$f0.tread_m } else { 0.28 }
        foreach ($flt in @($st.flights)) {
            $fx1 = $ox + [double]$flt.x1; $fy1 = $oy + [double]$flt.y1
            $fx2 = $ox + [double]$flt.x2; $fy2 = $oy + [double]$flt.y2
            $nT = [Math]::Max(1, [int][Math]::Round(($fy2 - $fy1) / $tread))
            for ($ti = 0; $ti -le $nT; $ti++) {
                $ty = $fy1 + $ti * (($fy2 - $fy1) / [double]$nT)
                Add-Line $MS $fx1 $ty $fx2 $ty "A-STAIR" | Out-Null
            }
            $mx = ($fx1 + $fx2) * 0.5
            Add-Line $MS $mx $fy1 $mx $fy2 "A-STAIR" | Out-Null
        }
        # 45-deg architectural break line on first flight of ground floor
        if ($IsGround) {
            $fx1 = $ox + [double]$f0.x1; $fx2 = $ox + [double]$f0.x2
            $cy1 = $oy + [double]$f0.y1 + 0.55 * ([double]$f0.y2 - [double]$f0.y1)
            $cy2 = $cy1 + 0.38
            Add-Line $MS ($fx1 - 0.05) $cy1 ($fx2 + 0.05) $cy2 "A-ANNO-TEXT" | Out-Null
            Add-Line $MS ($fx1 - 0.05) ($cy1 + 0.12) ($fx2 + 0.05) ($cy2 + 0.12) "A-ANNO-TEXT" | Out-Null
        }
        $ec = $st.enclosure_clear
        if ($null -ne $ec) {
            $lblSt = if ($IsGround) { "UP ($($st.total_risers)R)" } else { "DN / UP" }
            Add-Label $MS ($ox + ([double]$ec.x1 + [double]$ec.x2) * 0.5) ($oy + [double]$ec.y2 - 0.55) $lblSt 0.17 ([Math]::Max(1.4, [double]$ec.x2 - [double]$ec.x1 - 0.2)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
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
        Add-Label $MS (($rx1 + $rx2) * 0.5) (($ry1 + $ry2) * 0.5 + 0.28) "RAMP 1:12" 0.16 ([Math]::Max(1.1, $rx2 - $rx1)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    }

    # 10. Fixtures, Grab Bars & ADA Turning Circles
    foreach ($fx in @($Floor.fixtures)) {
        if ($null -eq $fx -or $null -eq $fx.body_rect) { continue }
        $br = $fx.body_rect
        $bx1 = $ox + [double]$br.x1; $by1 = $oy + [double]$br.y1
        $bx2 = $ox + [double]$br.x2; $by2 = $oy + [double]$br.y2
        $knd = ([string]$fx.kind).ToLower()
        if ($knd -eq "toilet") {
            $face = switch ([string]$fx.wall_face) { "TOP" { "DOWN" } "BOT" { "UP" } "LEFT" { "RIGHT" } "RIGHT" { "LEFT" } default { "DOWN" } }
            $cx = ($bx1 + $bx2) * 0.5; $cy = ($by1 + $by2) * 0.5
            Add-SanitaryWC $MS $cx $cy $face $false
        } elseif ($knd -eq "vanity" -or $knd -eq "basin") {
            Add-Rect $MS $bx1 $by1 $bx2 $by2 "A-SANR" | Out-Null
            Add-Basin $MS (($bx1 + $bx2) * 0.5) (($by1 + $by2) * 0.5)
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
        Add-Circle $MS ($ox + [double]$ac.cx) ($oy + [double]$ac.cy) ([double]$ac.radius_m) "A-ADA" 0.6 | Out-Null
        Add-Label  $MS ($ox + [double]$ac.cx) ($oy + [double]$ac.cy) ("D{0:N2}" -f (2.0 * [double]$ac.radius_m)) 0.16 1.2 "A-ADA" "ARCH_BOLD" 5 | Out-Null
    }

    # 11. Site features on Ground Floor (driveways, truck path, sewer, tanks, parking)
    if ($IsGround) {
        $siteObj = if ($null -ne $Spec.PSObject.Properties['site']) { $Spec.site } elseif ($null -ne $Spec.PSObject.Properties['_site']) { $Spec._site } else { $null }
        if ($null -ne $siteObj) {
            if ($null -ne $siteObj.PSObject.Properties['tanks']) {
                foreach ($tk in @($siteObj.tanks)) {
                    $tx1 = $ox + [double]$tk.x1; $ty1 = $oy + [double]$tk.y1
                    $tx2 = $ox + [double]$tk.x2; $ty2 = $oy + [double]$tk.y2
                    Add-Rect $MS $tx1 $ty1 $tx2 $ty2 "A-ADA" 0 0.6 | Out-Null
                    Add-Label $MS (($tx1 + $tx2) * 0.5) (($ty1 + $ty2) * 0.5) ([string]$tk.id) 0.20 ([Math]::Max(1.6, $tx2 - $tx1 - 0.3)) "A-AREA-IDEN" "ARCH_BOLD" 5 | Out-Null
                }
            }
            if ($null -ne $siteObj.PSObject.Properties['sewer_route'] -and $null -ne $siteObj.sewer_route) {
                $sPts = New-Object System.Collections.Generic.List[double]
                foreach ($p in $siteObj.sewer_route) { $sPts.Add($ox + [double]$p[0]); $sPts.Add($oy + [double]$p[1]) }
                if ($sPts.Count -ge 4) { Add-Poly $MS ($sPts.ToArray()) "A-SITE-ARROW" $false 0.03 0.6 | Out-Null }
            }
            if ($null -ne $siteObj.PSObject.Properties['sewer_branches'] -and $null -ne $siteObj.sewer_branches) {
                foreach ($br in $siteObj.sewer_branches) {
                    $bPts = New-Object System.Collections.Generic.List[double]
                    foreach ($p in $br) { $bPts.Add($ox + [double]$p[0]); $bPts.Add($oy + [double]$p[1]) }
                    if ($bPts.Count -ge 4) { Add-Poly $MS ($bPts.ToArray()) "A-SITE-ARROW" $false 0.02 0.6 | Out-Null }
                }
            }
            if ($null -ne $siteObj.PSObject.Properties['inspection_chambers'] -and $null -ne $siteObj.inspection_chambers) {
                foreach ($ic in $siteObj.inspection_chambers) {
                    $sHalf = if ($null -ne $ic.PSObject.Properties['s']) { [double]$ic.s * 0.5 } else { 0.30 }
                    $icx = $ox + [double]$ic.cx; $icy = $oy + [double]$ic.cy
                    Add-Rect $MS ($icx - $sHalf) ($icy - $sHalf) ($icx + $sHalf) ($icy + $sHalf) "A-SITE-ARROW" | Out-Null
                    Add-Label $MS ($icx + $sHalf + 0.18) ($icy + $sHalf + 0.08) ([string]$ic.id) 0.16 1.2 "A-SITE-ARROW" "ARCH_BOLD" 7 | Out-Null
                }
            }
            if ($null -ne $siteObj.PSObject.Properties['truck'] -and $null -ne $siteObj.truck) {
                foreach ($pName in @("path_fwd", "path_rev", "path_out")) {
                    if ($null -ne $siteObj.truck.PSObject.Properties[$pName] -and $null -ne $siteObj.truck.$pName) {
                        $tPts = New-Object System.Collections.Generic.List[double]
                        foreach ($p in $siteObj.truck.$pName) { $tPts.Add($ox + [double]$p[0]); $tPts.Add($oy + [double]$p[1]) }
                        if ($tPts.Count -ge 4) { Add-Poly $MS ($tPts.ToArray()) "A-EGRESS" $false 0 0.7 | Out-Null }
                    }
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

    # 13. Room Tags auto-sized strictly inside the largest clear rectangle of each room!
    foreach ($rm in @($Floor.rooms)) {
        if ($null -eq $rm -or $null -eq $rm.rects -or @($rm.rects).Count -eq 0) { continue }
        $totArea = 0.0; $bestRect = $null; $bestArea = -1.0
        foreach ($rr in @($rm.rects)) {
            $a = ([double]$rr.x2 - [double]$rr.x1) * ([double]$rr.y2 - [double]$rr.y1)
            $totArea += $a
            if ($a -gt $bestArea) { $bestArea = $a; $bestRect = $rr }
        }
        $rw = [double]$bestRect.x2 - [double]$bestRect.x1
        $rh = [double]$bestRect.y2 - [double]$bestRect.y1
        $lx = if ($null -ne $rm.PSObject.Properties['label_pos'] -and $null -ne $rm.label_pos) { [double]$rm.label_pos.x } else { ([double]$bestRect.x1 + [double]$bestRect.x2) * 0.5 }
        $ly = if ($null -ne $rm.PSObject.Properties['label_pos'] -and $null -ne $rm.label_pos) { [double]$rm.label_pos.y } else { ([double]$bestRect.y1 + [double]$bestRect.y2) * 0.5 }
        $rName = if ($null -ne $rm.PSObject.Properties['name'] -and -not [string]::IsNullOrWhiteSpace([string]$rm.name)) { ([string]$rm.name).ToUpper() } else { ([string]$rm.id).ToUpper() }
        $availW = [Math]::Max(0.8, $rw - 0.35)
        $nameH  = [Math]::Max(0.14, [Math]::Min(0.30, [Math]::Min($rh * 0.16, $availW / ([Math]::Max(6, $rName.Length) * 0.55))))
        $areaH  = $nameH * 0.76
        Add-RoomTag $MS ($ox + $lx) ($oy + $ly) $rName ("{0:N2} m2" -f $totArea) $availW $nameH $areaH
    }

    # 14. Auto-extracted Structural Grid Lines & Perimeter Dimension Chains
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
            Add-DimAligned $MS ($ox + $gxSorted[$gi - 1]) ($oy + $bnd.y2) ($ox + $gxSorted[$gi]) ($oy + $bnd.y2) ($ox + ($gxSorted[$gi - 1] + $gxSorted[$gi]) * 0.5) ($oy + $bnd.y2 + 1.15) | Out-Null
        }
    }
    if ($gxSorted.Count -ge 2) {
        Add-DimAligned $MS ($ox + $gxSorted[0]) ($oy + $bnd.y2) ($ox + $gxSorted[$gxSorted.Count - 1]) ($oy + $bnd.y2) ($ox + ($gxSorted[0] + $gxSorted[$gxSorted.Count - 1]) * 0.5) ($oy + $bnd.y2 + 1.80) | Out-Null
    }
    for ($gj = 0; $gj -lt $gySorted.Count; $gj++) {
        $tag = "$($gj + 1)"
        Add-GridLineH $MS ($oy + $gySorted[$gj]) $gLeftX $gRightX $tag $true $true 0.45
        if ($gj -gt 0) {
            Add-DimAligned $MS ($ox + $bnd.x1) ($oy + $gySorted[$gj - 1]) ($ox + $bnd.x1) ($oy + $gySorted[$gj]) ($ox + $bnd.x1 - 1.15) ($oy + ($gySorted[$gj - 1] + $gySorted[$gj]) * 0.5) | Out-Null
        }
    }
    if ($gySorted.Count -ge 2) {
        Add-DimAligned $MS ($ox + $bnd.x1) ($oy + $gySorted[0]) ($ox + $bnd.x1) ($oy + $gySorted[$gySorted.Count - 1]) ($ox + $bnd.x1 - 1.80) ($oy + ($gySorted[0] + $gySorted[$gySorted.Count - 1]) * 0.5) | Out-Null
    }

    # Plan title cleanly above grid bubbles
    $planTitle = ("{0} FLOOR PLAN (PROPOSAL {1} - 1:100)" -f $fid.ToUpper(), $optCode)
    Add-Label $MS ($ox + ($bnd.x1 + $bnd.x2) * 0.5) ($gTopY + 1.45) $planTitle 0.44 ($bnd.w + 4.0) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    return [PSCustomObject]@{
        FloorId = $fid
        x1 = $gLeftX - 1.1; y1 = $gBotY - 1.1
        x2 = $gRightX + 1.1; y2 = $gTopY + 2.2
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
    $box = Render-SpecFloor -MS $ms -Spec $spec -Floor $fl -ox $ox -oy $oy -IsGround $isGf

    # Tight per-floor frame & compact bottom title strip (85-90% sheet fill!)
    $frame = Add-SheetFrameAndTitleBlock -MS $ms `
        -x1 ($box.x1 - 0.6) -y1 ($box.y1 - 3.6) -x2 ($box.x2 + 0.6) -y2 ($box.y2 + 0.6) `
        -ProjectTitle $projName -Subtitle ("PROPOSAL $optCode — PURE ARCHITECTURAL PACKAGE") `
        -SheetTitle ("$($fl.id) ARCHITECTURAL PLAN") -SheetNo ("A-$sheetIdx") -ScaleText "1:100"

    $sheets.Add([PSCustomObject]@{
        SheetNo = "A-$sheetIdx"; Title = "$($fl.id) Plan"; DwgPath = $ctx.Path
        LL = $frame.PlotLL; UR = $frame.PlotUR
    })
    $cursorX = $box.x2 + 12.0
    $sheetIdx++
}

# Schedules Sheet (Door + Window + Room Area Schedules in crisp, full-page ruled tables!)
$sched = Get-SpecOpeningSchedule -Spec $spec
$schX1 = $cursorX; $schW = 24.0; $schTopY = 38.0
$dRows = @($sched.Doors | ForEach-Object { ,@($_.Tag, $_.Qty, ("{0:N2} x {1:N2}" -f $_.Width, $_.Height), (($_.Floors) -join "/"), $_.Desc) })
$t1 = Add-RuledScheduleTable $ms $schX1 $schTopY $schW "DOOR SCHEDULE (AUTO-SYNCED TO PLAN)" @("TAG","QTY","W x H (m)","FLR","TYPE / HARDWARE") @(1.2, 0.9, 2.2, 1.3, 5.4) $dRows 0.72 0.90 1.05 0.23
$wRows = @($sched.Windows | ForEach-Object { ,@($_.Tag, $_.Qty, ("{0:N2} x {1:N2}" -f $_.Width, $_.Height), ("{0:N2}" -f $_.Sill), $_.Desc) })
$t2 = Add-RuledScheduleTable $ms $schX1 ($t1.y1 - 1.4) $schW "WINDOW & SHUTTER SCHEDULE" @("TAG","QTY","W x H (m)","SILL","SPECIFICATION") @(1.2, 0.9, 2.2, 1.2, 5.5) $wRows 0.72 0.90 1.05 0.23

$schFrame = Add-SheetFrameAndTitleBlock -MS $ms `
    -x1 ($schX1 - 1.0) -y1 ($t2.y1 - 4.2) -x2 ($schX1 + $schW + 1.0) -y2 ($schTopY + 1.2) `
    -ProjectTitle $projName -Subtitle ("PROPOSAL $optCode — SCHEDULES") `
    -SheetTitle "DOOR, WINDOW & SHUTTER SCHEDULES" -SheetNo "A-401" -ScaleText "N.T.S."
$sheets.Add([PSCustomObject]@{
    SheetNo = "A-401"; Title = "Schedules"; DwgPath = $ctx.Path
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
    $scBox = Draw-SpecSection   -MS $ms2 -Spec $spec -SectionX $SectionX -OriginX 6.0 -OriginY 2.0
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

# Write sheet_manifest.json for Export-SheetPackage.ps1
$manifestPath = Join-Path $OutDir "sheet_manifest.json"
$manifestObj = [PSCustomObject]@{
    project_name = $projName
    option_code  = $optCode
    spec_path    = (Resolve-Path $SpecPath).Path
    sheets       = @($sheets)
}
$manifestObj | ConvertTo-Json -Depth 6 | Set-Content -Path $manifestPath -Encoding UTF8
Write-Output "[RENDER] Wrote sheet manifest ($($sheets.Count) sheets): $manifestPath"
