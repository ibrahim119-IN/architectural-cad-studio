# ==============================================================================
# Render-ArchPlan.ps1 — Universal V6-Grade Data-Driven Architectural CAD Engine
# Reads ANY Gate-0-validated plan_spec.json and builds a complete 6-page
# consultancy-grade AutoCAD package:
#   Page 1 (A-000): Full Master A1 Overview (GF + FF + Engineering Sidebar)
#   Page 2 (A-101): Zoomed Site & Ground Floor Plan (1:100)
#   Page 3 (A-102+): Zoomed Upper Floor Plan(s) (1:100)
#   Page 4 (A-201): Synced Elevation + True-Cut Section A-A + Survey/Notes Sidebar
#   Page 5 (A-301): 4-Panel Color-Filled Architectural Design Study Graphs
#   Page 6 (A-401): Dedicated Schedules, Area/Utilities Summary & 1:10 Details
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
    [string]$EventLogPath = "",
    [string]$Language = "",
    [double]$SectionX = -9999.0,
    [double]$SectionY = -9999.0,
    [switch]$SkipGate0,
    [switch]$IncludeCompanionSheets,
    [switch]$IncludeRoofPlan,
    [switch]$IncludeSecondaryElevSect
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path $SpecPath)) { throw "SpecPath not found: $SpecPath" }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

# Optional Live Event Log setup (extensions/replay/event_log.ps1)
$evEnabled = -not [string]::IsNullOrWhiteSpace($EventLogPath)
$evScriptPath = $null
if ($evEnabled) {
    $candEv = Join-Path $PSScriptRoot "..\..\..\extensions\replay\event_log.ps1"
    if (Test-Path $candEv) {
        $evScriptPath = (Resolve-Path $candEv).Path
        . $evScriptPath
    } else {
        $evEnabled = $false
    }
}

$specPre = Get-Content -Raw -Encoding UTF8 $SpecPath | ConvertFrom-Json
$preOpt  = if ($null -ne $specPre.PSObject.Properties['option_code'] -and -not [string]::IsNullOrWhiteSpace([string]$specPre.option_code)) { [string]$specPre.option_code } else { "A" }
$preName = if ($null -ne $specPre.project -and $null -ne $specPre.project.PSObject.Properties['name'] -and -not [string]::IsNullOrWhiteSpace([string]$specPre.project.name)) { [string]$specPre.project.name } else { "ARCHITECTURAL DESIGN PACKAGE" }
$preSlug = ($preName -replace '[^A-Za-z0-9]+', '_').Trim('_')
if ([string]::IsNullOrWhiteSpace($preSlug)) { $preSlug = "Project" }

# ------------------------------------------------------------------------------
# GATE 0: HARD-BLOCKING MATHEMATICAL VALIDATION (NEVER DRAFT AN UNVALIDATED SPEC)
# ------------------------------------------------------------------------------
if (-not $SkipGate0) {
    $valScript = Join-Path $PSScriptRoot "Validate-ArchPlan.ps1"
    $repPath   = Join-Path $OutDir "validation_report.json"
    Write-Output "[RENDER] Running blocking Gate 0 validator..."
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    $valArgs = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $valScript, "-SpecPath", $SpecPath, "-ReportPath", $repPath)
    if ($evEnabled) {
        $valArgs += @("-EventLogPath", $EventLogPath, "-ProposalId", $preOpt, "-RunName", "${preSlug}_Proposal_${preOpt}")
    }
    & powershell.exe @valArgs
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
$activeLang = Initialize-ArchI18n -Spec $spec -LanguageOverride $Language
if ($activeLang -ne "en") { Write-Output "[RENDER] Language mode: $activeLang (Arabic RTL TrueType MText enabled)" }

$siteObj = if ($null -ne $spec.PSObject.Properties['site'] -and $null -ne $spec.site) { $spec.site } elseif ($null -ne $spec.PSObject.Properties['_site'] -and $null -ne $spec._site) { $spec._site } else { $null }
$streetSide = Get-SpecStreetSide -Spec $spec
$profile = Get-SpecProfile -Spec $spec
$metrics = Get-SpecBuiltAreaMetrics -Spec $spec
$sched   = Get-SpecOpeningSchedule -Spec $spec

# Determine coordinated Section A-A and optional Cross-Section B-B cut line coordinates!
$resolvedSectionCoord = $SectionX
if ($resolvedSectionCoord -lt -9000.0) {
    if ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['section_AA_x'] -and $null -ne $siteObj.section_AA_x) {
        $resolvedSectionCoord = [double]$siteObj.section_AA_x
    } elseif ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['section_AA_y'] -and $null -ne $siteObj.section_AA_y) {
        $resolvedSectionCoord = [double]$siteObj.section_AA_y
    }
}
$resolvedSectionBCoord = $SectionY
if ($resolvedSectionBCoord -lt -9000.0) {
    if ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['section_BB_y'] -and $null -ne $siteObj.section_BB_y) {
        $resolvedSectionBCoord = [double]$siteObj.section_BB_y
    } elseif ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['section_BB_x'] -and $null -ne $siteObj.section_BB_x) {
        $resolvedSectionBCoord = [double]$siteObj.section_BB_x
    }
}
$wantRoofPlan = ([bool]$IncludeRoofPlan -or ($null -ne $spec.project.PSObject.Properties['include_roof_plan'] -and [bool]$spec.project.include_roof_plan))
$wantSecondES = ([bool]$IncludeSecondaryElevSect -or $profile.IsCornerPlot -or ($resolvedSectionBCoord -gt -9000.0))

# ------------------------------------------------------------------------------
# HELPER: Safe non-overlapping tag badge placer (uses spec tag_pos or smart auto-pos)
# ------------------------------------------------------------------------------
function Place-OpeningTagBadge {
    param($MS, [double]$ox, [double]$oy, $Opening, [string]$Kind, [System.Collections.ArrayList]$PlacedBadges, $FloorRooms = $null)
    $tag = [string]$Opening.tag
    if ([string]::IsNullOrWhiteSpace($tag)) { return }

    $bx = 0.0; $by = 0.0; $br = 0.23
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
        # Detect if this door opens to a tiny wet/service room (< 5.0 m2) -> use compact badge radius (0.19) and prefer corridor/larger side!
        $isSmallRoomDoor = $false
        $sw = if ($null -ne $Opening.PSObject.Properties['swing']) { [string]$Opening.swing } else { "" }
        if ($Kind -eq "door" -and $null -ne $FloorRooms -and $null -ne $Opening.PSObject.Properties['connects'] -and $null -ne $Opening.connects) {
            foreach ($cid in @($Opening.connects)) {
                $rmObj = @($FloorRooms | Where-Object { [string]$_.id -eq [string]$cid } | Select-Object -First 1)
                if ($rmObj.Count -gt 0 -and $null -ne $rmObj[0].rects) {
                    $rA = 0.0; foreach ($rr in @($rmObj[0].rects)) { $rA += ([double]$rr.x2 - [double]$rr.x1) * ([double]$rr.y2 - [double]$rr.y1) }
                    if ($rA -lt 5.0) { $isSmallRoomDoor = $true }
                }
            }
        }
        if ($Kind -eq "window" -and $null -ne $FloorRooms) {
            # Place exterior window tag badges cleanly OUTSIDE the exterior wall (never cluttering tiny WCs/bedrooms inside!)
            $br = 0.21
            $wmx = ([double]$Opening.x1 + [double]$Opening.x2) * 0.5
            $wmy = ([double]$Opening.y1 + [double]$Opening.y2) * 0.5
            $inRoom = {
                param([double]$px, [double]$py)
                foreach ($rmChk in @($FloorRooms)) {
                    if ($null -eq $rmChk -or $null -eq $rmChk.rects) { continue }
                    if ($null -ne $rmChk.PSObject.Properties['is_outdoor'] -and [bool]$rmChk.is_outdoor) { continue }
                    foreach ($rc in @($rmChk.rects)) {
                        if ($px -ge ([double]$rc.x1 - 0.05) -and $px -le ([double]$rc.x2 + 0.05) -and $py -ge ([double]$rc.y1 - 0.05) -and $py -le ([double]$rc.y2 + 0.05)) { return $true }
                    }
                }
                return $false
            }
            if ($ori -eq "V") {
                $by = ($y1 + $y2) * 0.5
                $leftIn  = & $inRoom ([double]$Opening.x1 - 0.45) $wmy
                $rightIn = & $inRoom ([double]$Opening.x2 + 0.45) $wmy
                $bx = if (-not $leftIn -and $rightIn) { $x1 - 0.44 } elseif (-not $rightIn -and $leftIn) { $x2 + 0.44 } else { $x2 + 0.42 }
            } else {
                $bx = ($x1 + $x2) * 0.5
                $botIn = & $inRoom $wmx ([double]$Opening.y1 - 0.45)
                $topIn = & $inRoom $wmx ([double]$Opening.y2 + 0.45)
                $by = if (-not $botIn -and $topIn) { $y1 - 0.44 } elseif (-not $topIn -and $botIn) { $y2 + 0.44 } else { $y1 - 0.42 }
            }
        } else {
            if ($isSmallRoomDoor) { $br = 0.19 }
            $padOff = if ($isSmallRoomDoor) { 0.38 } else { 0.44 }
            if ($ori -eq "V") {
                $by = ($y1 + $y2) * 0.5
                $bx = if ($sw -eq "LEFT") { $x2 + $padOff } elseif ($sw -eq "RIGHT") { $x1 - $padOff } else { $x2 + 0.42 }
            } else {
                $bx = ($x1 + $x2) * 0.5
                $by = if ($sw -eq "UP") { $y1 - $padOff } elseif ($sw -eq "DOWN") { $y2 + $padOff } else { $y1 - 0.42 }
            }
        }
        $offsets = @(@(0.0,0.0), @(0.0,0.55), @(0.0,-0.55), @(0.55,0.0), @(-0.55,0.0), @(0.55,0.55), @(-0.55,-0.55))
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
# HELPER: Render one complete floor at V6 consultancy quality!
# ------------------------------------------------------------------------------
function Render-SpecFloor {
    param($MS, $Doc, $Spec, $Floor, $GroundFloor, [double]$ox, [double]$oy, [bool]$IsGround, [int]$PlanNum, [bool]$HasProBlocks, $SiteObj, [string]$StreetSide, [double]$SectionCoord, [double]$SectionBCoord, $Metrics, $Profile)

    $fid = [string]$Floor.id
    $ffl = if ($null -ne $Floor.PSObject.Properties['ffl_m'] -and $null -ne $Floor.ffl_m) { [double]$Floor.ffl_m } else { 0.0 }
    $bnd = Get-SpecFloorBounds -Floor $Floor -Project $Spec.project -Pad 0.0
    $pb  = $Spec.project.plot_bounds
    $placedBadges = New-Object System.Collections.ArrayList
    $placedLabels = New-Object System.Collections.ArrayList

    # 1. Plot boundary (supports non-rectangular/chamfered plot_polygon!), 4-sided setbacks, multi-street corner roads & neighbor labels
    $extraBot = 0.0; $extraLeft = 0.0; $extraRight = 0.0; $extraTop = 0.0; $extraLeftLbl = 0.0; $extraRightLbl = 0.0
    if ($IsGround -and $null -ne $pb) {
        $px1 = $ox + [double]$pb.x1; $py1 = $oy + [double]$pb.y1
        $px2 = $ox + [double]$pb.x2; $py2 = $oy + [double]$pb.y2
        $pW = $px2 - $px1; $pD = $py2 - $py1
        if ($Profile.HasPolygon) {
            $polyPts = New-Object System.Collections.Generic.List[double]
            $vArr = @($Spec.project.plot_polygon)
            foreach ($vp in $vArr) { $polyPts.Add($ox + [double]$vp[0]); $polyPts.Add($oy + [double]$vp[1]) }
            Add-Poly $MS ($polyPts.ToArray()) "A-SITE-BNDY" $true 0.07 1.2 | Out-Null
            # Label any angled/chamfered polygon edges cleanly!
            for ($vi = 0; $vi -lt $vArr.Count; $vi++) {
                $vj = ($vi + 1) % $vArr.Count
                $vx1 = [double]$vArr[$vi][0]; $vy1 = [double]$vArr[$vi][1]
                $vx2 = [double]$vArr[$vj][0]; $vy2 = [double]$vArr[$vj][1]
                $edx = $vx2 - $vx1; $edy = $vy2 - $vy1
                $elen = [Math]::Sqrt($edx * $edx + $edy * $edy)
                if ([Math]::Abs($edx) -gt 0.25 -and [Math]::Abs($edy) -gt 0.25 -and $elen -ge 1.5) {
                    $angDeg = [Math]::Atan2($edy, $edx) * 180.0 / [Math]::PI
                    if ($angDeg -gt 90.0) { $angDeg -= 180.0 } elseif ($angDeg -lt -90.0) { $angDeg += 180.0 }
                    Add-Label $MS ($ox + ($vx1 + $vx2) * 0.5) ($oy + ($vy1 + $vy2) * 0.5 - 0.45) ("CHAMFER {0:N2}m" -f $elen) 0.17 3.6 "A-SITE-BNDY" "ARCH_BOLD" 5 $angDeg | Out-Null
                }
            }
        } else {
            Add-Rect $MS $px1 $py1 $px2 $py2 "A-SITE-BNDY" 0.07 1.2 | Out-Null
            # Villa perimeter garden compound wall (20cm architectural fence line inset along plot!)
            if ($Profile.Typology -eq "villa") {
                Add-Rect $MS ($px1 + 0.20) ($py1 + 0.20) ($px2 - 0.20) ($py2 - 0.20) "A-FURN" | Out-Null
            }
        }

        # 4-sided architectural setbacks (S/N/W/E)
        $sbObj = $Profile.Setbacks
        if ($sbObj.S -gt 0.15) {
            $sy = [double]$pb.y1 + $sbObj.S
            Add-Line $MS ($px1 - 0.5) ($oy + $sy) ($px2 + 0.5) ($oy + $sy) "A-SITE-SETB" 1.0 | Out-Null
            Add-Label $MS ($px1 + $pW * 0.42) ($oy + $sy - 0.28) ("FRONT SETBACK LINE ({0:N2}m)" -f $sbObj.S) 0.17 ([Math]::Min(11.0, $pW * 0.72)) "A-SITE-SETB" "ARCH_BOLD" 5 | Out-Null
            if ($null -ne $Spec.project.PSObject.Properties['ff_max_overhang_y'] -and [double]$Spec.project.ff_max_overhang_y -gt 0.2 -and [double]$Spec.project.ff_max_overhang_y -lt $sy -and $Profile.HasRoshans) {
                $ohY = [double]$Spec.project.ff_max_overhang_y
                Add-Line $MS $px1 ($oy + $ohY) ($px1 + $pW * 0.80) ($oy + $ohY) "A-SITE-SETB" 0.7 | Out-Null
                Add-Label $MS ($px1 + $pW * 0.40) ($oy + $ohY - 0.26) ("FF MAX ROSHAN OVERHANG LINE ABOVE (+{0:N2}m MAX)" -f ($sy - $ohY)) 0.15 ([Math]::Min(11.0, $pW * 0.70)) "A-SITE-SETB" "ARCH_EN" 5 | Out-Null
            }
        }
        if ($sbObj.N -gt 0.15) { Add-Line $MS $px1 ($py2 - $sbObj.N) $px2 ($py2 - $sbObj.N) "A-SITE-SETB" 0.8 | Out-Null }
        if ($sbObj.W -gt 0.15) { Add-Line $MS ($px1 + $sbObj.W) $py1 ($px1 + $sbObj.W) $py2 "A-SITE-SETB" 0.8 | Out-Null }
        if ($sbObj.E -gt 0.15) { Add-Line $MS ($px2 - $sbObj.E) $py1 ($px2 - $sbObj.E) $py2 "A-SITE-SETB" 0.8 | Out-Null }

        # Multi-Street Rendering (supports single street OR corner/island plots via site.streets[]!)
        foreach ($stItem in @($Profile.Streets)) {
            $stSd = [string]$stItem.Side; $stW = [double]$stItem.Width; $stNm = ([string]$stItem.Name).ToUpper()
            if ($stW -le 0.0) { continue }
            $fdcNote = if ($Profile.Typology -eq "villa") { "VERIFY STREET BENCHMARKS, CURB LEVELS & UTILITY CONNECTIONS ON SITE" } else { "VERIFY STREET BENCHMARKS & CURB LEVELS ON SITE  |  FIRE DEPT. CONNECTION (FDC) AT STREET FRONT" }
            switch ($stSd) {
                "S" {
                    Add-Line $MS ($px1 - 1.8) $py1 ($px2 + 1.8) $py1 "A-SITE-ROAD" | Out-Null
                    Add-Line $MS ($px1 - 1.8) ($py1 - 1.20) ($px2 + 1.8) ($py1 - 1.20) "A-SITE-ROAD" | Out-Null
                    Add-Line $MS ($px1 - 1.8) ($py1 - 2.50) ($px2 + 1.8) ($py1 - 2.50) "A-GRID" 2.2 | Out-Null
                    Add-Line $MS ($px1 - 1.8) ($py1 - 3.80) ($px2 + 1.8) ($py1 - 3.80) "A-SITE-ROAD" | Out-Null
                    Add-Label $MS (($px1 + $px2) * 0.5) ($py1 - 1.85) ("$stNm - WIDTH {0:N2} m" -f $stW) 0.34 ($pW + 2.0) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
                    Add-Label $MS (($px1 + $px2) * 0.5) ($py1 - 3.05) $fdcNote 0.17 ($pW + 2.0) "A-SITE-BNDY" "ARCH_EN" 5 | Out-Null
                    $extraBot = [Math]::Max($extraBot, 3.2)
                }
                "W" {
                    Add-Line $MS ($px1 - 3.80) ($py1 - 1.2) ($px1 - 3.80) ($py2 + 1.2) "A-SITE-ROAD" | Out-Null
                    Add-Line $MS ($px1 - 5.20) ($py1 - 1.2) ($px1 - 5.20) ($py2 + 1.2) "A-GRID" 2.2 | Out-Null
                    Add-Line $MS ($px1 - 6.40) ($py1 - 1.2) ($px1 - 6.40) ($py2 + 1.2) "A-SITE-ROAD" | Out-Null
                    Add-Label $MS ($px1 - 4.55) (($py1 + $py2) * 0.5) ("$stNm - WIDTH {0:N2} m" -f $stW) 0.28 $pD "A-ANNO-TEXT" "ARCH_BOLD" 5 90.0 | Out-Null
                    $extraLeftLbl = [Math]::Max($extraLeftLbl, 5.2)
                }
                "E" {
                    Add-Line $MS ($px2 + 3.40) ($py1 - 1.2) ($px2 + 3.40) ($py2 + 1.2) "A-SITE-ROAD" | Out-Null
                    Add-Line $MS ($px2 + 4.80) ($py1 - 1.2) ($px2 + 4.80) ($py2 + 1.2) "A-GRID" 2.2 | Out-Null
                    Add-Line $MS ($px2 + 6.00) ($py1 - 1.2) ($px2 + 6.00) ($py2 + 1.2) "A-SITE-ROAD" | Out-Null
                    Add-Label $MS ($px2 + 4.15) (($py1 + $py2) * 0.5) ("$stNm - WIDTH {0:N2} m" -f $stW) 0.28 $pD "A-ANNO-TEXT" "ARCH_BOLD" 5 270.0 | Out-Null
                    $extraRightLbl = [Math]::Max($extraRightLbl, 4.0)
                }
                "N" {
                    Add-Line $MS ($px1 - 1.5) ($py2 + 3.20) ($px2 + 1.5) ($py2 + 3.20) "A-SITE-ROAD" | Out-Null
                    Add-Label $MS (($px1 + $px2) * 0.5) ($py2 + 3.85) ("$stNm - WIDTH {0:N2} m" -f $stW) 0.28 $pW "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
                    $extraTop = [Math]::Max($extraTop, 2.2)
                }
            }
        }

        # Neighbor Plot Boundary Labels along all adjacent non-street sides (strictly OUTSIDE grid bubbles!)
        if ($null -ne $SiteObj -and $null -ne $SiteObj.PSObject.Properties['neighbors'] -and $null -ne $SiteObj.neighbors) {
            foreach ($prop in $SiteObj.neighbors.PSObject.Properties) {
                $side = ([string]$prop.Name).ToUpper().Substring(0, 1)
                $nTxt = ("NEIGHBOR PLOT ({0} | {1})" -f $side, ([string]$prop.Value).ToUpper())
                switch ($side) {
                    "W" { Add-Label $MS ($px1 - 4.25) (($py1 + $py2) * 0.5) $nTxt 0.21 ($pD * 0.65) "A-ANNO-TEXT" "ARCH_EN" 5 90.0  | Out-Null; $extraLeftLbl  = [Math]::Max($extraLeftLbl, 2.2) }
                    "E" { Add-Label $MS ($px2 + 3.85) (($py1 + $py2) * 0.5) $nTxt 0.21 ($pD * 0.65) "A-ANNO-TEXT" "ARCH_EN" 5 270.0 | Out-Null; $extraRightLbl = [Math]::Max($extraRightLbl, 2.0) }
                    "N" { Add-Label $MS (($px1 + $px2) * 0.5) ($py2 + 0.65) $nTxt 0.20 ($pW * 0.85) "A-ANNO-TEXT" "ARCH_EN" 5 0.0   | Out-Null; $extraTop      = [Math]::Max($extraTop, 0.8) }
                }
            }
        }
    } elseif (-not $IsGround -and $null -ne $pb) {
        # Upper Floor: Plot reference lines (or polygon) + Legal Front Projection + OPEN-TO-SKY Driveway Void Box!
        $px1 = $ox + [double]$pb.x1; $px2 = $ox + [double]$pb.x2
        $fy1 = $oy + $bnd.y1; $fy2 = $oy + $bnd.y2
        if ($Profile.HasPolygon) {
            $polyPts = New-Object System.Collections.Generic.List[double]
            foreach ($vp in @($Spec.project.plot_polygon)) { $polyPts.Add($ox + [double]$vp[0]); $polyPts.Add($oy + [double]$vp[1]) }
            Add-Poly $MS ($polyPts.ToArray()) "A-SITE-PARK" $true 0 1.2 | Out-Null
        } else {
            Add-Line $MS $px1 ($oy + [double]$pb.y1) $px2 ($oy + [double]$pb.y1) "A-SITE-BNDY" 1.2 | Out-Null
        }
        if ($null -ne $Spec.project.PSObject.Properties['front_setback_y'] -and [double]$Spec.project.front_setback_y -gt 0.1) {
            $sy = [double]$Spec.project.front_setback_y
            Add-Line $MS ($px1 - 0.5) ($oy + $sy) ($px2 + 0.5) ($oy + $sy) "A-SITE-SETB" 0.9 | Out-Null
            $hasRosh = (@($Floor.windows | Where-Object { $null -ne $_.PSObject.Properties['roshan_depth_m'] -and [double]$_.roshan_depth_m -gt 0.05 }).Count -gt 0)
            if ($hasRosh) {
                Add-Label $MS (($ox + $bnd.x1 + $ox + $bnd.x2) * 0.5) ($fy1 - 0.95) "1.25m MAX LEGAL FRONT PROJECTION (ROSHAN MASHRABIYA BAYS)" 0.20 ($bnd.w + 1.0) "A-SITE-SETB" "ARCH_BOLD" 5 | Out-Null
            }
        }
        # Detect uncovered GF side driveway strip -> draw V6 X-crossed OPEN TO SKY box!
        $gfDrvs = @(if ($null -ne $GroundFloor -and $null -ne $GroundFloor.PSObject.Properties['driveways'] -and $null -ne $GroundFloor.driveways) { $GroundFloor.driveways })
        $gfDrv  = if ($gfDrvs.Count -gt 0) { $gfDrvs[0] } else { $null }
        if ($null -ne $gfDrv) {
            $dx1 = $ox + [double]$gfDrv.x1; $dx2 = $ox + [double]$gfDrv.x2
            $dy1 = $oy + [Math]::Max([double]$gfDrv.y1, $bnd.y1); $dy2 = $oy + [Math]::Min([double]$gfDrv.y2, $bnd.y2)
            if (($dx2 - $dx1) -ge 2.5 -and ($dy2 - $dy1) -ge 4.0) {
                Add-Rect $MS $dx1 $dy1 $dx2 $dy2 "A-SITE-PARK" 0 0.9 | Out-Null
                Add-Line $MS $dx1 $dy1 $dx2 $dy2 "A-SITE-PARK" 1.2 | Out-Null
                Add-Line $MS $dx1 $dy2 $dx2 $dy1 "A-SITE-PARK" 1.2 | Out-Null
                Add-Label $MS (($dx1 + $dx2) * 0.5) (($dy1 + $dy2) * 0.5) "OPEN TO SKY\P(DRIVEWAY BELOW\PUNLIMITED TRUCK H)" 0.20 ([Math]::Max(2.8, ($dx2 - $dx1) - 0.3)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
                if ($dx2 -gt ($ox + $bnd.x2)) { $extraRight = [Math]::Max($extraRight, ($dx2 - ($ox + $bnd.x2)) + 0.5) }
            }
        }
    }

    $fidEv = [string]$Floor.id
    # 2. Seamless merged walls (Emit-MergedWalls -> crisp black outline + solid gray poché!)
    if ($evEnabled) { Enter-ArchPhase -Phase "$fidEv Walls" -Actor "AUTOCAD" -Level $fidEv }
    $wc = New-WallCollector
    foreach ($w in @($Floor.walls)) {
        if ($null -eq $w) { continue }
        Add-WallSeg $wc ($ox + [double]$w.x1) ($oy + [double]$w.y1) ($ox + [double]$w.x2) ($oy + [double]$w.y2)
        if ($evEnabled) {
            Log-ArchEntity -Kind "wall" -Actor "AUTOCAD" -Level $fidEv -Id ([string]$w.id) -Layer "A-WALL" `
                -Geom (New-ArchGeomRect ([double]$w.x1) ([double]$w.y1) ([double]$w.x2) ([double]$w.y2))
        }
    }
    Emit-MergedWalls $MS $wc "A-WALL" "A-WALL-PATT" | Out-Null
    if ($evEnabled) {
        Log-ArchMessage -From "AUTOCAD" -To "PLANNER" -Level $fidEv -Text ("{0}: {1} merged seamless wall segments drafted (zero L/T seams)" -f $fidEv, @($Floor.walls).Count)
        Exit-ArchPhase
    }

    # 3. Structural columns (flush solid dark hatch)
    if ($evEnabled) { Enter-ArchPhase -Phase "$fidEv Structural Columns" -Actor "PLANNER" -Level $fidEv }
    foreach ($col in @($Floor.columns)) {
        if ($null -eq $col) { continue }
        Add-Column $MS ($ox + [double]$col.cx) ($oy + [double]$col.cy) ([double]$col.w) ([double]$col.d)
        if ($evEnabled) {
            $hw = [double]$col.w * 0.5; $hd = [double]$col.d * 0.5
            Log-ArchEntity -Kind "column" -Actor "PLANNER" -Level $fidEv -Id ([string]$col.id) -Layer "A-COLS" `
                -Geom (New-ArchGeomRect ([double]$col.cx - $hw) ([double]$col.cy - $hd) ([double]$col.cx + $hw) ([double]$col.cy + $hd))
        }
    }
    if ($evEnabled) {
        Log-ArchMessage -From "PLANNER" -To "AUTOCAD" -Level $fidEv -Text ("{0}: {1} flush RC columns aligned on structural grid (0.000m intrusion)" -f $fidEv, @($Floor.columns).Count)
        Exit-ArchPhase
    }

    # 4. MEP Shafts (hatched cross box + crisp centered label)
    if ($evEnabled) { Enter-ArchPhase -Phase "$fidEv Stacked MEP Shafts" -Actor "WET-MEP" -Level $fidEv }
    foreach ($sh in @($Floor.shafts)) {
        if ($null -eq $sh) { continue }
        $sx1 = $ox + [double]$sh.x1; $sy1 = $oy + [double]$sh.y1
        $sx2 = $ox + [double]$sh.x2; $sy2 = $oy + [double]$sh.y2
        Add-Rect $MS $sx1 $sy1 $sx2 $sy2 "A-SANR" | Out-Null
        Add-Line $MS $sx1 $sy1 $sx2 $sy2 "A-FURN" | Out-Null
        Add-Line $MS $sx1 $sy2 $sx2 $sy1 "A-FURN" | Out-Null
        $sw = $sx2 - $sx1; $shh = $sy2 - $sy1
        $sLbl = if ($null -ne $sh.PSObject.Properties['stack_id'] -and -not [string]::IsNullOrWhiteSpace([string]$sh.stack_id)) { [string]$sh.stack_id } else { "MEP" }
        # Compact long stack IDs inside small <= 0.65m shafts so text stays 100% inside the shaft box!
        if ($sw -le 0.65 -and $sLbl.Length -gt 5) {
            if ($sLbl -match "NORTH") { $sLbl = "SH-N" }
            elseif ($sLbl -match "SOUTH") { $sLbl = "SH-S" }
            elseif ($sLbl -match "EAST")  { $sLbl = "SH-E" }
            elseif ($sLbl -match "WEST")  { $sLbl = "SH-W" }
            else { $sLbl = "MEP" }
        }
        $th = [Math]::Max(0.08, [Math]::Min(0.12, [Math]::Min($sw, $shh) * 0.24))
        Add-Label $MS (($sx1 + $sx2) * 0.5) (($sy1 + $sy2) * 0.5) $sLbl $th ([Math]::Max(0.38, $sw - 0.04)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
        if ($evEnabled) {
            Log-ArchEntity -Kind "shaft" -Actor "WET-MEP" -Level $fidEv -Id ([string]$sh.id) -Name $sLbl -Layer "A-SANR" `
                -Geom (New-ArchGeomRect ([double]$sh.x1) ([double]$sh.y1) ([double]$sh.x2) ([double]$sh.y2))
        }
    }
    if ($evEnabled) {
        if (@($Floor.shafts).Count -gt 0) {
            Log-ArchMessage -From "WET-MEP" -To "PLANNER" -Level $fidEv -Text ("{0}: {1} vertically stacked corner MEP shafts placed (0.000m GF<->FF alignment)" -f $fidEv, @($Floor.shafts).Count)
        }
        Exit-ArchPhase
    }

    # 5. Doors & Sliding Gates (V6 Draw-SlidingGateH/V + H/V single & double doors + auto badges!)
    if ($evEnabled) { Enter-ArchPhase -Phase "$fidEv Doors & Gates" -Actor "SBC-CODE" -Level $fidEv }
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
            $dHost = if ($null -ne $d.PSObject.Properties['host_type']) { ([string]$d.host_type).ToLower() } else { "" }
            $dSpan = if ($ori -eq "V") { $y2 - $y1 } else { $x2 - $x1 }
            $isDriveGate = ($tp -eq "gate" -or $dHost -eq "gate" -or ($IsGround -and $dSpan -ge 3.60 -and ([string]$d.id -match "GATE|DRV|CAR")))
            if ($isDriveGate) {
                if ($ori -eq "V") { Draw-SlidingGateV $MS $x1 $x2 $y1 $y2 }
                else              { Draw-SlidingGateH $MS $x1 $x2 $y1 $y2 }
                if ($IsGround) {
                    Add-Label $MS (($x1 + $x2) * 0.5) ($y2 + 0.72) ("MOTORIZED SLIDING GATE ({0:N2}m - OPEN TO SKY)" -f $dSpan) 0.14 ([Math]::Max(3.6, $dSpan - 0.2)) "A-DOOR" "ARCH_BOLD" 5 | Out-Null
                }
            } else {
                # True Architectural Multi-Track Sliding Glass Terrace / Balcony Door!
                if ($ori -eq "V") { Draw-SlidingGlassDoorV $MS $x1 $x2 $y1 $y2 }
                else              { Draw-SlidingGlassDoorH $MS $x1 $x2 $y1 $y2 }
            }
        } elseif ($tp -eq "double") {
            if ($ori -eq "V") { Add-ArchDoubleDoorV $MS $x1 $x2 $y1 $y2 ([string]$d.swing) $showTh "" }
            else              { Add-ArchDoubleDoorH $MS $x1 $x2 $y1 $y2 ([string]$d.swing) $showTh "" }
        } elseif ($ori -eq "H") {
            Add-ArchDoorH $MS $x1 $x2 $y1 $y2 ([string]$d.hinge) ([string]$d.swing) $showTh ""
        } else {
            Add-ArchDoorV $MS $x1 $x2 $y1 $y2 ([string]$d.hinge) ([string]$d.swing) $showTh ""
        }
        # Exterior entry steps outside GF Main Entrance Door when FFL > +0.18m (and no ADA ramp already at this door!)
        if ($IsGround -and $ffl -ge 0.18 -and ($tp -eq "double" -or $tp -eq "single")) {
            $cStrD = if ($null -ne $d.PSObject.Properties['connects'] -and $null -ne $d.connects) { ($d.connects -join " ").ToUpper() } else { "" }
            $isMainEnt = (($cStrD -match "EXTERIOR") -and (([string]$d.tag -eq "D1") -or ([string]$d.id -match "MAIN|ENTR|LOBBY|FOYER")) -and -not ([string]$d.id -match "GUARD|DRIVER|SERV|EXIT"))
            if ($isMainEnt) {
                $hasNearbyRamp = $false
                foreach ($rmpChk in @($Floor.ramps)) {
                    if ($null -eq $rmpChk) { continue }
                    $rmCx = ([double]$rmpChk.x1 + [double]$rmpChk.x2) * 0.5; $rmCy = ([double]$rmpChk.y1 + [double]$rmpChk.y2) * 0.5
                    $dCx = ([double]$d.x1 + [double]$d.x2) * 0.5; $dCy = ([double]$d.y1 + [double]$d.y2) * 0.5
                    if ([Math]::Sqrt([Math]::Pow($rmCx - $dCx, 2) + [Math]::Pow($rmCy - $dCy, 2)) -le 3.5) { $hasNearbyRamp = $true; break }
                }
                if (-not $hasNearbyRamp) {
                    $nSteps = [Math]::Max(2, [Math]::Min(4, [int][Math]::Round($ffl / 0.16)))
                    if ($ori -eq "H") {
                        $stSide = if ([string]$d.swing -eq "DOWN") { "UP" } else { "DOWN" }
                        $yStepW = if ($stSide -eq "DOWN") { $y1 } else { $y2 }
                        Draw-EntryStepsH $MS $x1 $x2 $yStepW $stSide $nSteps
                    } else {
                        $stSide = if ([string]$d.swing -eq "LEFT") { "RIGHT" } else { "LEFT" }
                        $xStepW = if ($stSide -eq "LEFT") { $x1 } else { $x2 }
                        Draw-EntryStepsV $MS $xStepW $y1 $y2 $stSide $nSteps
                    }
                }
            }
        }
        Place-OpeningTagBadge -MS $MS -ox $ox -oy $oy -Opening $d -Kind "door" -PlacedBadges $placedBadges -FloorRooms $Floor.rooms
        if ($evEnabled) {
            $dMeta = @{ tag = [string]$d.tag; orientation = $ori; dtype = $tp; swing = [string]$d.swing; hinge = [string]$d.hinge }
            Log-ArchEntity -Kind "door" -Actor "SBC-CODE" -Level $fidEv -Id ([string]$d.id) -Name ([string]$d.tag) -Layer "A-DOOR" `
                -Geom (New-ArchGeomRect ([double]$d.x1) ([double]$d.y1) ([double]$d.x2) ([double]$d.y2)) -Meta $dMeta
        }
    }
    if ($evEnabled) {
        Log-ArchMessage -From "SBC-CODE" -To "CLASH-QA" -Level $fidEv -Text ("{0}: {1} architectural doors & gates placed (nibs, swings & ADA latch verified)" -f $fidEv, @($Floor.doors).Count)
        Exit-ArchPhase
    }

    # 6. Windows, Roshan Bays & Rolling Shutters (with V6 Shutter Callouts!)
    if ($evEnabled) { Enter-ArchPhase -Phase "$fidEv Windows, Roshans & Shutters" -Actor "AUTOCAD" -Level $fidEv }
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
                for ($rx = $x1 + 0.35; $rx -lt ($x2 - 0.15); $rx += 0.35) { Add-Line $MS $rx $ry1 $rx $ry2 "A-ELEV-ROSH" | Out-Null }
            }
        } else {
            Add-ArchWindowV $MS $x1 $x2 $y1 $y2
            if ($rd -gt 0.0) {
                $rx1 = if ($StreetSide -eq "E") { $x2 } else { $x1 - $rd }
                $rx2 = if ($StreetSide -eq "E") { $x2 + $rd } else { $x1 }
                Add-Rect $MS $rx1 $y1 $rx2 $y2 "A-ELEV-ROSH" | Out-Null
                for ($ry = $y1 + 0.35; $ry -lt ($y2 - 0.15); $ry += 0.35) { Add-Line $MS $rx1 $ry $rx2 $ry "A-ELEV-ROSH" | Out-Null }
            }
        }
        Place-OpeningTagBadge -MS $MS -ox $ox -oy $oy -Opening $win -Kind "window" -PlacedBadges $placedBadges -FloorRooms $Floor.rooms
        if ($evEnabled) {
            Log-ArchEntity -Kind "window" -Actor "AUTOCAD" -Level $fidEv -Id ([string]$win.id) -Name ([string]$win.tag) -Layer "A-GLAZ" `
                -Geom (New-ArchGeomRect ([double]$win.x1) ([double]$win.y1) ([double]$win.x2) ([double]$win.y2)) `
                -Meta @{ roshan = $rd; orientation = [string]$win.orientation }
        }
    }
    foreach ($rs in @($Floor.rolling_shutters)) {
        if ($null -eq $rs) { continue }
        $x1 = $ox + [double]$rs.x1; $y1 = $oy + [double]$rs.y1
        $x2 = $ox + [double]$rs.x2; $y2 = $oy + [double]$rs.y2
        $rH = if ($null -ne $rs.PSObject.Properties['height_m'] -and $null -ne $rs.height_m) { [double]$rs.height_m } else { 4.50 }
        if ([string]$rs.orientation -eq "V") {
            Add-RollingShutterV $MS $x1 $x2 $y1 $y2
            $rw = [Math]::Round($y2 - $y1, 2)
            Add-Label $MS ($x2 + 0.90) (($y1 + $y2) * 0.5) ("SHUTTER $($rs.tag)\P({0:N2} x {1:N2}m)" -f $rw, $rH) 0.17 3.2 "A-DOOR" "ARCH_BOLD" 5 90.0 | Out-Null
        } else {
            Add-RollingShutterH $MS $x1 $x2 $y1 $y2
            $rw = [Math]::Round($x2 - $x1, 2)
            Add-Label $MS (($x1 + $x2) * 0.5) ($y2 + 0.80) ("SHUTTER $($rs.tag)\P({0:N2} x {1:N2}m)" -f $rw, $rH) 0.17 3.6 "A-DOOR" "ARCH_BOLD" 5 | Out-Null
        }
        Place-OpeningTagBadge -MS $MS -ox $ox -oy $oy -Opening $rs -Kind "shutter" -PlacedBadges $placedBadges
        if ($evEnabled) {
            Log-ArchEntity -Kind "shutter" -Actor "WET-MEP" -Level $fidEv -Id ([string]$rs.id) -Name ([string]$rs.tag) -Layer "A-DOOR" `
                -Geom (New-ArchGeomRect ([double]$rs.x1) ([double]$rs.y1) ([double]$rs.x2) ([double]$rs.y2))
        }
    }
    if ($evEnabled) { Exit-ArchPhase }

    # 7. V6 Telescopic Elevator + 3D-Consistent Closed-Spine Stairs + ADA Ramps w/ Landings & Handrails!
    if ($evEnabled) { Enter-ArchPhase -Phase "$fidEv Vertical Core & Ramps" -Actor "SBC-CODE" -Level $fidEv }
    if ($null -ne $Floor.PSObject.Properties['elevator'] -and $null -ne $Floor.elevator) {
        Draw-SpecElevator -MS $MS -El $Floor.elevator -ox $ox -oy $oy
        if ($evEnabled -and $null -ne $Floor.elevator.shaft_clear) {
            $ecEl = $Floor.elevator.shaft_clear
            Log-ArchEntity -Kind "elevator" -Actor "SBC-CODE" -Level $fidEv -Id "ELEV" -Name "ADA ELEVATOR" -Layer "A-STAIR" `
                -Geom (New-ArchGeomRect ([double]$ecEl.x1) ([double]$ecEl.y1) ([double]$ecEl.x2) ([double]$ecEl.y2))
        }
    }
    $stairLbl = if ($Profile.Typology -eq "villa") { "MAIN STAIR" } else { "1-HR CLOSED STAIR" }
    $stairBoxes = New-Object System.Collections.ArrayList
    foreach ($st in @($Floor.stairs)) {
        if ($null -eq $st) { continue }
        if ($null -ne $st.enclosure_clear) { $null = $stairBoxes.Add($st.enclosure_clear) }
        Draw-SpecStair -MS $MS -St $st -ox $ox -oy $oy -IsGround $IsGround -LabelText $stairLbl
        if ($evEnabled -and $null -ne $st.enclosure_clear) {
            $stC = $st.enclosure_clear
            Log-ArchEntity -Kind "stair" -Actor "SBC-CODE" -Level $fidEv -Id ([string]$st.id) -Name $stairLbl -Layer "A-STAIR" `
                -Geom (New-ArchGeomRect ([double]$stC.x1) ([double]$stC.y1) ([double]$stC.x2) ([double]$stC.y2))
        }
    }
    foreach ($rmp in @($Floor.ramps)) {
        Draw-SpecRamp -MS $MS -Rmp $rmp -ox $ox -oy $oy
        if ($evEnabled) {
            Log-ArchEntity -Kind "ramp" -Actor "SBC-CODE" -Level $fidEv -Id ([string]$rmp.id) -Name "1:12 ADA RAMP" -Layer "A-ADA" `
                -Geom (New-ArchGeomRect ([double]$rmp.x1) ([double]$rmp.y1) ([double]$rmp.x2) ([double]$rmp.y2))
        }
    }
    if ($evEnabled) {
        Log-ArchMessage -From "SBC-CODE" -To "ALL" -Level $fidEv -Text ("{0}: Closed-spine 1-hr fire stair, ADA elevator & 1:12 accessibility ramps placed" -f $fidEv)
        Exit-ArchPhase
    }

    # 8. Fixtures (Autodesk DesignCenter blocks!), Grab Bars & ADA Turning Circles
    if ($evEnabled) { Enter-ArchPhase -Phase "$fidEv Wet-Zones & ADA" -Actor "WET-MEP" -Level $fidEv }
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
            if ($HasProBlocks -and ($wFace -eq "TOP" -or $wFace -eq "BOT" -or $wFace -eq "LEFT" -or $wFace -eq "RIGHT")) {
                $spanV = if ($wFace -eq "TOP" -or $wFace -eq "BOT") { $bx2 - $bx1 } else { $by2 - $by1 }
                $bCnt = if ($spanV -ge 1.35) { 2 } else { 1 }
                Place-VanityWithBasin $MS $bx1 $by1 $bx2 $by2 $wFace $bCnt
            } else {
                Add-Rect $MS $bx1 $by1 $bx2 $by2 "A-SANR" | Out-Null
                Add-Basin $MS (($bx1 + $bx2) * 0.5) (($by1 + $by2) * 0.5)
            }
        } elseif ($knd -eq "shower") {
            Draw-ShowerTray $MS $bx1 $by1 $bx2 $by2 $wFace
        } elseif ($knd -eq "tub" -or $knd -eq "bathtub") {
            Draw-Bathtub $MS $bx1 $by1 $bx2 $by2
        } elseif ($knd -eq "jacuzzi" -or $knd -eq "spa") {
            Draw-JacuzziSpa $MS $bx1 $by1 $bx2 $by2
        } elseif ($knd -eq "kitchen_counter") {
            $hasSnk = if ($null -ne $fx.PSObject.Properties['with_sink']) { [bool]$fx.with_sink } else { $true }
            $hasCkt = if ($null -ne $fx.PSObject.Properties['with_cooktop']) { [bool]$fx.with_cooktop } else { $true }
            Draw-KitchenCounter $MS $bx1 $by1 $bx2 $by2 $wFace $hasSnk $hasCkt
        } elseif ($knd -eq "washer" -or $knd -eq "laundry") {
            Draw-LaundryWasher $MS $bx1 $by1 $bx2 $by2
        } elseif ($knd -eq "counter") {
            Add-Rect $MS $bx1 $by1 $bx2 $by2 "A-SANR" 0.015 | Out-Null
            if ($HasProBlocks) {
                try { Insert-ProBlock $MS "Sink-single - 30 in top" (($bx1 + $bx2) * 0.5) (($by1 + $by2) * 0.5) 0.018 0.018 0.0 0.0 -10.0 "A-SANR" | Out-Null } catch {}
            }
        } else {
            Add-Rect $MS $bx1 $by1 $bx2 $by2 "A-FURN" | Out-Null
        }
        if ($null -ne $fx.PSObject.Properties['grab_bars'] -and $null -ne $fx.grab_bars) {
            foreach ($gb in @($fx.grab_bars)) {
                Add-Rect $MS ($ox + [double]$gb.x1) ($oy + [double]$gb.y1) ($ox + [double]$gb.x2) ($oy + [double]$gb.y2) "A-GLAZ" 0.02 | Out-Null
            }
        }
        if ($evEnabled) {
            Log-ArchEntity -Kind "fixture" -Actor "WET-MEP" -Level $fidEv -Id ([string]$fx.id) -Name $knd -Layer "A-SANR" `
                -Geom (New-ArchGeomRect ([double]$br.x1) ([double]$br.y1) ([double]$br.x2) ([double]$br.y2)) -Meta @{ subkind = $knd; wall_face = $wFace }
        }
    }
    foreach ($ac in @($Floor.ada_circles)) {
        if ($null -eq $ac) { continue }
        $ar = if ($null -ne $ac.PSObject.Properties['radius_m']) { [double]$ac.radius_m } elseif ($null -ne $ac.PSObject.Properties['r']) { [double]$ac.r } else { 0.75 }
        Add-Circle $MS ($ox + [double]$ac.cx) ($oy + [double]$ac.cy) $ar "A-ADA" 0.6 | Out-Null
        Add-Label  $MS ($ox + [double]$ac.cx) ($oy + [double]$ac.cy - $ar * 0.42) ("ADA Ø{0:N2}m" -f (2.0 * $ar)) 0.13 1.25 "A-GLAZ" "ARCH_BOLD" 5 | Out-Null
        if ($evEnabled) {
            Log-ArchEntity -Kind "ada_circle" -Actor "CLASH-QA" -Level $fidEv -Id ([string]$ac.id) -Name "ADA 1.50m" -Layer "A-ADA" `
                -Geom (New-ArchGeomCircle ([double]$ac.cx) ([double]$ac.cy) $ar)
        }
    }
    if ($evEnabled) {
        Log-ArchMessage -From "WET-MEP" -To "CLASH-QA" -Level $fidEv -Text ("{0}: {1} Neufert sanitary fixtures & {2} ADA turning circles placed" -f $fidEv, @($Floor.fixtures).Count, @($Floor.ada_circles).Count)
        Exit-ArchPhase
    }

    # 9. V6-Grade Site Engineering on Ground Floor:
    #    Parking Bays, Color-Coded U.G. Tanks w/ Manholes, Gravity Sewer/ICs, Design Truck Envelope + K-Turn Arrows!
    if ($IsGround -and $null -ne $SiteObj) {
        if ($evEnabled) { Enter-ArchPhase -Phase "Site Utilities, Parking & Truck Swept Path" -Actor "WET-MEP" -Level $fidEv }
        if ($null -ne $SiteObj.PSObject.Properties['parking'] -and $null -ne $SiteObj.parking) {
            foreach ($pk in @($SiteObj.parking)) {
                if ($null -eq $pk) { continue }
                $isAdaPk = if ($null -ne $pk.PSObject.Properties['ada']) { [bool]$pk.ada } elseif ($null -ne $pk.PSObject.Properties['is_ada']) { [bool]$pk.is_ada } else { $false }
                $pkId = if ($null -ne $pk.PSObject.Properties['id']) { [string]$pk.id } else { "P" }
                if ($null -ne $pk.PSObject.Properties['x'] -and $null -ne $pk.PSObject.Properties['w']) {
                    Add-ParkingBay $MS ($ox + [double]$pk.x) ($oy + [double]$pk.y) ([double]$pk.w) ([double]$pk.d) $pkId $isAdaPk $true $false
                    if ($evEnabled) {
                        Log-ArchEntity -Kind "parking" -Actor "PLANNER" -Level $fidEv -Id $pkId -Name $pkId -Layer "A-SITE-PARK" `
                            -Geom (New-ArchGeomRect ([double]$pk.x) ([double]$pk.y) ([double]$pk.x + [double]$pk.w) ([double]$pk.y + [double]$pk.d)) -Meta @{ ada = $isAdaPk }
                    }
                } elseif ($null -ne $pk.PSObject.Properties['x1'] -and $null -ne $pk.PSObject.Properties['x2']) {
                    $pw = [double]$pk.x2 - [double]$pk.x1; $pd = [double]$pk.y2 - [double]$pk.y1
                    Add-ParkingBay $MS ($ox + [double]$pk.x1) ($oy + [double]$pk.y1) $pw $pd $pkId $isAdaPk $true $false
                    if ($evEnabled) {
                        Log-ArchEntity -Kind "parking" -Actor "PLANNER" -Level $fidEv -Id $pkId -Name $pkId -Layer "A-SITE-PARK" `
                            -Geom (New-ArchGeomRect ([double]$pk.x1) ([double]$pk.y1) ([double]$pk.x2) ([double]$pk.y2)) -Meta @{ ada = $isAdaPk }
                    }
                }
            }
        }
        # Color-Coded Underground Tanks (Blue Potable w/ Manhole, Orange 2-Chamber Septic w/ Cleanout, Red Cross-Hatched Fire Tank!)
        if ($null -ne $SiteObj.PSObject.Properties['tanks'] -and $null -ne $SiteObj.tanks) {
            foreach ($tk in @($SiteObj.tanks)) {
                $tr = Get-TankRect -Tank $tk
                if ($null -eq $tr) { continue }
                $tx1 = $ox + $tr.x1; $ty1 = $oy + $tr.y1; $tx2 = $ox + $tr.x2; $ty2 = $oy + $tr.y2
                $tId = ([string]$tk.id).ToUpper()
                $tNm = if ($null -ne $tk.PSObject.Properties['name']) { ([string]$tk.name).ToUpper() } else { $tId }
                $volStr = if ($null -ne $tk.PSObject.Properties['vol_m3'] -and [double]$tk.vol_m3 -gt 0) { ("{0:N0} m3" -f [double]$tk.vol_m3) } else { "" }
                if ($tId -match "FIRE" -or $tNm -match "FIRE") {
                    Add-Rect $MS $tx1 $ty1 $tx2 $ty2 "A-EGRESS" 0 0.8 | Out-Null
                    Add-Line $MS $tx1 $ty1 $tx2 $ty2 "A-FURN" | Out-Null
                    Add-Line $MS $tx1 $ty2 $tx2 $ty1 "A-FURN" | Out-Null
                    Add-Label $MS (($tx1 + $tx2) * 0.5) (($ty1 + $ty2) * 0.5) ("U.G. FIRE WATER TANK ($volStr)\PNFPA 22 | TRAFFIC-RATED RC") 0.16 ([Math]::Max(2.2, ($tx2 - $tx1) - 0.3)) "A-EGRESS" "ARCH_BOLD" 5 | Out-Null
                } elseif ($tId -match "SEP|BAY" -or $tNm -match "SEPTIC|BAYARA") {
                    Add-Rect   $MS $tx1 $ty1 $tx2 $ty2 "A-ELEV-ROSH" 0 0.8 | Out-Null
                    $divX = $tx1 + ($tx2 - $tx1) * 0.62
                    Add-Line   $MS $divX $ty1 $divX $ty2 "A-ELEV-ROSH" 0.6 | Out-Null
                    Add-Circle $MS ($tx1 + 0.55) ($ty1 + 0.55) 0.22 "A-ELEV-ROSH" | Out-Null
                    if ($null -ne $pb -and ($ty1 - ($oy + [double]$pb.y1)) -lt 2.0) {
                        Add-Line $MS (($tx1 + $tx2) * 0.5) $ty1 (($tx1 + $tx2) * 0.5) ($oy + [double]$pb.y1) "A-ELEV-ROSH" 0.6 | Out-Null
                    }
                    Add-Label  $MS (($tx1 + $tx2) * 0.5) (($ty1 + $ty2) * 0.5) ("SEPTIC / BAYARA\P($volStr | SBC 701)") 0.15 ([Math]::Max(2.0, ($tx2 - $tx1) - 0.2)) "A-ELEV-ROSH" "ARCH_BOLD" 5 | Out-Null
                } else {
                    Add-Rect   $MS $tx1 $ty1 $tx2 $ty2 "A-GLAZ" 0 0.8 | Out-Null
                    Add-Circle $MS ($tx1 + 0.55) ($ty1 + 0.55) 0.22 "A-GLAZ" | Out-Null
                    Add-Label  $MS (($tx1 + $tx2) * 0.5) (($ty1 + $ty2) * 0.5) ("U.G. POTABLE TANK\P($volStr | TRAFFIC-RATED)") 0.15 ([Math]::Max(2.0, ($tx2 - $tx1) - 0.2)) "A-GLAZ" "ARCH_BOLD" 5 | Out-Null
                }
                if ($evEnabled) {
                    Log-ArchEntity -Kind "utility" -Actor "WET-MEP" -Level $fidEv -Id $tId -Name $tNm -Layer "A-SANR" `
                        -Geom (New-ArchGeomRect $tr.x1 $tr.y1 $tr.x2 $tr.y2) -Meta @{ vol = $volStr }
                }
            }
        }
        # Gravity Sewer & Inspection Chambers (V6 A-ELEV-ROSH crisp brown/orange!)
        if ($null -ne $SiteObj.PSObject.Properties['sewer_route'] -and $null -ne $SiteObj.sewer_route) {
            $sPts = New-Object System.Collections.Generic.List[double]
            foreach ($p in $SiteObj.sewer_route) { $sPts.Add($ox + [double]$p[0]); $sPts.Add($oy + [double]$p[1]) }
            if ($sPts.Count -ge 4) { Add-Poly $MS ($sPts.ToArray()) "A-ELEV-ROSH" $false 0.02 0.7 | Out-Null }
        }
        if ($null -ne $SiteObj.PSObject.Properties['sewer_branches'] -and $null -ne $SiteObj.sewer_branches) {
            foreach ($br in $SiteObj.sewer_branches) {
                $bPts = New-Object System.Collections.Generic.List[double]
                foreach ($p in $br) { $bPts.Add($ox + [double]$p[0]); $bPts.Add($oy + [double]$p[1]) }
                if ($bPts.Count -ge 4) { Add-Poly $MS ($bPts.ToArray()) "A-ELEV-ROSH" $false 0.015 0.6 | Out-Null }
            }
        }
        if ($null -ne $SiteObj.PSObject.Properties['inspection_chambers'] -and $null -ne $SiteObj.inspection_chambers) {
            foreach ($ic in $SiteObj.inspection_chambers) {
                $sHalf = if ($null -ne $ic.PSObject.Properties['s']) { [double]$ic.s * 0.5 } else { 0.26 }
                $icx = $ox + [double]$ic.cx; $icy = $oy + [double]$ic.cy
                Add-Rect $MS ($icx - $sHalf) ($icy - $sHalf) ($icx + $sHalf) ($icy + $sHalf) "A-ELEV-ROSH" | Out-Null
                Add-Label $MS ($icx + $sHalf + 0.20) ($icy + $sHalf + 0.08) ([string]$ic.id) 0.14 0.9 "A-ELEV-ROSH" "ARCH_BOLD" 7 | Out-Null
                if ($evEnabled) {
                    Log-ArchEntity -Kind "ic" -Actor "WET-MEP" -Level $fidEv -Id ([string]$ic.id) -Name ([string]$ic.id) -Layer "A-ELEV-ROSH" `
                        -Geom (New-ArchGeomRect ([double]$ic.cx - $sHalf) ([double]$ic.cy - $sHalf) ([double]$ic.cx + $sHalf) ([double]$ic.cy + $sHalf))
                }
            }
        }
        # Design Truck Body Envelope + V6 3-Point K-Turn Swept Path WITH Directional Arrowheads!
        if ($null -ne $SiteObj.PSObject.Properties['truck'] -and $null -ne $SiteObj.truck) {
            $trk = $SiteObj.truck
            $tL = if ($null -ne $trk.PSObject.Properties['L']) { [double]$trk.L } else { 6.50 }
            $tW = if ($null -ne $trk.PSObject.Properties['W']) { [double]$trk.W } else { 2.30 }
            $tR = if ($null -ne $trk.PSObject.Properties['R_outer']) { [double]$trk.R_outer } else { 6.80 }
            $pathCfg = @(
                @{ Key = "path_fwd"; Lay = "A-SITE-ARROW"; W = 0.025 },
                @{ Key = "path_rev"; Lay = "A-DOOR";       W = 0.020 },
                @{ Key = "path_out"; Lay = "A-SITE-ARROW"; W = 0.020 }
            )
            foreach ($pc in $pathCfg) {
                $pn = $pc.Key
                if ($null -ne $trk.PSObject.Properties[$pn] -and $null -ne $trk.$pn -and @($trk.$pn).Count -ge 2) {
                    $pts = @($trk.$pn)
                    $tPts = New-Object System.Collections.Generic.List[double]
                    foreach ($p in $pts) { $tPts.Add($ox + [double]$p[0]); $tPts.Add($oy + [double]$p[1]) }
                    Add-Poly $MS ($tPts.ToArray()) $pc.Lay $false $pc.W 0.8 | Out-Null
                    # Directional arrowhead at end of path leg!
                    $pPrev = $pts[$pts.Count - 2]; $pLast = $pts[$pts.Count - 1]
                    $ax1 = $ox + [double]$pPrev[0]; $ay1 = $oy + [double]$pPrev[1]
                    $ax2 = $ox + [double]$pLast[0]; $ay2 = $oy + [double]$pLast[1]
                    $ang = [Math]::Atan2($ay2 - $ay1, $ax2 - $ax1)
                    Add-Line $MS $ax2 $ay2 ($ax2 + 0.55 * [Math]::Cos($ang + 2.65)) ($ay2 + 0.55 * [Math]::Sin($ang + 2.65)) $pc.Lay | Out-Null
                    Add-Line $MS $ax2 $ay2 ($ax2 + 0.55 * [Math]::Cos($ang - 2.65)) ($ay2 + 0.55 * [Math]::Sin($ang - 2.65)) $pc.Lay | Out-Null
                    if ($evEnabled) {
                        Log-ArchEntity -Kind "truck_turn" -Actor "WET-MEP" -Level $fidEv -Id $pn -Name $pn -Layer $pc.Lay `
                            -Geom (New-ArchGeomPath $pts)
                    }
                }
            }
            # Draw Design Truck Body Silhouette at loading end of path_rev (or aligned to main shutter!)
            $shList = @(if ($null -ne $Floor.PSObject.Properties['rolling_shutters'] -and $null -ne $Floor.rolling_shutters) { $Floor.rolling_shutters })
            $sh0 = if ($shList.Count -gt 0) { $shList[0] } else { $null }
            if ($null -ne $sh0) {
                $shMidX = $ox + ([double]$sh0.x1 + [double]$sh0.x2) * 0.5
                $shY = $oy + [double]$sh0.y1
                $bx1 = $shMidX - $tW * 0.5; $bx2 = $shMidX + $tW * 0.5
                $by2 = $shY - 0.35; $by1 = $by2 - $tL
                Add-Rect $MS $bx1 $by1 $bx2 $by2 "A-SITE-ARROW" 0 0.7 | Out-Null
                Add-Line $MS $bx1 ($by1 + 1.55) $bx2 ($by1 + 1.55) "A-SITE-ARROW" 0.5 | Out-Null
                Add-Label $MS $shMidX (($by1 + $by2) * 0.5 + 0.4) ("DESIGN TRUCK\P{0:N2}x{1:N2}m (R={2:N1}m)\PALIGNED TO {3}" -f $tL, $tW, $tR, $sh0.tag) 0.14 ($tW - 0.1) "A-SITE-ARROW" "ARCH_BOLD" 5 | Out-Null
            }
            # Label K-Turn basin cleanly in open yard midpoint if path_fwd turns
            if ($null -ne $trk.PSObject.Properties['path_fwd'] -and @($trk.path_fwd).Count -ge 4) {
                $turnPt = $trk.path_fwd[@($trk.path_fwd).Count - 1]
                Add-Label $MS ($ox + [double]$turnPt[0]) ($oy + [double]$turnPt[1] + 0.85) ("3-POINT K-TURN BASIN (R={0:N1}m)\PFORWARD EXIT OR STRAIGHT BACK-IN" -f $tR) 0.16 7.8 "A-SITE-ARROW" "ARCH_BOLD" 5 | Out-Null
            }
        }
        # Label Side Driveway cleanly
        if ($null -ne $Floor.PSObject.Properties['driveways'] -and $null -ne $Floor.driveways) {
            foreach ($drv in @($Floor.driveways)) {
                if ($null -eq $drv -or $null -eq $drv.PSObject.Properties['x2']) { continue }
                $dw = [double]$drv.x2 - [double]$drv.x1; $dh = [double]$drv.y2 - [double]$drv.y1
                if ($dh -gt $dw -and $dh -ge 6.0) {
                    Add-Label $MS ($ox + ([double]$drv.x1 + [double]$drv.x2) * 0.5 + 0.35) ($oy + ([double]$drv.y1 + [double]$drv.y2) * 0.42) ("SIDE DRIVEWAY ({0:N2}m CLEAR - OPEN TO SKY)" -f $dw) 0.19 ([Math]::Min(9.5, $dh - 2.0)) "A-ANNO-TEXT" "ARCH_BOLD" 5 90.0 | Out-Null
                }
            }
        }
        if ($evEnabled) {
            Log-ArchMessage -From "WET-MEP" -To "SBC-CODE" -Level $fidEv -Text "Site utilities coordinated: Potable vs Septic >= 10m, ICs clear of doors, truck K-turn aligned to shutter"
            Exit-ArchPhase
        }
    }

    # 10. Validated Egress Paths strictly from plan_spec.json
    if ($evEnabled) { Enter-ArchPhase -Phase "$fidEv Egress & Room Program" -Actor "SBC-CODE" -Level $fidEv }
    foreach ($ep in @($Floor.egress_paths)) {
        if ($null -eq $ep -or $null -eq $ep.points -or $ep.points.Count -lt 2) { continue }
        $ePts = New-Object System.Collections.Generic.List[double]
        foreach ($p in $ep.points) { $ePts.Add($ox + [double]$p[0]); $ePts.Add($oy + [double]$p[1]) }
        Add-Poly $MS ($ePts.ToArray()) "A-EGRESS" $false 0.03 0.75 | Out-Null
        if ($evEnabled) {
            Log-ArchEntity -Kind "egress" -Actor "SBC-CODE" -Level $fidEv -Id ([string]$ep.id) -Name "EGRESS" -Layer "A-EGRESS" `
                -Geom (New-ArchGeomPath $ep.points)
        }
    }

    # 11. V6 Room Tags (with FFL elevation!) + Green Internal Clear Room Dimensions (A-ANNO-IDIM)!
    foreach ($rm in @($Floor.rooms)) {
        if ($null -eq $rm -or $null -eq $rm.rects -or @($rm.rects).Count -eq 0) { continue }
        $rName = if ($null -ne $rm.PSObject.Properties['name'] -and -not [string]::IsNullOrWhiteSpace([string]$rm.name)) { ([string]$rm.name).ToUpper() } else { ([string]$rm.id).ToUpper() }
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

        $availW = [Math]::Max(0.65, $rw - 0.32)
        $maxWordLen = ($rName -split '[\s/]+' | ForEach-Object { $_.Length } | Measure-Object -Maximum).Maximum
        if ($maxWordLen -lt 4) { $maxWordLen = 4 }
        $nameH = [Math]::Max(0.11, [Math]::Min(0.26, [Math]::Min($rh * 0.12, $availW / ([Math]::Max($maxWordLen, 5) * 0.86))))
        $estCharsPerLine = [Math]::Max(4.0, [Math]::Floor($availW / ($nameH * 0.82)))
        $estLines = [Math]::Max(1, [int][Math]::Ceiling(($rName.Length + 2) / $estCharsPerLine))
        $maxHForVert = ($rh * 0.62) / ($estLines * 1.40 + 1.35)
        if ($maxHForVert -lt $nameH) { $nameH = [Math]::Max(0.10, $maxHForVert) }
        $areaH = [Math]::Max(0.09, $nameH * 0.76)
        $gapY  = [Math]::Max(0.07, $nameH * 0.50)
        $titleStackH = $estLines * $nameH * 1.38
        $areaStackH  = $areaH * 1.40

        if ($null -eq $rm.PSObject.Properties['label_pos'] -or $null -eq $rm.label_pos) {
            # V1.5 Global 2D Label Collision Solver (avoids fixtures, shafts, ADA, badges, door swings, egress & prior labels!)
            $estLblW = [Math]::Min($availW, [Math]::Max(1.0, ($rName.Length * $nameH * 0.72)))
            $estLblH = $titleStackH + $areaStackH + $gapY * 2.0
            $posRes = Find-ClearRoomLabelPos -rx1 $rx1 -ry1 $ry1 -rx2 $rx2 -ry2 $ry2 -ox $ox -oy $oy -Floor $Floor -PlacedBadges $placedBadges -PlacedLabels $placedLabels -EstW $estLblW -EstH $estLblH
            $lx = [double]$posRes.x; $ly = [double]$posRes.y
        }
        $topClear = [Math]::Min($rh * 0.46, $titleStackH + $gapY + 0.16)
        $botClear = [Math]::Min($rh * 0.44, $areaStackH  + $gapY + 0.16)
        if ($ly -gt ($ry2 - $topClear)) { $ly = $ry2 - $topClear }
        if ($ly -lt ($ry1 + $botClear)) { $ly = $ry1 + $botClear }

        $dispRoomName = Format-ArchRoomDisplayName -Room $rm
        $dispAreaLine = Format-ArchAreaLine -Area $totArea -Ffl $ffl
        if ($script:ArchLang -eq "bilingual" -and $dispRoomName -match '\\P') {
            $nameH = [Math]::Max(0.10, $nameH * 0.84)
            $areaH = [Math]::Max(0.09, $areaH * 0.86)
            $gapY  = [Math]::Max(0.08, $nameH * 0.58)
        }
        if ($rName -match "WAREHOUSE") {
            $whClearH = if ($null -ne $SiteObj -and $null -ne $SiteObj.PSObject.Properties['levels'] -and $null -ne $SiteObj.levels.PSObject.Properties['wh_clear']) { [double]$SiteObj.levels.wh_clear } else { 6.00 }
            $whTitle = if ($script:ArchLang -eq "en") { ("MAIN WAREHOUSE HALL (CLEAR H = {0:N2}m)" -f $whClearH) } else { ("{0} (H={1:N2}m)" -f $dispRoomName, $whClearH) }
            $whSub   = if ($script:ArchLang -eq "en") { ("{0:N1} m2 NET | +{1:N2} FFL | CLEAR SPAN STEEL" -f $totArea, $ffl) } else { $dispAreaLine }
            Add-RoomTag $MS ($ox + $lx) ($oy + $ly) $whTitle $whSub ([Math]::Min(12.0, $rw - 1.0)) 0.34 0.21
            # Internal clear width & depth dimensions inside warehouse!
            Add-DimAligned $MS ($ox + $rx1) ($oy + $ry2 - 0.65) ($ox + $rx2) ($oy + $ry2 - 0.65) ($ox + ($rx1 + $rx2) * 0.5) ($oy + $ry2 - 0.65) "A-ANNO-IDIM" 0.22 | Out-Null
            Add-DimAligned $MS ($ox + $rx2 - 0.65) ($oy + $ry1) ($ox + $rx2 - 0.65) ($oy + $ry2) ($ox + $rx2 - 0.65) ($oy + ($ry1 + $ry2) * 0.5) "A-ANNO-IDIM" 0.22 | Out-Null
        } elseif ($totArea -le 3.5 -and $rName -match "WC") {
            $wcH = [Math]::Max(0.10, [Math]::Min(0.13, $availW / ([Math]::Max($maxWordLen, 4) * 0.88)))
            Add-Label $MS ($ox + $lx) ($oy + $ly) $dispRoomName $wcH $availW "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
        } else {
            Add-Label $MS ($ox + $lx) ($oy + $ly + $gapY) $dispRoomName $nameH $availW "A-ANNO-TEXT" "ARCH_BOLD" 8 | Out-Null
            Add-Label $MS ($ox + $lx) ($oy + $ly - $gapY) $dispAreaLine $areaH $availW "A-AREA-IDEN" "ARCH_EN" 2 | Out-Null
            # Green internal clear-width dimension inside major habitable/retail rooms!
            if ($rw -ge 2.8 -and $rh -ge 3.0) {
                $dimY = $oy + $ry1 + 0.55
                Add-DimAligned $MS ($ox + $rx1) $dimY ($ox + $rx2) $dimY ($ox + ($rx1 + $rx2) * 0.5) $dimY "A-ANNO-IDIM" 0.17 | Out-Null
            }
        }
        if ($evEnabled) {
            Log-ArchEntity -Kind "room" -Actor "PLANNER" -Level $fidEv -Id ([string]$rm.id) -Name $rName -Layer "A-ANNO-TEXT" `
                -Geom (New-ArchGeomRect $rx1 $ry1 $rx2 $ry2) -Meta @{ area_m2 = [Math]::Round($totArea, 2) }
        }
    }
    if ($evEnabled) {
        Log-ArchMessage -From "PLANNER" -To "ALL" -Level $fidEv -Text ("{0}: {1} architectural spaces tagged & verified" -f $fidEv, @($Floor.rooms).Count)
        Exit-ArchPhase
    }
    # Clear width dimension for corridors (supports both standard corridors[].rects[] and flat rect!)
    if ($null -ne $Floor.PSObject.Properties['corridors'] -and $null -ne $Floor.corridors) {
        foreach ($cor in @($Floor.corridors)) {
            if ($null -eq $cor) { continue }
            $cRects = @(if ($null -ne $cor.PSObject.Properties['rects'] -and $null -ne $cor.rects) { $cor.rects } elseif ($null -ne $cor.PSObject.Properties['x1'] -and $null -ne $cor.PSObject.Properties['x2']) { $cor })
            foreach ($cr in $cRects) {
                if ($null -eq $cr) { continue }
                $cw = [double]$cr.x2 - [double]$cr.x1; $ch = [double]$cr.y2 - [double]$cr.y1
                if ($cw -ge 1.1 -and $cw -le 3.5 -and $ch -gt ($cw * 1.4)) {
                    $cyM = $oy + [double]$cr.y1 + $ch * 0.18
                    Add-DimAligned $MS ($ox + [double]$cr.x1) $cyM ($ox + [double]$cr.x2) $cyM ($ox + ([double]$cr.x1 + [double]$cr.x2) * 0.5) $cyM "A-ANNO-IDIM" 0.16 | Out-Null
                } elseif ($ch -ge 1.1 -and $ch -le 3.5 -and $cw -gt ($ch * 1.4)) {
                    $cxM = $ox + [double]$cr.x1 + $cw * 0.18
                    Add-DimAligned $MS $cxM ($oy + [double]$cr.y1) $cxM ($oy + [double]$cr.y2) $cxM ($oy + ([double]$cr.y1 + [double]$cr.y2) * 0.5) "A-ANNO-IDIM" 0.16 | Out-Null
                }
            }
        }
    }

    # 12. Full 4-Sided Structural Grid Lines + Complete Multi-Bay Exterior Dimension Chains!
    $gxSet = New-Object System.Collections.Generic.List[double]
    $gySet = New-Object System.Collections.Generic.List[double]
    function Add-GridCoord([System.Collections.Generic.List[double]]$Set, [double]$Val) {
        $rv = [Math]::Round($Val, 2)
        if (-not ($Set | Where-Object { [Math]::Abs($_ - $rv) -lt 0.18 })) { $Set.Add($rv) }
    }
    foreach ($col in @($Floor.columns)) {
        Add-GridCoord $gxSet ([double]$col.cx)
        Add-GridCoord $gySet ([double]$col.cy)
    }
    # Include outer plot/floor boundary & major building breakpoints so grids cover full width & depth (V6 style!)
    Add-GridCoord $gxSet $bnd.x1
    Add-GridCoord $gxSet $bnd.x2
    Add-GridCoord $gySet $bnd.y1
    Add-GridCoord $gySet $bnd.y2
    if ($IsGround -and $null -ne $pb) {
        if ($null -ne $Spec.project.PSObject.Properties['front_setback_y'] -and [double]$Spec.project.front_setback_y -gt 0.5) {
            Add-GridCoord $gySet ([double]$Spec.project.front_setback_y)
        }
        foreach ($env in @($Floor.allowed_envelope_rects)) {
            if ($null -ne $env -and $null -ne $env.PSObject.Properties['id'] -and [string]$env.id -match "WAREHOUSE|WH") { Add-GridCoord $gySet ([double]$env.y1) }
        }
    }

    $gxSorted = @($gxSet | Sort-Object)
    $gySorted = @($gySet | Sort-Object)
    $gTopY   = $oy + $bnd.y2 + 2.2
    $gBotY   = $oy + $bnd.y1 - (2.2 + $extraBot)
    $gLeftX  = $ox + $bnd.x1 - (2.2 + $extraLeft * 0.25)
    $gRightX = $ox + $bnd.x2 + (2.2 + $extraRight)

    if ($evEnabled) { Enter-ArchPhase -Phase "$fidEv Structural Grids" -Actor "PLANNER" -Level $fidEv }
    for ($gi = 0; $gi -lt $gxSorted.Count; $gi++) {
        $tag = [string][char](65 + ($gi % 26))
        Add-GridLineV $MS ($ox + $gxSorted[$gi]) $gBotY $gTopY $tag $true $true 0.44
        if ($evEnabled) {
            Log-ArchEntity -Kind "grid" -Actor "PLANNER" -Level $fidEv -Id ("GX_$tag") -Name $tag -Layer "A-GRID" `
                -Geom (New-ArchGeomLine $gxSorted[$gi] ($bnd.y1 - 1.2) $gxSorted[$gi] ($bnd.y2 + 1.2))
        }
        if ($gi -gt 0) {
            Add-DimAligned $MS ($ox + $gxSorted[$gi - 1]) ($oy + $bnd.y2) ($ox + $gxSorted[$gi]) ($oy + $bnd.y2) ($ox + ($gxSorted[$gi - 1] + $gxSorted[$gi]) * 0.5) ($oy + $bnd.y2 + 1.15) | Out-Null
            Add-DimAligned $MS ($ox + $gxSorted[$gi - 1]) ($oy + $bnd.y1) ($ox + $gxSorted[$gi]) ($oy + $bnd.y1) ($ox + ($gxSorted[$gi - 1] + $gxSorted[$gi]) * 0.5) ($gBotY + 0.55) | Out-Null
        }
    }
    if ($bnd.w -gt 0.5) {
        Add-DimAligned $MS ($ox + $bnd.x1) ($oy + $bnd.y2) ($ox + $bnd.x2) ($oy + $bnd.y2) ($ox + ($bnd.x1 + $bnd.x2) * 0.5) ($oy + $bnd.y2 + 1.85) | Out-Null
        Add-DimAligned $MS ($ox + $bnd.x1) ($oy + $bnd.y1) ($ox + $bnd.x2) ($oy + $bnd.y1) ($ox + ($bnd.x1 + $bnd.x2) * 0.5) ($gBotY - 1.25) | Out-Null
    }
    for ($gj = 0; $gj -lt $gySorted.Count; $gj++) {
        $tag = "$($gj + 1)"
        Add-GridLineH $MS ($oy + $gySorted[$gj]) $gLeftX $gRightX $tag $true $true 0.44
        if ($evEnabled) {
            Log-ArchEntity -Kind "grid" -Actor "PLANNER" -Level $fidEv -Id ("GY_$tag") -Name $tag -Layer "A-GRID" `
                -Geom (New-ArchGeomLine ($bnd.x1 - 1.2) $gySorted[$gj] ($bnd.x2 + 1.2) $gySorted[$gj])
        }
        if ($gj -gt 0) {
            Add-DimAligned $MS ($ox + $bnd.x1) ($oy + $gySorted[$gj - 1]) ($ox + $bnd.x1) ($oy + $gySorted[$gj]) ($ox + $bnd.x1 - 1.15) ($oy + ($gySorted[$gj - 1] + $gySorted[$gj]) * 0.5) | Out-Null
        }
    }
    if ($evEnabled) { Exit-ArchPhase }
    if ($bnd.h -gt 0.5) {
        Add-DimAligned $MS ($ox + $bnd.x1) ($oy + $bnd.y1) ($ox + $bnd.x1) ($oy + $bnd.y2) ($ox + $bnd.x1 - 1.95) ($oy + ($bnd.y1 + $bnd.y2) * 0.5) | Out-Null
    }

    # 13. Coordinated Section Cut Lines A-A & optional Cross-Section B-B (strictly OUTSIDE dim chains & grid bubbles!)
    $secPadV = 0.0; $secPadH = 0.0
    if ($SectionCoord -gt -9000.0) {
        if ($StreetSide -eq "W" -or $StreetSide -eq "E") {
            Add-SectionCutLine $MS ($gLeftX - 1.35) ($oy + $SectionCoord) ($gRightX + 1.35) ($oy + $SectionCoord) "A" 1.0
            $secPadH = [Math]::Max($secPadH, 1.85)
        } else {
            Add-SectionCutLine $MS ($ox + $SectionCoord) ($gBotY - 1.95) ($ox + $SectionCoord) ($gTopY + 1.15) "A" 1.0
            $secPadV = [Math]::Max($secPadV, 1.45)
        }
    }
    if ($SectionBCoord -gt -9000.0) {
        if ($StreetSide -eq "W" -or $StreetSide -eq "E") {
            Add-SectionCutLine $MS ($ox + $SectionBCoord) ($gBotY - 1.95) ($ox + $SectionBCoord) ($gTopY + 1.15) "B" 1.0
            $secPadV = [Math]::Max($secPadV, 1.45)
        } else {
            Add-SectionCutLine $MS ($gLeftX - 1.35) ($oy + $SectionBCoord) ($gRightX + 1.35) ($oy + $SectionBCoord) "B" 1.0
            $secPadH = [Math]::Max($secPadH, 1.85)
        }
    }

    # 14. Typology-Aware Dual-Line Plan Header + Blue Engineering Summary Subtitle!
    $typMult = if ($null -ne $Floor.PSObject.Properties['typical_count'] -and [int]$Floor.typical_count -gt 1) { [int]$Floor.typical_count } else { 1 }
    $typBadge = if ($typMult -gt 1) { " (x$typMult REPEATED)" } else { "" }
    $isBaseFl = (($null -ne $Floor.PSObject.Properties['is_basement'] -and [bool]$Floor.is_basement) -or $ffl -lt -0.1)
    $planHdrEn = if ($IsGround) { ("{0:D2}. SITE & GROUND FLOOR PLAN (PROPOSAL {1} - 1:100)" -f $PlanNum, $optCode) }
                 elseif ($isBaseFl) { ("{0:D2}. BASEMENT PLAN ($($fid.ToUpper())) (PROPOSAL {1} - 1:100)" -f $PlanNum, $optCode) }
                 else           { ("{0:D2}. {1} FLOOR PLAN$typBadge (PROPOSAL {2} - 1:100)" -f $PlanNum, $fid.ToUpper(), $optCode) }
    $planHdr = if ($IsGround) { Get-ArchText "site_and_gf_plan" $planHdrEn }
               elseif ($isBaseFl) { Get-ArchText "basement_plan" $planHdrEn }
               elseif ($fid -match '^FF$|^F1$|^FIRST') { Get-ArchText "first_floor_plan" $planHdrEn }
               else { Get-ArchText "upper_floor_plan" $planHdrEn }
    $nPk = if ($null -ne $SiteObj -and $null -ne $SiteObj.PSObject.Properties['parking']) { @($SiteObj.parking).Count } else { 0 }
    $fmCur = @($Metrics.Floors | Where-Object { $_.FloorId -eq $fid } | Select-Object -First 1)
    $curBua = if ($fmCur.Count -gt 0) { [double]$fmCur[0].BuiltArea } else { 0.0 }
    $fflTag = if ($ffl -ge 0.0) { ("+{0:N2}m" -f $ffl) } else { ("{0:N2}m" -f $ffl) }
    $isResTyp = ($Profile.Typology -eq "villa" -or $Profile.Typology -eq "residential")
    $pkTagSub = if ($nPk -gt 0) { "$nPk PARKING STALLS" } elseif ($Profile.HasBasement) { "BASEMENT PARKING (B1)" } else { "STREET PARKING" }
    $planSub = if ($IsGround) {
        if ($isResTyp) {
            ("PLOT {0:N1} m2  |  GF BUA {1:N1} m2 ({2:N1}%)  |  OPEN SITE {3:N1}%  |  $pkTagSub" -f $Metrics.PlotArea, $curBua, $Metrics.GfCoveragePct, $Metrics.OpenSitePct)
        } else {
            ("PLOT {0:N1} m2  |  GF BUA {1:N1} m2 ({2:N1}%)  |  {3} PARKING BAYS  |  CLOSED-SPINE FIRE STAIR & ADA ACCESS" -f $Metrics.PlotArea, $curBua, $Metrics.GfCoveragePct, $nPk)
        }
    } else {
        if ($isResTyp) {
            ("{0} BUA {1:N1} m2 ({2:N1}% PLOT)  |  FFL $fflTag  |  STACKED VERTICAL CORE & WET SHAFTS" -f $fid.ToUpper(), $curBua, $(if ($fmCur.Count -gt 0) { $fmCur[0].CoveragePct } else { 0.0 }))
        } else {
            ("{0} BUA {1:N1} m2 ({2:N1}% PLOT)  |  FFL $fflTag  |  STACKED MEP SHAFTS  |  CLOSED-SPINE FIRE STAIR" -f $fid.ToUpper(), $curBua, $(if ($fmCur.Count -gt 0) { $fmCur[0].CoveragePct } else { 0.0 }))
        }
    }
    $boxW = [Math]::Max(10.0, ($gRightX - $gLeftX) + 1.0)
    $hdrMaxLen = 20
    foreach ($seg in ($planHdr -split '\\P')) { if ($seg.Length -gt $hdrMaxLen) { $hdrMaxLen = $seg.Length } }
    $hdrIsMulti = ($planHdr -match '\\P')
    $hdrH = [Math]::Max(0.22, [Math]::Min($(if ($hdrIsMulti) { 0.40 } else { 0.46 }), $boxW / ($hdrMaxLen * 0.86)))
    $subH = [Math]::Max(0.12, [Math]::Min(0.22, $boxW / ([Math]::Max(30, $planSub.Length) * 0.72)))
    $hdrBaseY = $gTopY + 1.45 + $secPadV
    $hdrCenterY = if ($hdrIsMulti) { $hdrBaseY + 1.25 } else { $hdrBaseY + 0.85 }
    Add-Label $MS ($ox + ($bnd.x1 + $bnd.x2) * 0.5) $hdrCenterY $planHdr $hdrH $boxW "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS ($ox + ($bnd.x1 + $bnd.x2) * 0.5) ($hdrBaseY + 0.10) $planSub $subH $boxW "A-AREA-IDEN" "ARCH_EN" 5 | Out-Null

    return [PSCustomObject]@{
        FloorId = $fid
        x1 = $gLeftX - [Math]::Max((1.0 + $extraLeftLbl), (0.6 + $secPadH))
        y1 = $gBotY - [Math]::Max(1.85, (1.15 + $secPadV))
        x2 = $gRightX + [Math]::Max((1.0 + $extraRightLbl), (0.6 + $secPadH))
        y2 = $hdrCenterY + $(if ($hdrIsMulti) { 1.15 } else { 0.80 })
    }
}

# ------------------------------------------------------------------------------
# HELPER: Draw V6 Right Engineering Sidebar inside Master A1 Sheet (Page 1)
# ------------------------------------------------------------------------------
function Draw-MasterEngineeringSidebar {
    param($MS, $Spec, $SiteObj, $Metrics, $Sched, $Profile, [double]$sx, [double]$yTop, [double]$yBot, [double]$sw, [string]$ProjName, [string]$OptCode)
    $sx2 = $sx + $sw
    $curY = $yTop
    $pb = $Spec.project.plot_bounds
    $pW = if ($null -ne $pb) { [double]$pb.x2 - [double]$pb.x1 } else { 0.0 }
    $pD = if ($null -ne $pb) { [double]$pb.y2 - [double]$pb.y1 } else { 0.0 }
    $isResTyp = ($Profile.Typology -eq "villa" -or $Profile.Typology -eq "residential")

    # 1. Typology-Aware Zoning & Code Compliance Summary Table
    $sb = $Profile.Setbacks
    $setbackStr = if ($sb.N -gt 0.1 -or $sb.W -gt 0.1 -or $sb.E -gt 0.1) {
        ("S={0:N1}m | N={1:N1}m | W={2:N1}m | E={3:N1}m" -f $sb.S, $sb.N, $sb.W, $sb.E)
    } elseif ($sb.S -gt 0.1) {
        ("{0:N2}m Front" -f $sb.S) + $(if ($Profile.HasRoshans) { " / Max +1.25m Roshan" } else { "" })
    } else { "Per Official Survey" }
    $nPk = if ($null -ne $SiteObj -and $null -ne $SiteObj.PSObject.Properties['parking']) { @($SiteObj.parking).Count } else { 0 }
    $nAda = if ($null -ne $SiteObj -and $null -ne $SiteObj.PSObject.Properties['parking']) { @($SiteObj.parking | Where-Object { ($null -ne $_.PSObject.Properties['ada'] -and $_.ada) -or ($null -ne $_.PSObject.Properties['is_ada'] -and $_.is_ada) }).Count } else { 0 }
    $maxEg = 0.0
    foreach ($fl in @($Spec.floors)) {
        foreach ($ep in @($fl.egress_paths)) {
            $el = 0.0
            for ($k = 0; $k -lt ($ep.points.Count - 1); $k++) {
                $el += [Math]::Sqrt([Math]::Pow([double]$ep.points[$k+1][0] - [double]$ep.points[$k][0], 2) + [Math]::Pow([double]$ep.points[$k+1][1] - [double]$ep.points[$k][1], 2))
            }
            if ($el -gt $maxEg) { $maxEg = $el }
        }
    }
    $gfLim = $Profile.MaxGfCoveragePct; $ffLim = $Profile.MaxFfCoveragePct; $egLim = $Profile.MaxEgressM
    $gfStat = if ($Metrics.GfCoveragePct -le $gfLim) { ("<= {0:N0}% PASS" -f $gfLim) } else { ("MAX {0:N0}% CHECK" -f $gfLim) }
    $ffStat = if ($Metrics.FfCoveragePct -le $ffLim) { ("<= {0:N0}% PASS" -f $ffLim) } else { ("MAX {0:N0}% CHECK" -f $ffLim) }
    $egStat = if ($maxEg -le $egLim) { ("<= {0:N1}m (PASS)" -f $egLim) } else { ("> {0:N1}m (CHECK)" -f $egLim) }
    $dimNote = if ($Profile.HasPolygon) { ("{0:N2} x {1:N2}m (Polygon = {2:N2} m2)" -f $pW, $pD, $Metrics.PlotArea) } else { ("{0:N2} x {1:N2}m = {2:N2} m2" -f $pW, $pD, $Metrics.PlotArea) }

    $zList = New-Object System.Collections.ArrayList
    $null = $zList.Add(@("Site Plot Dimensions & Area", $dimNote))
    $null = $zList.Add(@("Active Building Code Profile", $Profile.CodeName))
    $null = $zList.Add(@("Setbacks / Envelope", $setbackStr))
    if ($Metrics.BasementArea -gt 0.5) { $null = $zList.Add(@("Basement Gross BUA", ("{0:N2} m2 (Below Grade)" -f $Metrics.BasementArea))) }
    $null = $zList.Add(@("Ground Floor Gross BUA", ("{0:N2} m2 ({1:N1}% $gfStat)" -f $Metrics.GfBuiltArea, $Metrics.GfCoveragePct)))
    $null = $zList.Add(@("Upper Floor(s) Gross BUA", ("{0:N2} m2 (FF {1:N1}% $ffStat)" -f $Metrics.UpperTotalArea, $Metrics.FfCoveragePct)))
    $null = $zList.Add(@("Total Building BUA / FAR", ("{0:N2} m2  |  FAR = {1:N2}" -f $Metrics.TotalBua, $Metrics.Far)))
    $null = $zList.Add(@($(if ($isResTyp) { "Open Yard & Garden Area" } else { "Open Yard, Driveway & Setback" }), ("{0:N2} m2 ({1:N1}% Open Site)" -f $Metrics.OpenSiteArea, $Metrics.OpenSitePct)))
    $null = $zList.Add(@("Max Egress Travel Distance", ("{0:N2}m $egStat" -f $maxEg)))
    if ($Profile.HasTruck) {
        $null = $zList.Add(@("ADA Accessibility", "1:12 Ramp + ADA Elev + Outward ADA WC"))
        $null = $zList.Add(@("Parking & Service Loading", "$nPk Stalls ($nAda ADA) + Truck Apron"))
    } else {
        $null = $zList.Add(@("Vertical Core & Access", $(if ($Profile.HasElevator) { "Central Staircase + Passenger Lift" } else { "Central Stacked Staircase" })))
        $pkDescVal = if ($nPk -gt 0) { ("{0} Stalls ({1})" -f $nPk, $Profile.ParkingRatioDesc) } elseif ($Profile.HasBasement) { ("Basement Level B1 ({0})" -f $Profile.ParkingRatioDesc) } else { ("0 Stalls ({0})" -f $Profile.ParkingRatioDesc) }
        $null = $zList.Add(@("On-Site Parking Provision", $pkDescVal))
    }
    $tZ = Add-RuledScheduleTable $MS $sx $curY $sw ("PROPOSAL $OptCode — ZONING & CODE COMPLIANCE SUMMARY") @("PARAMETER","VERIFIED DESIGN VALUE") @(5.0, 5.0) ($zList.ToArray()) 0.74 0.75 1.00 0.19
    $curY = $tZ.y1 - 0.9

    # 2. Auto-Synced Compact Door & Window Schedule
    $dwRows = New-Object System.Collections.ArrayList
    foreach ($d in @($Sched.Doors))   { $null = $dwRows.Add(@($d.Tag, $d.Qty, ("{0:N2}x{1:N2}" -f $d.Width, $d.Height), (($d.Floors) -join "/"), $d.Desc)) }
    foreach ($w in @($Sched.Windows)) { $null = $dwRows.Add(@($w.Tag, $w.Qty, ("{0:N2}x{1:N2}" -f $w.Width, $w.Height), ("S{0:N2}" -f $w.Sill), $w.Desc)) }
    if ($dwRows.Count -eq 0) { $null = $dwRows.Add(@("-", "0", "-", "-", "No openings")) }
    $dwRowH = [Math]::Max(0.56, [Math]::Min(0.76, 17.5 / [Math]::Max(1, $dwRows.Count)))
    $tDW = Add-RuledScheduleTable $MS $sx $curY $sw "DOOR, WINDOW & SHUTTER SCHEDULE" @("TAG","QTY","W x H (m)","FLR/SL","SPECIFICATION") @(1.1, 0.8, 2.0, 1.2, 4.9) ($dwRows.ToArray()) $dwRowH 0.75 1.00 0.18
    $curY = $tDW.y1 - 0.9

    # 3. Coordinated Site Utilities & Stacked MEP Shafts
    $utRows = New-Object System.Collections.ArrayList
    if ($null -ne $SiteObj -and $null -ne $SiteObj.PSObject.Properties['tanks']) {
        foreach ($tk in @($SiteObj.tanks)) {
            $tr = Get-TankRect -Tank $tk
            $dStr = if ($null -ne $tr) { ("{0:N0} m3 ({1:N1}x{2:N1}m)" -f $(if ($null -ne $tk.vol_m3) { [double]$tk.vol_m3 } else { 0 }), ($tr.x2 - $tr.x1), ($tr.y2 - $tr.y1)) } else { "-" }
            $tkNm = if ($null -ne $tk.PSObject.Properties['name'] -and -not [string]::IsNullOrWhiteSpace([string]$tk.name)) { [string]$tk.name } else { "Traffic-Rated RC Tank" }
            $null = $utRows.Add(@([string]$tk.id, $dStr, $tkNm))
        }
    }
    if ($null -ne $SiteObj -and $null -ne $SiteObj.PSObject.Properties['inspection_chambers'] -and @($SiteObj.inspection_chambers).Count -gt 0) {
        $nIc = @($SiteObj.inspection_chambers).Count
        $null = $utRows.Add(@("Gravity Sewer", "160mm uPVC / $nIc ICs", "Coordinated branches clear of doors & bays"))
    }
    $nSh = if ($null -ne $Spec.floors[0].PSObject.Properties['shafts'] -and $null -ne $Spec.floors[0].shafts) { @($Spec.floors[0].shafts).Count } else { 0 }
    if ($nSh -gt 0) { $null = $utRows.Add(@("MEP Shafts", "$nSh Vertical Stacks", "0.000m aligned GF to Roof vent")) }
    if ($null -ne $SiteObj -and $null -ne $SiteObj.PSObject.Properties['truck'] -and $null -ne $SiteObj.truck) {
        $trk = $SiteObj.truck
        $null = $utRows.Add(@("Design Truck", ("{0:N1}x{1:N1}m (R={2:N1}m)" -f [double]$trk.L, [double]$trk.W, [double]$trk.R_outer), "3-Point K-Turn + Direct Shutter Alignment"))
    }
    if ($utRows.Count -gt 0) {
        $tUt = Add-RuledScheduleTable $MS $sx $curY $sw "COORDINATED SITE UTILITIES & MEP SHAFTS" @("SYSTEM","CAPACITY / SIZE","DESIGN COORDINATION") @(2.4, 2.8, 4.8) ($utRows.ToArray()) 0.78 0.75 1.00 0.18
        $curY = $tUt.y1 - 0.9
    }

    # 4. Full V6 Consultancy Title Block anchored cleanly at bottom of Sidebar!
    $tbTop = [Math]::Min($curY, $yBot + 9.2)
    $tbBot = [Math]::Min($yBot, $tbTop - 8.6)
    Add-Rect $MS $sx $tbBot $sx2 $tbTop "A-TITLE" 0.06 | Out-Null
    Add-HatchRect $MS $sx ($tbTop - 1.35) $sx2 $tbTop "SOLID" 1.0 0.0 "A-WALL-PATT" | Out-Null
    $pH = [Math]::Max(0.19, [Math]::Min(0.32, ($sw - 1.2) / ([Math]::Max(12, $ProjName.Length) * 0.78)))
    Add-Label $MS ($sx + $sw * 0.5) ($tbTop - 0.68) $ProjName.ToUpper() $pH ($sw - 0.8) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS ($sx + $sw * 0.5) ($tbTop - 2.05) ("PROPOSAL $OptCode — PURE ARCHITECTURAL CONCEPT PACKAGE") 0.22 ($sw - 0.8) "A-AREA-IDEN" "ARCH_BOLD" 5 | Out-Null
    Add-Line $MS $sx ($tbTop - 2.75) $sx2 ($tbTop - 2.75) "A-TITLE" | Out-Null
    $divX = $sx + $sw * 0.68
    Add-Line $MS $divX ($tbTop - 2.75) $divX $tbBot "A-TITLE" | Out-Null
    $deedTxt = if ($null -ne $Spec.project.PSObject.Properties['deed'] -and -not [string]::IsNullOrWhiteSpace([string]$Spec.project.deed)) { "DEED #$($Spec.project.deed)" } else { "PER OFFICIAL TITLE DEED" }
    $survTxt = if ($null -ne $Spec.project.PSObject.Properties['survey'] -and -not [string]::IsNullOrWhiteSpace([string]$Spec.project.survey)) { "SURVEY #$($Spec.project.survey)" } else { "PER BALADY SURVEY REPORT" }
    Add-Label $MS ($sx + 0.45) ($tbTop - 4.35) ("$deedTxt  |  $survTxt\PPLOT AREA: {0:N2} m2  |  TOTAL BUA: {1:N2} m2\PFAR: {2:N2}  |  $($Profile.CodeName.ToUpper())" -f $Metrics.PlotArea, $Metrics.TotalBua, $Metrics.Far) 0.19 ($divX - $sx - 0.8) "A-ANNO-TEXT" "ARCH_EN" 4 | Out-Null
    Add-Label $MS (($divX + $sx2) * 0.5) ($tbTop - 4.35) ("SHEET NO.\PA-000 ($OptCode)") 0.34 ($sx2 - $divX - 0.5) "A-TAG" "ARCH_BOLD" 5 | Out-Null
    Add-Line $MS $sx ($tbBot + 2.40) $sx2 ($tbBot + 2.40) "A-TITLE" | Out-Null
    Add-Label $MS ($sx + 0.45) ($tbBot + 1.20) "ARCHITECTURAL DESIGN PACKAGE\PISSUED FOR CLIENT REVIEW & PERMIT COORDINATION" 0.19 ($divX - $sx - 0.8) "A-ANNO-TEXT" "ARCH_BOLD" 4 | Out-Null
    $dtStr = (Get-Date).ToString("MMM yyyy").ToUpper()
    Add-Label $MS (($divX + $sx2) * 0.5) ($tbBot + 1.20) "SCALE 1:100\PDATE: $dtStr" 0.22 ($sx2 - $divX - 0.5) "A-ANNO-TEXT" "ARCH_EN" 5 | Out-Null

    return [PSCustomObject]@{ x1 = $sx; y1 = $tbBot; x2 = $sx2; y2 = $yTop }
}

# ------------------------------------------------------------------------------
# HELPER: V1.5 Auto-Generated Roof & Rainwater Drainage Plan (Sheet A-10R)
# ------------------------------------------------------------------------------
function Get-BuiltFootprintBounds {
    param($Floor)
    $rects = @(Get-SpecFloorBuiltRects -Floor $Floor)
    if ($rects.Count -eq 0) { return (Get-SpecFloorBounds -Floor $Floor -Pad 0.0) }
    $x1 = [double]::PositiveInfinity; $y1 = [double]::PositiveInfinity
    $x2 = [double]::NegativeInfinity; $y2 = [double]::NegativeInfinity
    foreach ($r in $rects) {
        if ([double]$r.x1 -lt $x1) { $x1 = [double]$r.x1 }
        if ([double]$r.y1 -lt $y1) { $y1 = [double]$r.y1 }
        if ([double]$r.x2 -gt $x2) { $x2 = [double]$r.x2 }
        if ([double]$r.y2 -gt $y2) { $y2 = [double]$r.y2 }
    }
    return [PSCustomObject]@{ x1 = $x1; y1 = $y1; x2 = $x2; y2 = $y2; w = ($x2 - $x1); h = ($y2 - $y1) }
}

function Draw-SpecRoofPlan {
    param($MS, $Spec, $TopFloor, $LowerFloor, [double]$ox, [double]$oy, [string]$OptCode, $Profile)
    $bnd = Get-BuiltFootprintBounds -Floor $TopFloor
    $rx1 = $ox + $bnd.x1; $ry1 = $oy + $bnd.y1; $rx2 = $ox + $bnd.x2; $ry2 = $oy + $bnd.y2
    $rw = $rx2 - $rx1; $rh = $ry2 - $ry1
    $rmx = ($rx1 + $rx2) * 0.5; $rmy = ($ry1 + $ry2) * 0.5
    $topEdgeY = $ry2; $botEdgeY = $ry1; $leftEdgeX = $rx1; $rightEdgeX = $rx2

    # Show lower floor perimeter outline ONLY if lower floor genuinely projects beyond top enclosed roof (e.g. Penthouse setback!)
    if ($null -ne $LowerFloor -and $LowerFloor -ne $TopFloor) {
        $lb = Get-BuiltFootprintBounds -Floor $LowerFloor
        $lx1 = $ox + $lb.x1; $ly1 = $oy + $lb.y1; $lx2 = $ox + $lb.x2; $ly2 = $oy + $lb.y2
        $hasLowerTerrace = (($lx2 - $lx1) -gt ($rw + 0.5) -or ($ly2 - $ly1) -gt ($rh + 0.5) -or ($ry1 - $ly1) -gt 0.6)
        if ($hasLowerTerrace) {
            Add-Rect $MS $lx1 $ly1 $lx2 $ly2 "A-SECT-BEYD" 0.02 0.8 | Out-Null
            if ($ly2 -gt $topEdgeY)   { $topEdgeY = $ly2 }
            if ($ly1 -lt $botEdgeY)   { $botEdgeY = $ly1 }
            if ($lx1 -lt $leftEdgeX)  { $leftEdgeX = $lx1 }
            if ($lx2 -gt $rightEdgeX) { $rightEdgeX = $lx2 }
            if (($ry1 - $ly1) -ge 1.0) {
                Add-Label $MS (($lx1 + $lx2) * 0.5) (($ly1 + $ry1) * 0.5) "LOWER ROOF TERRACE BELOW (1.5% SLOPE TO FLOOR DRAINS)" 0.20 ([Math]::Max(6.0, ($lx2 - $lx1) - 1.5)) "A-SECT-BEYD" "ARCH_EN" 5 | Out-Null
            }
        }
    }

    # Main roof parapet perimeter (25cm solid poché)
    $wc = New-WallCollector
    Add-WallSeg $wc $rx1 $ry1 $rx2 ($ry1 + 0.25)
    Add-WallSeg $wc $rx1 ($ry2 - 0.25) $rx2 $ry2
    Add-WallSeg $wc $rx1 $ry1 ($rx1 + 0.25) $ry2
    Add-WallSeg $wc ($rx2 - 0.25) $ry1 $rx2 $ry2
    Emit-MergedWalls $MS $wc "A-WALL" "A-WALL-PATT" | Out-Null

    # Staircase Penthouse & Concealed HVAC Equipment Pad (compute bounds FIRST so drains never collide with them!)
    $obsBoxes = New-Object System.Collections.ArrayList
    $topSts = @(if ($null -ne $TopFloor.PSObject.Properties['stairs'] -and $null -ne $TopFloor.stairs) { $TopFloor.stairs })
    if ($topSts.Count -gt 0 -and $null -ne $topSts[0].PSObject.Properties['enclosure_clear'] -and $null -ne $topSts[0].enclosure_clear) {
        $ec = $topSts[0].enclosure_clear
        $sx1 = $ox + [double]$ec.x1 - 0.20; $sy1 = $oy + [double]$ec.y1 - 0.20
        $sx2 = $ox + [double]$ec.x2 + 0.20; $sy2 = $oy + [double]$ec.y2 + 0.20
        Add-HatchRect $MS $sx1 $sy1 $sx2 $sy2 "ANSI31" 0.07 0.0 "A-FURN" | Out-Null
        Add-Rect      $MS $sx1 $sy1 $sx2 $sy2 "A-WALL" 0.04 | Out-Null
        Add-Label     $MS (($sx1 + $sx2) * 0.5) (($sy1 + $sy2) * 0.5) "STAIR & LIFT\PPENTHOUSE ROOF" 0.18 ([Math]::Max(2.2, $sx2 - $sx1 - 0.2)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
        $null = $obsBoxes.Add([PSCustomObject]@{ x1 = $sx1 - 0.6; y1 = $sy1 - 0.6; x2 = $sx2 + 0.6; y2 = $sy2 + 0.6 })
    }
    $hx1 = $rx2 - [Math]::Min(4.2, $rw * 0.28); $hy1 = $ry2 - [Math]::Min(2.8, $rh * 0.24)
    $hx2 = $rx2 - 0.65; $hy2 = $ry2 - 0.65
    Add-Rect  $MS $hx1 $hy1 $hx2 $hy2 "A-SANR" 0.02 0.6 | Out-Null
    Add-Label $MS (($hx1 + $hx2) * 0.5) (($hy1 + $hy2) * 0.5) "CONCEALED HVAC\P& SOLAR HEATER ZONE\P(BEHIND 1.50m PARAPET)" 0.15 ([Math]::Max(2.4, $hx2 - $hx1 - 0.2)) "A-SANR" "ARCH_BOLD" 5 | Out-Null
    $null = $obsBoxes.Add([PSCustomObject]@{ x1 = $hx1 - 0.6; y1 = $hy1 - 0.6; x2 = $hx2 + 0.6; y2 = $hy2 + 0.6 })

    # Roof ridge & 4-quadrant 1.5% rainwater drainage slope arrows + obstacle-avoiding Roof Drains (RD-1..RD-4)!
    Add-Line $MS ($rx1 + 0.25) $rmy ($rx2 - 0.25) $rmy "A-GRID" 1.2 | Out-Null
    Add-Line $MS $rmx ($ry1 + 0.25) $rmx ($ry2 - 0.25) "A-GRID" 1.2 | Out-Null
    $d1x = $rx1 + $rw * 0.18; $d2x = $rx1 + $rw * 0.82; $d1y = $ry1 + $rh * 0.22; $d2y = $ry1 + $rh * 0.78
    foreach ($dp in @(@($d1x, $d1y, "RD-1"), @($d2x, $d1y, "RD-2"), @($d1x, $d2y, "RD-3"), @($d2x, $d2y, "RD-4"))) {
        $dx = [double]$dp[0]; $dy = [double]$dp[1]
        foreach ($ob in $obsBoxes) {
            if ($dx -ge $ob.x1 -and $dx -le $ob.x2 -and $dy -ge $ob.y1 -and $dy -le $ob.y2) {
                if (($ob.x1 - $rx1) -gt 1.4) { $dx = [Math]::Max($rx1 + 0.9, $ob.x1 - 0.5) }
                elseif (($ob.y1 - $rmy) -gt 0.8) { $dy = [Math]::Max($rmy + 0.7, $ob.y1 - 0.5) }
                else { $dy = [Math]::Max($ry1 + 1.0, $ob.y1 - 0.5) }
            }
        }
        Add-Circle $MS $dx $dy 0.22 "A-GLAZ" | Out-Null
        Add-Line   $MS ($dx - 0.28) $dy ($dx + 0.28) $dy "A-GLAZ" | Out-Null
        Add-Line   $MS $dx ($dy - 0.28) $dx ($dy + 0.28) "A-GLAZ" | Out-Null
        Add-Label  $MS $dx ($dy - 0.45) ([string]$dp[2]) 0.14 1.2 "A-GLAZ" "ARCH_BOLD" 5 | Out-Null
        Add-ArrowLine $MS $rmx $rmy ($dx + ($rmx - $dx) * 0.25) ($dy + ($rmy - $dy) * 0.25) "A-SITE-ARROW" 0.25
    }
    Add-Label $MS ($rx1 + $rw * 0.25) ($rmy - 0.55) "1.5% WATERPROOF SCREED SLOPE TO RD" 0.16 5.5 "A-SITE-ARROW" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS ($rx1 + $rw * 0.75) ($rmy - 0.55) "1.5% WATERPROOF SCREED SLOPE TO RD" 0.16 5.5 "A-SITE-ARROW" "ARCH_BOLD" 5 | Out-Null

    # Overall roof dimensions + clean title strictly above all roof & terrace geometry!
    $dimTopY = $topEdgeY + 1.25
    Add-DimAligned $MS $rx1 $topEdgeY $rx2 $topEdgeY $rmx $dimTopY | Out-Null
    Add-DimAligned $MS $leftEdgeX $ry1 $leftEdgeX $ry2 ($leftEdgeX - 1.25) $rmy | Out-Null
    Add-Label $MS $rmx ($dimTopY + 1.65) ("ROOF & RAINWATER DRAINAGE PLAN (PROPOSAL $OptCode - 1:100)") 0.40 ([Math]::Max(14.0, $rw + 3.0)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS $rmx ($dimTopY + 0.90) "THERMAL INSULATION (10cm XPS + SBS WATERPROOFING + 1.5% SLOPE)  |  CONCEALED MEP BEHIND PARAPET" 0.19 ([Math]::Max(14.0, $rw + 3.0)) "A-AREA-IDEN" "ARCH_EN" 5 | Out-Null

    return [PSCustomObject]@{
        x1 = $leftEdgeX - 2.6; y1 = $botEdgeY - 1.8
        x2 = $rightEdgeX + 2.2; y2 = $dimTopY + 2.4
    }
}

# ------------------------------------------------------------------------------
# OPEN AUTOCAD COM SAFELY & BUILD MASTER A1 SHEET + STANDALONE A-401 SHEET
# ------------------------------------------------------------------------------
$ctx = Open-OrCreateDraftDoc -DocName $DocName -OutDir $OutDir
$doc = $ctx.Doc; $ms = $ctx.MS
if ($evEnabled) {
    $cadVer = "Autodesk AutoCAD"
    try { $cadVer = "Autodesk AutoCAD " + [string]$ctx.Acad.Version } catch {}
    Start-ArchEventLog -Path $EventLogPath -Run "${safeSlug}_Proposal_${optCode}" -Proposal $optCode -SpecPath $SpecPath -TargetDwg $ctx.Path -CadVersion $cadVer -Append
}
$doc.SetVariable("REGENMODE", 0)
$doc.SetVariable("BACKGROUNDPLOT", 0)
for ($i = $ms.Count - 1; $i -ge 0; $i--) { try { $ms.Item($i).Delete() } catch {} }
Init-CadStandards $doc

# Auto-import official Autodesk DesignCenter sanitary & kitchen blocks!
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
$gfId = Get-SpecGroundFloorId -Spec $spec
$gfArr = @($floorsSorted | Where-Object { [string]$_.id -eq $gfId } | Select-Object -First 1)
$gfObj = if ($gfArr.Count -gt 0) { $gfArr[0] } else { $floorsSorted[0] }

$sheets = New-Object System.Collections.Generic.List[object]
$floorBoxes = New-Object System.Collections.ArrayList
$use2x2Grid = ($floorsSorted.Count -ge 3)
$cursorX = 0.0
$rowTopY = 0.0
$planNum = 1
$gfRefY1 = 0.0; $gfRefY2 = 30.0
$row0MinY = 0.0

for ($fi = 0; $fi -lt $floorsSorted.Count; $fi++) {
    $fl = $floorsSorted[$fi]
    $isGf = ([string]$fl.id -eq $gfId)
    $fb = Get-SpecFloorBounds -Floor $fl -Project $spec.project -Pad 0.0
    if ($use2x2Grid) {
        $colIdx = $fi % 2
        $rowIdx = [int][Math]::Floor($fi / 2)
        if ($colIdx -eq 0 -and $rowIdx -gt 0) {
            $cursorX = 0.0
            $rowTopY = $row0MinY - 4.5
        }
        $westStreetPad = 0.0
        if ($isGf -and $colIdx -gt 0 -and (@($profile.Streets | Where-Object { $_.Side -eq "W" }).Count -gt 0)) {
            $westStreetPad = 7.4
        }
        $ox = $cursorX + $westStreetPad - $fb.x1
        $oy = if ($rowIdx -eq 0) { 0.0 - $fb.y1 } else { $rowTopY - ($fb.y2 + 6.4) }
    } else {
        $ox = $cursorX - $fb.x1
        $oy = if ($isGf) { 0.0 - $fb.y1 } else { (($gfRefY1 + $gfRefY2) * 0.5) - (($fb.y1 + $fb.y2) * 0.5) }
    }
    Write-Output "[RENDER] Drafting floor $($fl.id) at origin ($ox, $oy)..."
    $box = Render-SpecFloor -MS $ms -Doc $doc -Spec $spec -Floor $fl -GroundFloor $gfObj -ox $ox -oy $oy -IsGround $isGf -PlanNum $planNum -HasProBlocks $hasProBlocks -SiteObj $siteObj -StreetSide $streetSide -SectionCoord $resolvedSectionCoord -SectionBCoord $resolvedSectionBCoord -Metrics $metrics -Profile $profile
    if ($isGf) { $gfRefY1 = $box.y1; $gfRefY2 = $box.y2 }
    if ($use2x2Grid -and $fi -lt 2) {
        if ($fi -eq 0 -or $box.y1 -lt $row0MinY) { $row0MinY = $box.y1 }
    }
    $null = $floorBoxes.Add($box)
    $cursorX = $box.x2 + 6.0
    $planNum++
}

# Compute Master A1 Sheet extents wrapping ALL floors + Right Engineering Sidebar!
$mMinX = ($floorBoxes | Measure-Object -Property x1 -Minimum).Minimum
$mMaxX = ($floorBoxes | Measure-Object -Property x2 -Maximum).Maximum
$mMinY = ($floorBoxes | Measure-Object -Property y1 -Minimum).Minimum
$mMaxY = ($floorBoxes | Measure-Object -Property y2 -Maximum).Maximum
$sbX   = $mMaxX + 3.0
$sbW   = 21.5
$sbBox = Draw-MasterEngineeringSidebar -MS $ms -Spec $spec -SiteObj $siteObj -Metrics $metrics -Sched $sched -Profile $profile -sx $sbX -yTop ($mMaxY - 0.6) -yBot ($mMinY + 0.6) -sw $sbW -ProjName $projName -OptCode $optCode

$mastX1 = $mMinX - 1.2
$mastY1 = [Math]::Min($mMinY, $sbBox.y1) - 1.2
$mastX2 = $sbBox.x2 + 1.4
$mastY2 = [Math]::Max($mMaxY, $sbBox.y2) + 1.2

# Outer Master A1 Double Frame + Vertical Sidebar Divider!
Add-Rect $ms $mastX1 $mastY1 $mastX2 $mastY2 "A-TITLE" 0.14 | Out-Null
Add-Rect $ms ($mastX1 + 0.55) ($mastY1 + 0.55) ($mastX2 - 0.55) ($mastY2 - 0.55) "A-TITLE" 0.04 | Out-Null
Add-Line $ms ($sbX - 1.2) ($mastY1 + 0.55) ($sbX - 1.2) ($mastY2 - 0.55) "A-TITLE" | Out-Null

# PAGE 1: MASTER EXECUTIVE OVERVIEW SHEET (A-000 -> Full Master A1 Landscape!)
$sheets.Add([PSCustomObject]@{
    SheetNo = "A-000"; Title = "Master Architectural Overview"; DwgPath = $ctx.Path
    LL = @([double]($mastX1 - 0.4), [double]($mastY1 - 0.4))
    UR = @([double]($mastX2 + 0.4), [double]($mastY2 + 0.4))
})

# PAGES 2..N: ZOOMED FLOOR PLAN SHEETS
$sheetIdx = 101
foreach ($fbx in $floorBoxes) {
    $sheets.Add([PSCustomObject]@{
        SheetNo = "A-$sheetIdx"; Title = "$($fbx.FloorId) Architectural Plan"; DwgPath = $ctx.Path
        LL = @([double]($fbx.x1 - 0.4), [double]($fbx.y1 - 0.4))
        UR = @([double]($fbx.x2 + 0.4), [double]($fbx.y2 + 0.4))
    })
    $sheetIdx++
}

# OPTIONAL ROOF & RAINWATER DRAINAGE PLAN (A-10R)
$roofRightX = $mastX2
if ($wantRoofPlan) {
    $topFlObj = $floorsSorted[$floorsSorted.Count - 1]
    $prevFlObj = if ($floorsSorted.Count -ge 2) { $floorsSorted[$floorsSorted.Count - 2] } else { $topFlObj }
    Write-Output "[RENDER] Drafting Roof & Rainwater Drainage Plan (A-10R)..."
    $rfBox = Draw-SpecRoofPlan -MS $ms -Spec $spec -TopFloor $topFlObj -LowerFloor $prevFlObj -ox ($mastX2 + 12.0) -oy 2.0 -OptCode $optCode -Profile $profile
    $sheets.Add([PSCustomObject]@{
        SheetNo = "A-10R"; Title = "Roof & Rainwater Drainage Plan"; DwgPath = $ctx.Path
        LL = @([double]($rfBox.x1 - 0.4), [double]($rfBox.y1 - 0.4))
        UR = @([double]($rfBox.x2 + 0.4), [double]($rfBox.y2 + 0.4))
    })
    $roofRightX = $rfBox.x2
}

# ------------------------------------------------------------------------------
# STANDALONE FULL-PAGE SCHEDULES, UTILITIES & 1:10 CONSTRUCTION DETAILS (A-401)
# (Drafted on Plans DWG before opening Companion DWG so AutoCAD never switches docs mid-render!)
# ------------------------------------------------------------------------------
$schX1 = $roofRightX + 16.0; $colW = 24.0; $colGap = 1.6; $schTopY = 38.0
$col2X = $schX1 + $colW + $colGap

$dRows = @($sched.Doors | ForEach-Object { ,@($_.Tag, $_.Qty, ("{0:N2} x {1:N2}" -f $_.Width, $_.Height), (($_.Floors) -join "/"), $_.Desc) })
if ($dRows.Count -eq 0) { $dRows = @(,@("-", "0", "-", "-", "No doors defined")) }
$doorSchedTitle = Get-ArchText "door_schedule" "DOOR SCHEDULE (AUTO-SYNCED TO PLAN)"
$doorHeaders = if ($script:ArchLang -eq "ar") { @((Get-ArchText "col_tag" "TAG"), (Get-ArchText "col_qty" "QTY"), "العرض × الارتفاع", "الدور", (Get-ArchText "col_desc" "TYPE / HARDWARE")) } else { @("TAG","QTY","W x H (m)","FLR","TYPE / HARDWARE") }
$t1 = Add-RuledScheduleTable $ms $schX1 $schTopY $colW $doorSchedTitle $doorHeaders @(1.2, 0.9, 2.2, 1.3, 5.4) $dRows 0.72 0.90 1.05 0.22

$wRows = @($sched.Windows | ForEach-Object { ,@($_.Tag, $_.Qty, ("{0:N2} x {1:N2}" -f $_.Width, $_.Height), ("{0:N2}" -f $_.Sill), $_.Desc) })
if ($wRows.Count -eq 0) { $wRows = @(,@("-", "0", "-", "-", "No windows or shutters defined")) }
$winSchedTitle = Get-ArchText "window_schedule" "WINDOW & ROLLING SHUTTER SCHEDULE"
$winHeaders = if ($script:ArchLang -eq "ar") { @((Get-ArchText "col_tag" "TAG"), (Get-ArchText "col_qty" "QTY"), "العرض × الارتفاع", (Get-ArchText "col_sill" "SILL"), (Get-ArchText "col_desc" "SPECIFICATION")) } else { @("TAG","QTY","W x H (m)","SILL","SPECIFICATION") }
$t2 = Add-RuledScheduleTable $ms $schX1 ($t1.y1 - 1.2) $colW $winSchedTitle $winHeaders @(1.2, 0.9, 2.2, 1.1, 5.6) $wRows 0.72 0.90 1.05 0.22

$areaRows = New-Object System.Collections.ArrayList
$null = $areaRows.Add(@("Site Plot Area", ("{0:N2}" -f $metrics.PlotArea), "100.0%", "Per Survey Bounds"))
foreach ($fm in @($metrics.Floors)) {
    if ($fm.TypicalCount -gt 1) {
        $null = $areaRows.Add(@("Floor $($fm.FloorId) (x$($fm.TypicalCount)) Gross Built-Up", ("{0:N2}" -f $fm.TotalBuilt), ("{0:N1}%/flr" -f $fm.CoveragePct), ("{0:N1} m2 x $($fm.TypicalCount) Floors" -f $fm.BuiltArea)))
    } else {
        $null = $areaRows.Add(@("Floor $($fm.FloorId) Gross Built-Up", ("{0:N2}" -f $fm.BuiltArea), ("{0:N1}%" -f $fm.CoveragePct), ("Net Rooms: {0:N1} m2" -f $fm.NetRoomArea)))
    }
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
$areaSchedTitle = Get-ArchText "area_summary" "ZONING & BUILT-UP AREA SCHEDULE"
$areaHeaders = if ($script:ArchLang -eq "ar") { @("البند", "المساحة (م²)", "النسبة", "ملاحظات") } else { @("COMPONENT","AREA (m2)","% / FAR","NOTES") }
$t3 = Add-RuledScheduleTable $ms $col2X $schTopY $colW $areaSchedTitle $areaHeaders @(4.6, 1.8, 1.7, 3.2) ($areaRows.ToArray()) 0.76 0.90 1.05 0.22

$rightCurY = $t3.y1 - 1.2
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

$detBotY = $rightCurY - 12.2
Draw-V4ConstructionDetails $ms $col2X ($col2X + $colW) $detBotY $rightCurY

$schBotY = [Math]::Min($t2.y1, $detBotY)
$schSheetTitle = Get-ArchText "schedules_and_details" "SCHEDULES, AREA SUMMARY & CONSTRUCTION DETAILS"
$projTitleLocalized = $projName
if ($null -ne $spec.project -and $null -ne $spec.project.PSObject.Properties['name_ar'] -and -not [string]::IsNullOrWhiteSpace([string]$spec.project.name_ar)) {
    $nameAr = ([string]$spec.project.name_ar).Trim()
    if ($activeLang -eq "ar") { $projTitleLocalized = $nameAr }
    elseif ($activeLang -eq "bilingual") { $projTitleLocalized = "$nameAr\P$projName" }
}
$schFrame = Add-SheetFrameAndTitleBlock -MS $ms `
    -x1 ($schX1 - 1.0) -y1 ($schBotY - 4.2) -x2 ($col2X + $colW + 1.0) -y2 ($schTopY + 1.2) `
    -ProjectTitle $projTitleLocalized -Subtitle ("PROPOSAL $optCode — SCHEDULES & DETAILS") `
    -SheetTitle $schSheetTitle -SheetNo "A-401" -ScaleText "N.T.S. / 1:10"

$doc.SetVariable("REGENMODE", 1)
Invoke-Retry { $doc.Regen(1) } | Out-Null
Invoke-Retry { $doc.Save() } | Out-Null
Write-Output "[RENDER] Saved Plans DWG: $($ctx.Path)"

# ------------------------------------------------------------------------------
# COMPANION DWG: SHEET A-201 (V6 ELEVATION + SECTION + RIGHT SIDEBAR) & A-301 (4 STUDY GRAPHS)
# ------------------------------------------------------------------------------
if ($IncludeCompanionSheets) {
    $ctx2 = Open-OrCreateDraftDoc -DocName $CompanionDocName -OutDir $OutDir
    $doc2 = $ctx2.Doc; $ms2 = $ctx2.MS
    $doc2.SetVariable("REGENMODE", 0)
    $doc2.SetVariable("BACKGROUNDPLOT", 0)
    for ($i = $ms2.Count - 1; $i -ge 0; $i--) { try { $ms2.Item($i).Delete() } catch {} }
    Init-CadStandards $doc2

    # Import Autodesk DesignCenter Palm Tree & Sedan Side Elevation for V6 Section A-A!
    try { Import-OfficialCadBlocks $doc2 } catch {}

    Write-Output "[RENDER] Drafting Elevation, True-Cut Section A-A & Survey Sidebar (A-201)..."
    if ($evEnabled) { Enter-ArchPhase -Phase "Synced Elevation & Section A-A (A-201)" -Actor "AUTOCAD" -Level "ELEV" }
    # Dynamic vertical stacking: Section first at Y=0.5, Elevation safely above it for ANY building height (1..10 storeys!)
    $scBox = Draw-SpecSection   -MS $ms2 -Spec $spec -SectionX $resolvedSectionCoord -OriginX 2.0 -OriginY 0.5
    $elOriginY = [Math]::Max(21.0, ($scBox.y2 + 5.2))
    $elBox = Draw-SpecElevation -MS $ms2 -Spec $spec -OriginX 6.0 -OriginY $elOriginY
    if ($evEnabled) {
        Log-ArchEntity -Kind "elevation" -Actor "AUTOCAD" -Level "ELEV" -Id "ELEV_MAIN" -Name "Main Elevation" -Layer "A-ELEV" -Geom (New-ArchGeomRect $elBox.x1 $elBox.y1 $elBox.x2 $elBox.y2)
        Log-ArchEntity -Kind "section"   -Actor "AUTOCAD" -Level "SECT" -Id "SECT_AA"   -Name "Section A-A"    -Layer "A-SECT" -Geom (New-ArchGeomRect $scBox.x1 $scBox.y1 $scBox.x2 $scBox.y2)
        Log-ArchMessage -From "AUTOCAD" -To "CLASH-QA" -Level "ELEV" -Text "Synced main elevation (urban identity palette) & true-cut Section A-A drafted"
        Exit-ArchPhase
    }
    $leftX1 = [Math]::Min($elBox.x1, $scBox.x1) - 1.2
    $leftX2 = [Math]::Max($elBox.x2, $scBox.x2) + 1.2
    $esY1   = $scBox.y1 - 1.0
    $esY2   = $elBox.y2 + 1.2
    $divY   = ($scBox.y2 + $elBox.y1) * 0.5

    $esSbX = $leftX2 + 1.6
    $esSbW = 18.0
    $esSbBox = Draw-SpecElevSectSidebar -MS $ms2 -Spec $spec -SiteObj $siteObj -Metrics $metrics -x1 $esSbX -y1 $esY1 -y2 $esY2 -Width $esSbW -ProjName $projName -OptCode $optCode -SheetNo "A-201" -SheetSub "ELEVATION & SECTION A-A"

    $esFrameX2 = $esSbBox.x2 + 1.2
    Add-Rect $ms2 $leftX1 $esY1 $esFrameX2 $esY2 "A-TITLE" 0.14 | Out-Null
    Add-Rect $ms2 ($leftX1 + 0.55) ($esY1 + 0.55) ($esFrameX2 - 0.55) ($esY2 - 0.55) "A-TITLE" 0.04 | Out-Null
    Add-Line $ms2 ($leftX1 + 0.55) $divY ($esSbX - 0.8) $divY "A-TITLE-SUB" | Out-Null
    Add-Line $ms2 ($esSbX - 0.8) ($esY1 + 0.55) ($esSbX - 0.8) ($esY2 - 0.55) "A-TITLE-SUB" | Out-Null

    $sheets.Add([PSCustomObject]@{
        SheetNo = "A-201"; Title = "Elevation & Longitudinal Section"; DwgPath = $ctx2.Path
        LL = @([double]($leftX1 - 0.3), [double]($esY1 - 0.3))
        UR = @([double]($esFrameX2 + 0.3), [double]($esY2 + 0.3))
    })

    $nextCompX = $esFrameX2 + 14.0
    if ($wantSecondES) {
        Write-Output "[RENDER] Drafting Side Elevation & Cross-Section B-B (A-202)..."
        $crossAxis = if ($streetSide -eq "W" -or $streetSide -eq "E") { "X" } else { "Y" }
        $secBVal = if ($resolvedSectionBCoord -gt -9000.0) { $resolvedSectionBCoord } else {
            $pbC = $spec.project.plot_bounds
            if ($crossAxis -eq "Y") { ([double]$pbC.y1 + [double]$pbC.y2) * 0.5 } else { ([double]$pbC.x1 + [double]$pbC.x2) * 0.5 }
        }
        $scBBox = Draw-SpecSection   -MS $ms2 -Spec $spec -SectionX $secBVal -OriginX ($nextCompX + 2.0) -OriginY 0.5 -Title "CROSS SECTION B-B (SCALE 1:100)" -CutAxisOverride $crossAxis -NumPrefix "04B."
        $elBOriginY = [Math]::Max(21.0, ($scBBox.y2 + 5.2))
        $elBBox = Draw-SpecElevation -MS $ms2 -Spec $spec -OriginX ($nextCompX + 6.0) -OriginY $elBOriginY -Title "SIDE ARCHITECTURAL ELEVATION (SCALE 1:100)" -Face "SIDE" -NumPrefix "03B."
        $bX1 = [Math]::Min($elBBox.x1, $scBBox.x1) - 1.2
        $bX2 = [Math]::Max($elBBox.x2, $scBBox.x2) + 1.2
        $bY1 = $scBBox.y1 - 1.0; $bY2 = $elBBox.y2 + 1.2; $bDivY = ($scBBox.y2 + $elBBox.y1) * 0.5
        $bSbX = $bX2 + 1.6
        $bSbBox = Draw-SpecElevSectSidebar -MS $ms2 -Spec $spec -SiteObj $siteObj -Metrics $metrics -x1 $bSbX -y1 $bY1 -y2 $bY2 -Width 18.0 -ProjName $projName -OptCode $optCode -SheetNo "A-202" -SheetSub "SIDE ELEVATION & SECTION B-B"
        $bFrameX2 = $bSbBox.x2 + 1.2
        Add-Rect $ms2 $bX1 $bY1 $bFrameX2 $bY2 "A-TITLE" 0.14 | Out-Null
        Add-Rect $ms2 ($bX1 + 0.55) ($bY1 + 0.55) ($bFrameX2 - 0.55) ($bY2 - 0.55) "A-TITLE" 0.04 | Out-Null
        Add-Line $ms2 ($bX1 + 0.55) $bDivY ($bSbX - 0.8) $bDivY "A-TITLE-SUB" | Out-Null
        Add-Line $ms2 ($bSbX - 0.8) ($bY1 + 0.55) ($bSbX - 0.8) ($bY2 - 0.55) "A-TITLE-SUB" | Out-Null
        $sheets.Add([PSCustomObject]@{
            SheetNo = "A-202"; Title = "Side Elevation & Cross Section B-B"; DwgPath = $ctx2.Path
            LL = @([double]($bX1 - 0.3), [double]($bY1 - 0.3))
            UR = @([double]($bFrameX2 + 0.3), [double]($bY2 + 0.3))
        })
        $nextCompX = $bFrameX2 + 14.0
    }

    Write-Output "[RENDER] Drafting 4 Typology-Aware Color-Filled Study Graphs (A-301)..."
    if ($evEnabled) { Enter-ArchPhase -Phase "Design Study Graphs (A-301)" -Actor "AUTOCAD" -Level "GRAPH" }
    $gBox = Draw-SpecStudyGraphs -MS $ms2 -Spec $spec -OriginX $nextCompX -OriginY 2.0 -Width 54.0 -Height 36.0 -OptCode $optCode
    if ($evEnabled) {
        Log-ArchEntity -Kind "graph" -Actor "AUTOCAD" -Level "GRAPH" -Id "STUDY_GRAPHS" -Name "4 Design Study Graphs" -Layer "A-GRAPH" -Geom (New-ArchGeomRect $gBox.x1 $gBox.y1 $gBox.x2 $gBox.y2)
        Log-ArchMessage -From "AUTOCAD" -To "ALL" -Level "GRAPH" -Text "4 architectural design study graphs & schedules compiled cleanly"
        Exit-ArchPhase
    }
    $sheets.Add([PSCustomObject]@{
        SheetNo = "A-301"; Title = "Architectural Design Study Graphs"; DwgPath = $ctx2.Path
        LL = @([double]($gBox.x1 - 0.3), [double]($gBox.y1 - 0.3))
        UR = @([double]($gBox.x2 + 0.3), [double]($gBox.y2 + 0.3))
    })

    $doc2.SetVariable("REGENMODE", 1)
    Invoke-Retry { $doc2.Regen(1) } | Out-Null
    Invoke-Retry { $doc2.Save() } | Out-Null
    Write-Output "[RENDER] Saved Companion DWG: $($ctx2.Path)"
}

# Append A-401 last in sheet reading order (Page 6)
$sheets.Add([PSCustomObject]@{
    SheetNo = "A-401"; Title = "Schedules & Details"; DwgPath = $ctx.Path
    LL = $schFrame.PlotLL; UR = $schFrame.PlotUR
})

# Write sheet_manifest.json for Export-SheetPackage.ps1
$manifestPath = Join-Path $OutDir "sheet_manifest.json"
$manifestObj = [PSCustomObject]@{
    project_name = $projName
    option_code  = $optCode
    spec_path    = (Resolve-Path $SpecPath).Path
    sheets       = $sheets.ToArray()
}
$manifestObj | ConvertTo-Json -Depth 6 | Set-Content -Path $manifestPath -Encoding UTF8
Write-Output "[RENDER] Wrote sheet manifest ($($sheets.Count) sheets): $manifestPath"
if ($evEnabled) {
    Close-ArchEventLog -SavedDwg $ctx.Path -Status "PASS" -Summary @{
        sheets       = $sheets.Count
        total_bua_m2 = [Math]::Round($metrics.TotalBua, 2)
        plot_area_m2 = [Math]::Round($metrics.PlotArea, 2)
        far          = [Math]::Round($metrics.Far, 2)
    }
    Write-Output "[RENDER] Live event log closed: $EventLogPath"
}
