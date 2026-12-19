# Elevation & Section Module (Unified Exact Levels: ±0.00, +0.45, +4.95, +8.95, +10.45, +12.05)

function Add-LevelTag {
    param($MS, [double]$x, [double]$y, [string]$Val, [string]$Note = "", [bool]$RightSide = $true)
    $dir = if ($RightSide) { 1.0 } else { -1.0 }
    Add-Line $MS $x $y ($x + $dir * 2.8) $y "A-ANNO-DIMS" | Out-Null
    Add-Poly $MS @($x, $y, ($x + $dir * 0.28), ($y + 0.28), ($x + $dir * 0.56), $y) "A-ANNO-DIMS" $true | Out-Null
    $tx = if ($RightSide) { $x + 1.75 } else { $x - 1.75 }
    $txt = if ($Note -ne "") { "$Val $Note" } else { $Val }
    Add-Label $MS $tx ($y + 0.22) $txt 0.22 3.5 "A-ANNO-TEXT" "ARCH_EN" 5 | Out-Null
}

function Add-RoshanBay {
    param($MS, [double]$x1, [double]$y1, [double]$w = 2.80, [double]$h = 2.60)
    $x2 = $x1 + $w; $y2 = $y1 + $h
    Add-Rect $MS $x1 $y1 $x2 $y2 "A-ELEV-ROSH" 0.05 | Out-Null
    Add-Rect $MS ($x1 + 0.12) ($y1 + 0.12) ($x2 - 0.12) ($y2 - 0.12) "A-ELEV-ROSH" | Out-Null
    Add-Rect $MS ($x1 - 0.15) $y2 ($x2 + 0.15) ($y2 + 0.18) "A-ELEV-ROSH" 0.04 | Out-Null
    Add-Rect $MS ($x1 - 0.10) ($y1 - 0.14) ($x2 + 0.10) $y1 "A-ELEV-ROSH" | Out-Null
    foreach ($bx in @(($x1 + 0.20), ($x1 + $w/2.0), ($x2 - 0.20))) {
        Add-Poly $MS @(($bx - 0.12), ($y1 - 0.14), ($bx + 0.12), ($y1 - 0.14), ($bx + 0.06), ($y1 - 0.45), ($bx - 0.06), ($y1 - 0.45)) "A-ELEV-ROSH" $true | Out-Null
    }
    $bw = ($w - 0.24) / 3.0
    for ($b = 0; $b -lt 3; $b++) {
        $sx1 = $x1 + 0.12 + $b * $bw; $sx2 = $sx1 + $bw
        Add-Rect $MS $sx1 ($y1 + 0.12) $sx2 ($y2 - 0.12) "A-ELEV-ROSH" | Out-Null
        $yt1 = $y1 + 0.72; $yt2 = $y2 - 0.65; $mx = ($sx1 + $sx2) / 2.0
        Add-Line $MS $sx1 $yt1 $sx2 $yt1 "A-ELEV-ROSH" | Out-Null
        Add-Line $MS $sx1 $yt2 $sx2 $yt2 "A-ELEV-ROSH" | Out-Null
        Add-Poly $MS @($mx, ($y2 - 0.16), ($sx2 - 0.06), (($yt2 + $y2 - 0.12)/2.0), $mx, ($yt2 + 0.04), ($sx1 + 0.06), (($yt2 + $y2 - 0.12)/2.0)) "A-ELEV-ROSH" $true | Out-Null
        Add-Line $MS $sx1 ($y1 + 0.12) $sx2 $yt1 "A-ELEV-ROSH" | Out-Null
        Add-Line $MS $sx1 $yt1 $sx2 ($y1 + 0.12) "A-ELEV-ROSH" | Out-Null
        if ($b -eq 1) {
            Add-Rect $MS ($sx1 + 0.08) ($yt1 + 0.08) ($sx2 - 0.08) ($yt2 - 0.08) "A-GLAZ" | Out-Null
            Add-Line $MS ($sx1 + 0.18) ($yt1 + 0.30) ($sx2 - 0.25) ($yt2 - 0.35) "A-GLAZ" | Out-Null
        } else {
            $ym = ($yt1 + $yt2) / 2.0
            Add-Poly $MS @($mx, $yt2, $sx2, (($ym + $yt2)/2.0), $mx, $ym, $sx1, (($ym + $yt2)/2.0)) "A-ELEV-ROSH" $true | Out-Null
            Add-Poly $MS @($mx, $ym, $sx2, (($yt1 + $ym)/2.0), $mx, $yt1, $sx1, (($yt1 + $ym)/2.0)) "A-ELEV-ROSH" $true | Out-Null
        }
    }
}

function Draw-V2ElevAndSection {
    param($MS)
    # ==========================================================================
    # DRAWING 3: WEST MAIN ELEVATION (UNIFIED LEVELS: +0.45 / +4.95 / +8.95 / +10.45 / +12.05)
    # ==========================================================================
    $ex0 = 36.00; $ey0 = 28.60
    function EX([double]$dx) { return $ex0 + $dx }
    function EY([double]$dy) { return $ey0 + $dy }

    Add-Line $MS (EX -2.00) (EY 0.00) (EX 24.80) (EY 0.00) "A-SECT-CUT" | Out-Null
    Add-HatchRect $MS (EX -2.00) (EY -0.18) (EX 24.80) (EY 0.00) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null

    # 1. BASE (0.00 to +4.95) - DARK MADINAH BASALT CLADDING
    Add-Rect $MS (EX 0.00) (EY 0.00) (EX 18.00) (EY 0.45) "A-ELEV-BASE" 0.04 | Out-Null
    foreach ($pr in @(@(0.00, 0.50), @(4.55, 5.05), @(9.35, 9.85), @(14.15, 14.65), @(17.50, 18.00))) {
        $px1 = EX $pr[0]; $px2 = EX $pr[1]
        Add-Rect $MS $px1 (EY 0.45) $px2 (EY 4.95) "A-ELEV-BASE" 0.04 | Out-Null
        for ($jy = 0.95; $jy -lt 4.90; $jy += 0.50) { Add-Line $MS $px1 (EY $jy) $px2 (EY $jy) "A-FURN" | Out-Null }
    }
    Add-Rect $MS (EX 0.00) (EY 3.70) (EX 18.00) (EY 4.95) "A-ELEV-BASE" 0.04 | Out-Null
    Add-Line $MS (EX 0.00) (EY 4.78) (EX 18.00) (EY 4.78) "A-ELEV-BODY" | Out-Null

    # 3 Commercial Shopfronts (+0.45..+3.70) + Regulated Signage Band (+3.82..+4.68 -> H=0.86m)
    foreach ($se in @(@{ Name="SHOP 01"; x1=0.50; x2=4.55 }, @{ Name="SHOP 02"; x1=5.05; x2=9.35 }, @{ Name="SHOP 03"; x1=9.85; x2=14.15 })) {
        $sx1 = EX $se.x1; $sx2 = EX $se.x2; $sm = ($sx1 + $sx2) / 2.0
        Add-Rect $MS $sx1 (EY 0.45) $sx2 (EY 3.70) "A-GLAZ" | Out-Null
        Add-Line $MS $sx1 (EY 2.75) $sx2 (EY 2.75) "A-GLAZ" | Out-Null
        Add-Rect $MS ($sm - 0.80) (EY 0.45) ($sm + 0.80) (EY 2.75) "A-DOOR" | Out-Null
        Add-Line $MS $sm (EY 0.45) $sm (EY 2.75) "A-DOOR" | Out-Null
        Add-Line $MS ($sx1 + 0.30) (EY 1.20) ($sm - 1.00) (EY 2.35) "A-FURN" | Out-Null
        Add-Line $MS ($sm + 1.00) (EY 1.20) ($sx2 - 0.30) (EY 2.35) "A-FURN" | Out-Null
        Add-Rect $MS ($sx1 + 0.25) (EY 3.82) ($sx2 - 0.25) (EY 4.68) "A-ELEV-SIGN" 0.03 | Out-Null
        Add-Label $MS $sm (EY 4.25) "$($se.Name) SIGNAGE" 0.25 3.2 "A-ELEV-SIGN" "ARCH_BOLD" 5 | Out-Null
    }

    # Office Entrance Portal (Bay D-E)
    $ox1 = EX 14.65; $ox2 = EX 17.50; $om = ($ox1 + $ox2) / 2.0
    Add-Poly $MS @($ox1, (EY 0.45), $ox1, (EY 3.90), ($ox1 + 0.55), (EY 4.55), ($ox2 - 0.55), (EY 4.55), $ox2, (EY 3.90), $ox2, (EY 0.45)) "A-ELEV-ROSH" $false 0.05 | Out-Null
    Add-Rect $MS ($om - 0.85) (EY 0.45) ($om + 0.85) (EY 2.85) "A-DOOR" 0.03 | Out-Null
    Add-Line $MS $om (EY 0.45) $om (EY 2.85) "A-DOOR" | Out-Null
    Add-Rect $MS ($om - 0.85) (EY 2.85) ($om + 0.85) (EY 3.85) "A-GLAZ" | Out-Null
    Add-Label $MS $om (EY 4.22) "OFFICE HQ" 0.22 2.4 "A-ELEV-SIGN" "ARCH_BOLD" 5 | Out-Null

    # 2. SIDE GATE PORTAL (Height +4.95m aligned with Base Datum, OPEN TO SKY ABOVE!)
    Add-Rect $MS (EX 18.00) (EY 0.00) (EX 22.79) (EY 4.95) "A-ELEV-BASE" 0.04 | Out-Null
    Add-Rect $MS (EX 17.95) (EY 4.95) (EX 22.84) (EY 5.22) "A-ELEV-BODY" 0.04 | Out-Null
    Add-Rect $MS (EX 22.30) (EY 0.00) (EX 22.79) (EY 4.95) "A-ELEV-BASE" 0.04 | Out-Null
    for ($jy = 0.50; $jy -lt 4.90; $jy += 0.50) { Add-Line $MS (EX 22.30) (EY $jy) (EX 22.79) (EY $jy) "A-FURN" | Out-Null }
    $gx1 = EX 18.05; $gx2 = EX 22.25; $gm = ($gx1 + $gx2) / 2.0
    Add-Rect $MS $gx1 (EY 0.05) $gx2 (EY 4.30) "A-DOOR" 0.04 | Out-Null
    Add-Line $MS $gm (EY 0.05) $gm (EY 4.30) "A-DOOR" | Out-Null
    Add-Line $MS $gx1 (EY 1.25) $gx2 (EY 1.25) "A-DOOR" | Out-Null
    for ($sx = $gx1 + 0.35; $sx -lt $gx2; $sx += 0.35) { Add-Line $MS $sx (EY 1.25) $sx (EY 4.30) "A-ELEV-ROSH" | Out-Null }
    Add-Rect $MS ($gx1 + 0.15) (EY 2.45) ($gx2 - 0.15) (EY 3.15) "A-ELEV-ROSH" | Out-Null
    Add-Label $MS $gm (EY 0.65) "YARD & WAREHOUSE GATE (4.5m W)" 0.20 4.0 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS $gm (EY 6.85) "OPEN TO SKY\P(UNLIMITED TRUCK\PHEIGHT CLEARANCE)" 0.23 4.2 "A-SITE-SETB" "ARCH_EN" 5 | Out-Null

    # 3. BODY / FIRST FLOOR (+4.95 to +8.95) - WARM IVORY STUCCO (>=80% RAL)
    Add-Rect $MS (EX 0.00) (EY 4.95) (EX 18.00) (EY 8.95) "A-ELEV-BODY" 0.05 | Out-Null
    Add-Line $MS (EX 0.00) (EY 5.12) (EX 18.00) (EY 5.12) "A-FURN" | Out-Null
    Add-Line $MS (EX 0.00) (EY 8.78) (EX 18.00) (EY 8.78) "A-FURN" | Out-Null
    Add-RoshanBay $MS (EX 1.00)  (EY 5.75) 2.80 2.60
    Add-RoshanBay $MS (EX 5.80)  (EY 5.75) 2.80 2.60
    Add-RoshanBay $MS (EX 10.60) (EY 5.75) 2.80 2.60
    Add-Rect $MS (EX 15.05) (EY 5.50) (EX 17.15) (EY 8.50) "A-ELEV-BASE" 0.03 | Out-Null
    Add-Rect $MS (EX 15.20) (EY 5.65) (EX 17.00) (EY 8.35) "A-GLAZ" | Out-Null
    Add-Line $MS (EX 16.10) (EY 5.65) (EX 16.10) (EY 8.35) "A-GLAZ" | Out-Null
    Add-Line $MS (EX 15.20) (EY 7.00) (EX 17.00) (EY 7.00) "A-GLAZ" | Out-Null

    # 4. CROWN (+8.95 to +10.45) & RECESSED PENTHOUSE (+10.45 to +12.05)
    Add-Rect $MS (EX -0.15) (EY 8.95)  (EX 18.15) (EY 9.25)  "A-ELEV-BODY" 0.05 | Out-Null
    Add-Rect $MS (EX 0.00)  (EY 9.25)  (EX 18.00) (EY 10.20) "A-ELEV-BODY" 0.04 | Out-Null
    Add-Rect $MS (EX -0.10) (EY 10.20) (EX 18.10) (EY 10.45) "A-ELEV-BODY" 0.04 | Out-Null
    for ($fx = 0.40; $fx -le 17.00; $fx += 1.20) { Add-Rect $MS (EX $fx) (EY 9.42) (EX ($fx + 0.80)) (EY 9.96) "A-ELEV-ROSH" | Out-Null }
    Add-Rect $MS (EX 14.40) (EY 10.45) (EX 18.00) (EY 11.90) "A-SECT-BEYD" | Out-Null
    Add-Rect $MS (EX 14.30) (EY 11.90) (EX 18.10) (EY 12.05) "A-SECT-BEYD" | Out-Null
    Add-Label $MS (EX 16.20) (EY 11.20) "STAIR PENTHOUSE\P(SET BACK)" 0.19 3.4 "A-SECT-BEYD" "ARCH_EN" 5 | Out-Null

    # Datum Markers (Unified Levels!)
    Add-LevelTag $MS (EX 23.40) (EY 0.00)  "±0.00"  "STREET"  $true
    Add-LevelTag $MS (EX 23.40) (EY 0.45)  "+0.45"  "GF FFL"  $true
    Add-LevelTag $MS (EX 23.40) (EY 4.95)  "+4.95"  "FF FFL"  $true
    Add-LevelTag $MS (EX 23.40) (EY 8.95)  "+8.95"  "ROOF"    $true
    Add-LevelTag $MS (EX 23.40) (EY 10.45) "+10.45" "PARAPET" $true
    Add-LevelTag $MS (EX 23.40) (EY 12.05) "+12.05" "P.HOUSE" $true

    # Material Callouts (100% inside elevation frame)
    Add-Line $MS (EX 0.20) (EY 2.40) (EX -1.00) (EY 2.40) "A-ANNO-DIMS" | Out-Null
    Add-Label $MS (EX -3.20) (EY 2.40) "MADINAH BASALT\PSTONE BASE (<=20%)" 0.21 4.2 "A-ANNO-TEXT" "ARCH_EN" 5 | Out-Null
    Add-Line $MS (EX 0.20) (EY 7.20) (EX -1.00) (EY 7.20) "A-ANNO-DIMS" | Out-Null
    Add-Label $MS (EX -3.20) (EY 7.20) "WARM IVORY STUCCO\PPRIMARY (>=80% RAL)" 0.21 4.2 "A-ANNO-TEXT" "ARCH_EN" 5 | Out-Null
    Add-Line $MS (EX 7.20) (EY 8.35) (EX 7.20) (EY 11.95) "A-ANNO-DIMS" | Out-Null
    Add-Label $MS (EX 7.20) (EY 12.50) "CONTEMPORARY MADINAH ROSHAN BAYS\P(LASER-CUT MASHRABIYA + CONCEALED ROOF HVAC)" 0.22 13.0 "A-ELEV-ROSH" "ARCH_BOLD" 5 | Out-Null

    Add-GridLineV $MS (EX 0.00)  (EY -1.30) (EY 0.00) "A" $false $true 0.45
    Add-GridLineV $MS (EX 4.80)  (EY -1.30) (EY 0.00) "B" $false $true 0.45
    Add-GridLineV $MS (EX 9.60)  (EY -1.30) (EY 0.00) "C" $false $true 0.45
    Add-GridLineV $MS (EX 14.40) (EY -1.30) (EY 0.00) "D" $false $true 0.45
    Add-GridLineV $MS (EX 18.00) (EY -1.30) (EY 0.00) "E" $false $true 0.45
    Add-GridLineV $MS (EX 22.79) (EY -1.30) (EY 0.00) "F" $false $true 0.45

    Add-Label $MS (EX 11.40) (EY 14.95) "03. WEST MAIN ELEVATION - 40M STREET (SCALE 1:100)" 0.58 28.0 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS (EX 11.40) (EY 14.10) "AL-MADINAH URBAN IDENTITY (BASE +4.95 | BODY +8.95 | CROWN +10.45)" 0.28 28.0 "A-AREA-IDEN" "ARCH_EN" 5 | Out-Null

    # ==========================================================================
    # DRAWING 4: LONGITUDINAL SECTION A-A (UNIFIED LEVELS!)
    # ==========================================================================
    $sx0 = 0.00; $sy0 = -21.20
    function SX([double]$dx) { return $sx0 + $dx }
    function SY([double]$dy) { return $sy0 + $dy }

    Add-Line $MS (SX -2.00) (SY 0.00) (SX 42.00) (SY 0.00) "A-SECT-CUT" | Out-Null
    Add-HatchRect $MS (SX -2.00) (SY -0.45) (SX 42.00) (SY 0.00) "ANSI31" 0.05 0.0 "A-SECT-FILL" | Out-Null
    Add-Line $MS (SX 0.00)  (SY -1.00) (SX 0.00)  (SY 12.20) "A-SITE-BNDY" 1.5 | Out-Null
    Add-Line $MS (SX 40.00) (SY -1.00) (SX 40.00) (SY 12.20) "A-SITE-BNDY" 1.5 | Out-Null

    Add-Rect $MS (SX 0.00) (SY 0.00) (SX 5.00) (SY 0.15) "A-SITE-ROAD" | Out-Null
    Add-Rect $MS (SX 5.00) (SY 0.00) (SX 6.00) (SY 0.30) "A-SITE-ROAD" | Out-Null
    # Official 87-Entity Autodesk Sedan Side Elevation parked in 6.00m Front Setback + 191-Entity Madinah Date Palm on 40m Street!
    try { Insert-ProBlock $MS "Car - sedan  side" (SX 2.55) (SY 0.85) 0.0254 0.0254 0.0 -86.99 24.67 "A-FURN" | Out-Null } catch {}
    try { Insert-ProBlock $MS "Tree - palm elevation" (SX -1.45) (SY 3.00) 0.030 0.030 0.0 4.77 100.58 "A-STAIR" | Out-Null } catch {}
    Add-Label $MS (SX 2.60) (SY 2.10) "FRONT SETBACK\P& PARKING (6.00m)" 0.24 4.8 "A-ANNO-TEXT" "ARCH_EN" 5 | Out-Null

    # Front Block Slabs (+0.45 / +4.95 / +8.95)
    Add-HatchRect $MS (SX 6.00) (SY 0.15) (SX 18.00) (SY 0.45) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
    Add-Rect      $MS (SX 6.00) (SY 0.15) (SX 18.00) (SY 0.45) "A-SECT-CUT" 0.04 | Out-Null
    Add-HatchRect $MS (SX 4.75) (SY 4.65) (SX 18.00) (SY 4.95) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
    Add-Rect      $MS (SX 4.75) (SY 4.65) (SX 18.00) (SY 4.95) "A-SECT-CUT" 0.04 | Out-Null
    Add-HatchRect $MS (SX 4.75) (SY 8.65) (SX 18.00) (SY 8.95) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
    Add-Rect      $MS (SX 4.75) (SY 8.65) (SX 18.00) (SY 8.95) "A-SECT-CUT" 0.04 | Out-Null

    # Cut Walls & Roshan Profile
    Add-Rect $MS (SX 6.00) (SY 0.45) (SX 6.35) (SY 4.65) "A-SECT-BEYD" | Out-Null
    Add-Rect $MS (SX 6.95) (SY 0.45) (SX 7.10) (SY 3.70) "A-GLAZ" | Out-Null
    Add-Rect $MS (SX 5.95) (SY 3.70) (SX 6.20) (SY 4.65) "A-SECT-CUT" | Out-Null
    Add-HatchRect $MS (SX 17.75) (SY 0.45) (SX 18.00) (SY 5.85) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
    Add-Rect      $MS (SX 17.75) (SY 0.45) (SX 18.00) (SY 5.85) "A-SECT-CUT" 0.04 | Out-Null
    Add-Rect      $MS (SX 17.75) (SY 5.85) (SX 18.00) (SY 8.05) "A-GLAZ" | Out-Null
    Add-HatchRect $MS (SX 17.75) (SY 8.05) (SX 18.00) (SY 10.45) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
    Add-Rect      $MS (SX 17.75) (SY 8.05) (SX 18.00) (SY 10.45) "A-SECT-CUT" 0.04 | Out-Null
    Add-HatchRect $MS (SX 4.75)  (SY 4.95) (SX 5.00)  (SY 5.75) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
    Add-Rect      $MS (SX 4.75)  (SY 4.95) (SX 5.00)  (SY 5.75) "A-SECT-CUT" 0.04 | Out-Null
    Add-Rect      $MS (SX 4.40)  (SY 5.75) (SX 5.00)  (SY 8.35) "A-ELEV-ROSH" | Out-Null
    Add-HatchRect $MS (SX 4.75)  (SY 8.35) (SX 5.00)  (SY 10.45) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
    Add-Rect      $MS (SX 4.75)  (SY 8.35) (SX 5.00)  (SY 10.45) "A-SECT-CUT" 0.04 | Out-Null
    Add-Rect $MS (SX 10.05) (SY 4.95) (SX 10.20) (SY 8.65) "A-SECT-CUT" | Out-Null
    Add-Rect $MS (SX 12.00) (SY 4.95) (SX 12.15) (SY 8.65) "A-SECT-CUT" | Out-Null
    Add-Rect $MS (SX 12.00) (SY 10.45) (SX 18.00) (SY 12.05) "A-SECT-BEYD" | Out-Null
    Add-Label $MS (SX 15.00) (SY 11.25) "STAIR PENTHOUSE (BEYOND)" 0.21 5.4 "A-SECT-BEYD" "ARCH_EN" 5 | Out-Null
    Add-Rect $MS (SX 7.20) (SY 8.95) (SX 9.20) (SY 10.00) "A-FURN" | Out-Null
    Add-Label $MS (SX 8.20) (SY 9.48) "HVAC" 0.21 1.8 "A-FURN" "ARCH_EN" 5 | Out-Null

    Add-Label $MS (SX 12.40) (SY 2.60) "COMMERCIAL SHOP (GF)\PFL-FL 4.50m (26R STAIR MATCH)" 0.27 8.5 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS (SX 7.50)  (SY 6.80) "MEETING ROOM\P(FF OFFICE)" 0.25 4.4 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS (SX 11.10) (SY 6.80) "CORR." 0.21 1.6 "A-ANNO-TEXT" "ARCH_EN" 5 | Out-Null
    Add-Label $MS (SX 15.00) (SY 6.80) "ENGINEERING\POFFICE (FF)" 0.25 4.6 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    # Rear Courtyard
    Add-Rect $MS (SX 18.00) (SY 0.00) (SX 28.00) (SY 0.25) "A-SITE-ROAD" | Out-Null
    Add-Line $MS (SX 18.00) (SY 3.25) (SX 28.00) (SY 3.25) "A-WALL-FENC" | Out-Null
    Add-Label $MS (SX 23.00) (SY 3.65) "PERIMETER YARD WALL BEYOND (H = 3.00m)" 0.21 8.5 "A-WALL-FENC" "ARCH_EN" 5 | Out-Null
    Add-Rect $MS (SX 18.60) (SY -2.20) (SX 22.80) (SY -0.25) "A-SITE-SETB" 0 0.8 | Out-Null
    Add-Label $MS (SX 20.70) (SY -1.20) "U.G. WATER & FIRE TANKS" 0.19 3.8 "A-SITE-SETB" "ARCH_EN" 5 | Out-Null
    Add-Label $MS (SX 23.00) (SY 1.60) "REAR MANEUVERING\PCOURTYARD (10.00m)" 0.27 7.0 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    # Rear Warehouse (+0.45..+6.45 clear eave, +7.05 ridge)
    Add-HatchRect $MS (SX 28.00) (SY 0.15) (SX 40.00) (SY 0.45) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
    Add-Rect      $MS (SX 28.00) (SY 0.15) (SX 40.00) (SY 0.45) "A-SECT-CUT" 0.04 | Out-Null
    Add-Rect      $MS (SX 28.00) (SY 0.45) (SX 28.25) (SY 4.95) "A-DOOR" | Out-Null
    Add-HatchRect $MS (SX 28.00) (SY 4.95) (SX 28.25) (SY 7.30) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
    Add-Rect      $MS (SX 28.00) (SY 4.95) (SX 28.25) (SY 7.30) "A-SECT-CUT" 0.04 | Out-Null
    Add-HatchRect $MS (SX 39.75) (SY 0.45) (SX 40.00) (SY 7.30) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
    Add-Rect      $MS (SX 39.75) (SY 0.45) (SX 40.00) (SY 7.30) "A-SECT-CUT" 0.04 | Out-Null
    Add-Poly $MS @((SX 28.25), (SY 6.45), (SX 34.00), (SY 7.05), (SX 39.75), (SY 6.45)) "A-SECT-CUT" $false 0.05 | Out-Null
    Add-Poly $MS @((SX 28.25), (SY 6.20), (SX 34.00), (SY 6.80), (SX 39.75), (SY 6.20)) "A-SECT-CUT" $false 0.03 | Out-Null
    Add-Line $MS (SX 28.25) (SY 6.20) (SX 39.75) (SY 6.20) "A-STAIR" | Out-Null
    for ($tx = 29.75; $tx -le 38.25; $tx += 1.70) {
        $ry = 6.20 + (0.60 * (1.0 - [Math]::Abs($tx - 34.00) / 5.75))
        Add-Line $MS (SX $tx) (SY 6.20) (SX $tx) (SY $ry) "A-STAIR" | Out-Null
    }
    Add-Rect $MS (SX 34.20) (SY 0.45) (SX 36.20) (SY 4.80) "A-FURN" | Out-Null
    Add-Rect $MS (SX 38.30) (SY 0.45) (SX 39.60) (SY 4.80) "A-FURN" | Out-Null
    for ($ry = 1.60; $ry -le 4.00; $ry += 1.20) {
        Add-Line $MS (SX 34.20) (SY $ry) (SX 36.20) (SY $ry) "A-FURN" | Out-Null
        Add-Line $MS (SX 38.30) (SY $ry) (SX 39.60) (SY $ry) "A-FURN" | Out-Null
    }
    Add-Label $MS (SX 32.00) (SY 3.20) "REAR WAREHOUSE\P12.0m CLEAR SPAN\PCLEAR H = 6.00m" 0.29 6.5 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS (SX 34.00) (SY 7.65) "INSULATED SANDWICH-PANEL ROOF (SBC 601)" 0.21 10.5 "A-ANNO-TEXT" "ARCH_EN" 5 | Out-Null

    Add-LevelTag $MS (SX 40.60) (SY 0.00)  "±0.00"  "STREET"  $true
    Add-LevelTag $MS (SX 40.60) (SY 0.45)  "+0.45"  "GF/WH"   $true
    Add-LevelTag $MS (SX 40.60) (SY 4.95)  "+4.95"  "FF FFL"  $true
    Add-LevelTag $MS (SX 40.60) (SY 6.45)  "+6.45"  "WH EAVE" $true
    Add-LevelTag $MS (SX 40.60) (SY 8.95)  "+8.95"  "ROOF"    $true
    Add-LevelTag $MS (SX 40.60) (SY 10.45) "+10.45" "PARAPET" $true

    Add-DimAligned $MS (SX 0.00)  (SY 0.00) (SX 6.00)  (SY 0.00) (SX 3.00)  (SY -2.90) | Out-Null
    Add-DimAligned $MS (SX 6.00)  (SY 0.00) (SX 18.00) (SY 0.00) (SX 12.00) (SY -2.90) | Out-Null
    Add-DimAligned $MS (SX 18.00) (SY 0.00) (SX 28.00) (SY 0.00) (SX 23.00) (SY -2.90) | Out-Null
    Add-DimAligned $MS (SX 28.00) (SY 0.00) (SX 40.00) (SY 0.00) (SX 34.00) (SY -2.90) | Out-Null
    Add-DimAligned $MS (SX 0.00)  (SY 0.00) (SX 40.00) (SY 0.00) (SX 20.00) (SY -4.10) | Out-Null

    Add-Label $MS (SX 20.00) (SY 12.85) "04. LONGITUDINAL SECTION A-A (SCALE 1:100)" 0.58 28.0 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
}

# ==============================================================================
# V1.3 GENERIC DATA-DRIVEN ELEVATION & TRUE-CUT SECTION ENGINE
# Reads ANY plan_spec.json (any plot dimensions, floors, openings, stairs, tanks)
# ==============================================================================

function Add-LevelTagStack {
    param(
        $MS,
        [double]$x,
        [double]$yBase,
        [object[]]$Levels,
        [bool]$RightSide = $true,
        [double]$MinGap = 0.72
    )
    # Automatically staggers text Y positions with leader ticks when two levels are close (e.g., +0.00 and +0.15)
    $sorted = @($Levels | Sort-Object { [double]$_.Z })
    $dir = if ($RightSide) { 1.0 } else { -1.0 }
    $lastTextY = [double]::NegativeInfinity
    foreach ($lv in $sorted) {
        $z = [double]$lv.Z
        $y = $yBase + $z
        $ty = $y
        if ($ty -lt ($lastTextY + $MinGap)) { $ty = $lastTextY + $MinGap }
        $lastTextY = $ty
        # Datum triangle at exact elevation
        Add-Poly $MS @($x, $y, ($x + $dir * 0.28), ($y + 0.24), ($x + $dir * 0.56), $y) "A-ANNO-DIMS" $true | Out-Null
        if ([Math]::Abs($ty - $y) -gt 0.05) {
            # Crisp cranked leader up to staggered label so zero collision ever occurs!
            Add-Line $MS $x $y ($x + $dir * 0.75) $y "A-ANNO-DIMS" | Out-Null
            Add-Line $MS ($x + $dir * 0.75) $y ($x + $dir * 1.15) $ty "A-ANNO-DIMS" | Out-Null
            Add-Line $MS ($x + $dir * 1.15) $ty ($x + $dir * 3.60) $ty "A-ANNO-DIMS" | Out-Null
        } else {
            Add-Line $MS $x $y ($x + $dir * 3.60) $y "A-ANNO-DIMS" | Out-Null
        }
        $valStr = if ($z -eq 0.0) { "+0.00" } elseif ($z -gt 0.0) { "+{0:N2}" -f $z } else { "{0:N2}" -f $z }
        $noteStr = if ($null -ne $lv.Note -and -not [string]::IsNullOrWhiteSpace([string]$lv.Note)) { "$valStr $($lv.Note)" } else { $valStr }
        $tx = if ($RightSide) { $x + 1.25 } else { $x - 1.25 }
        $att = if ($RightSide) { 7 } else { 9 }
        Add-Label $MS $tx ($ty + 0.08) $noteStr 0.21 4.4 "A-ANNO-TEXT" "ARCH_BOLD" $att | Out-Null
    }
}

function Draw-SpecElevation {
    param(
        $MS,
        $Spec,
        [double]$OriginX = 0.0,
        [double]$OriginY = 0.0,
        [string]$Title = "MAIN STREET ELEVATION (SCALE 1:100)",
        [double]$ParapetH = 1.50,
        [double]$WarehouseClearH = 6.00,
        [string]$Face = "FRONT",
        [string]$NumPrefix = "03."
    )
    $pb = $Spec.project.plot_bounds
    $siteObj = if ($null -ne $Spec.PSObject.Properties['site'] -and $null -ne $Spec.site) { $Spec.site } elseif ($null -ne $Spec.PSObject.Properties['_site'] -and $null -ne $Spec._site) { $Spec._site } else { $null }
    $prof = Get-SpecProfile -Spec $Spec
    $streetSide = Get-SpecStreetSide -Spec $Spec
    $useYFront = ($streetSide -eq "W" -or $streetSide -eq "E")
    if ($Face.ToUpper() -eq "SIDE") { $useYFront = -not $useYFront }

    $frontMin = if ($useYFront) { if ($null -ne $pb) { [double]$pb.y1 } else { 0.0 } } else { if ($null -ne $pb) { [double]$pb.x1 } else { 0.0 } }
    $frontMax = if ($useYFront) { if ($null -ne $pb) { [double]$pb.y2 } else { 24.0 } } else { if ($null -ne $pb) { [double]$pb.x2 } else { 24.0 } }
    $plotW    = $frontMax - $frontMin

    $rawFloors = @($Spec.floors | Sort-Object { if ($null -ne $_.ffl_m) { [double]$_.ffl_m } else { 0.0 } })
    # Filter above-grade storeys & expand any typical_count > 1 into stacked elevation levels!
    $aboveRaw = @($rawFloors | Where-Object { -not (($null -ne $_.PSObject.Properties['is_basement'] -and [bool]$_.is_basement) -or ($null -ne $_.PSObject.Properties['ffl_m'] -and [double]$_.ffl_m -lt -0.1)) })
    if ($aboveRaw.Count -eq 0) { $aboveRaw = $rawFloors }
    $elevStoreys = New-Object System.Collections.ArrayList
    $curZ = if ($null -ne $aboveRaw[0].PSObject.Properties['ffl_m']) { [double]$aboveRaw[0].ffl_m } else { 0.30 }
    for ($i = 0; $i -lt $aboveRaw.Count; $i++) {
        $fl = $aboveRaw[$i]
        $fH = if ($null -ne $fl.PSObject.Properties['floor_to_floor_h_m'] -and [double]$fl.floor_to_floor_h_m -gt 0.5) { [double]$fl.floor_to_floor_h_m } else { 4.00 }
        $cnt = if ($null -ne $fl.PSObject.Properties['typical_count'] -and [int]$fl.typical_count -gt 1) { [int]$fl.typical_count } else { 1 }
        if ($i -eq 0 -and $null -ne $fl.PSObject.Properties['ffl_m']) { $curZ = [double]$fl.ffl_m }
        elseif ($cnt -eq 1 -and $null -ne $fl.PSObject.Properties['ffl_m'] -and [double]$fl.ffl_m -gt $curZ) { $curZ = [double]$fl.ffl_m }
        for ($r = 0; $r -lt $cnt; $r++) {
            $lbl = if ($cnt -gt 1) { "$($fl.id)-$($r + 1)" } else { [string]$fl.id }
            $null = $elevStoreys.Add([PSCustomObject]@{ Floor = $fl; Ffl = [Math]::Round($curZ, 2); H = $fH; Label = $lbl })
            $curZ += $fH
        }
    }
    $floors = @($aboveRaw)
    $gf = $elevStoreys[0].Floor
    $topSt = $elevStoreys[$elevStoreys.Count - 1]
    $topFl = $topSt.Floor

    $gfFfl = [double]$elevStoreys[0].Ffl
    $gfH   = [double]$elevStoreys[0].H
    $roofZ = [Math]::Round($topSt.Ffl + $topSt.H, 2)
    $paraZ = [Math]::Round($roofZ + $ParapetH, 2)

    if ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['levels'] -and $null -ne $siteObj.levels) {
        if ($null -ne $siteObj.levels.PSObject.Properties['wh_clear'] -and $null -ne $siteObj.levels.wh_clear) { $WarehouseClearH = [double]$siteObj.levels.wh_clear }
        if ($null -ne $siteObj.levels.PSObject.Properties['parapet'] -and $null -ne $siteObj.levels.parapet) { $paraZ = [double]$siteObj.levels.parapet }
    }

    function EX([double]$u) { return $OriginX + ($u - $frontMin) }
    function EY([double]$z) { return $OriginY + $z }

    # Ground line & solid earth poché band
    Add-Line      $MS (EX ($frontMin - 2.0)) (EY 0.0) (EX ($frontMax + 2.0)) (EY 0.0) "A-SECT-CUT" | Out-Null
    Add-HatchRect $MS (EX ($frontMin - 2.0)) (EY -0.24) (EX ($frontMax + 2.0)) (EY 0.0) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null

    # Determine front setback & front building span along elevation axis (U = X for S/N street, Y for W/E street)
    $setbackDepth = if ($useYFront) {
        if ($null -ne $Spec.project.PSObject.Properties['front_setback_x']) { [double]$Spec.project.front_setback_x } else { 6.0 }
    } else {
        if ($null -ne $Spec.project.PSObject.Properties['front_setback_y']) { [double]$Spec.project.front_setback_y } else { 6.0 }
    }

    $bU1 = $frontMin; $bU2 = $frontMax
    $frontWalls = @(if ($useYFront) {
        $gf.walls | Where-Object { [double]$_.x1 -le ($setbackDepth + 4.0) -and [double]$_.x2 -ge ($setbackDepth - 0.5) }
    } else {
        $gf.walls | Where-Object { [double]$_.y1 -le ($setbackDepth + 4.0) -and [double]$_.y2 -ge ($setbackDepth - 0.5) }
    })
    if ($frontWalls.Count -gt 0) {
        if ($useYFront) {
            $bU1 = ($frontWalls | Measure-Object -Property y1 -Minimum).Minimum
            $bU2 = ($frontWalls | Measure-Object -Property y2 -Maximum).Maximum
        } else {
            $bU1 = ($frontWalls | Measure-Object -Property x1 -Minimum).Minimum
            $bU2 = ($frontWalls | Measure-Object -Property x2 -Maximum).Maximum
        }
    }
    $drvList = @(if ($null -ne $gf.PSObject.Properties['driveways'] -and $null -ne $gf.driveways) { $gf.driveways })
    $drv = if ($drvList.Count -gt 0) { $drvList[0] } else { $null }
    if ($null -ne $drv) {
        $dU1 = if ($useYFront) { [double]$drv.y1 } else { [double]$drv.x1 }
        $dU2 = if ($useYFront) { [double]$drv.y2 } else { [double]$drv.x2 }
        if ($dU1 -gt (($frontMin + $frontMax) * 0.5)) { $bU2 = [Math]::Min($bU2, $dU1) }
        elseif ($dU2 -lt (($frontMin + $frontMax) * 0.5)) { $bU1 = [Math]::Max($bU1, $dU2) }
    }

    # 1. Ground Floor Base (Plinth + Dark Basalt Cladding <= 20% with coursing joints)
    $gfTopZ = $gfFfl + $gfH
    Add-Rect $MS (EX $bU1) (EY 0.0)    (EX $bU2) (EY $gfFfl)  "A-ELEV-BASE" 0.04 | Out-Null
    Add-Rect $MS (EX $bU1) (EY $gfFfl) (EX $bU2) (EY $gfTopZ) "A-ELEV-BASE" 0.05 | Out-Null

    # Structural column basalt piers & bottom elevation grid bubbles
    $gridCoords = New-Object System.Collections.Generic.List[double]
    $frontCols = @(if ($useYFront) {
        $gf.columns | Where-Object { [double]$_.cx -le ($setbackDepth + 2.5) } | Sort-Object cy
    } else {
        $gf.columns | Where-Object { [double]$_.cy -le ($setbackDepth + 2.5) } | Sort-Object cx
    })
    foreach ($fc in $frontCols) {
        $uPos = if ($useYFront) { [double]$fc.cy } else { [double]$fc.cx }
        if (-not ($gridCoords | Where-Object { [Math]::Abs($_ - $uPos) -lt 0.15 })) { $gridCoords.Add($uPos) }
        if ($uPos -ge ($bU1 - 0.5) -and $uPos -le ($bU2 + 0.5)) {
            $pw = [Math]::Max(0.40, $(if ($useYFront) { [double]$fc.d } else { [double]$fc.w }))
            $pu1 = [Math]::Max($bU1, $uPos - $pw * 0.5); $pu2 = [Math]::Min($bU2, $uPos + $pw * 0.5)
            Add-Rect $MS (EX $pu1) (EY $gfFfl) (EX $pu2) (EY $gfTopZ) "A-ELEV-BASE" 0.04 | Out-Null
            for ($jy = $gfFfl + 0.50; $jy -lt ($gfTopZ - 0.15); $jy += 0.50) {
                Add-Line $MS (EX $pu1) (EY $jy) (EX $pu2) (EY $jy) "A-FURN" | Out-Null
            }
        }
    }

    # Unified regulated signage fascia band at top of GF
    $signBot = $gfTopZ - 0.95; $signTop = $gfTopZ - 0.15
    Add-Line $MS (EX $bU1) (EY $signBot) (EX $bU2) (EY $signBot) "A-ELEV-BASE" | Out-Null
    Add-Line $MS (EX $bU1) (EY $signTop) (EX $bU2) (EY $signTop) "A-SECT-CUT" | Out-Null

    # GF front storefronts/windows + shop signage boxes
    $frontOri = if ($useYFront) { "V" } else { "H" }
    $shopIdx = 1
    foreach ($w in @($gf.windows)) {
        if ([string]$w.orientation -ne $frontOri) { continue }
        $depthCoord = if ($useYFront) { [double]$w.x1 } else { [double]$w.y1 }
        if ($depthCoord -gt ($setbackDepth + 3.0)) { continue }
        $u1 = if ($useYFront) { [double]$w.y1 } else { [double]$w.x1 }
        $u2 = if ($useYFront) { [double]$w.y2 } else { [double]$w.x2 }
        $uMid = ($u1 + $u2) * 0.5
        $isSf = ([string]$w.tag -match "^SF")
        $sill = if ($null -ne $w.PSObject.Properties['sill_m'] -and $null -ne $w.sill_m) { [double]$w.sill_m } elseif ($isSf) { 0.05 } else { 0.85 }
        $wh   = if ($null -ne $w.PSObject.Properties['height_m'] -and $null -ne $w.height_m) { [double]$w.height_m } else { [Math]::Min(3.05, $signBot - $gfFfl - $sill) }
        Add-Rect $MS (EX $u1) (EY ($gfFfl + $sill)) (EX $u2) (EY ($gfFfl + $sill + $wh)) "A-GLAZ" 0.02 | Out-Null
        Add-Line $MS (EX $u1) (EY ($gfFfl + $sill + $wh * 0.76)) (EX $u2) (EY ($gfFfl + $sill + $wh * 0.76)) "A-GLAZ" | Out-Null
        Add-Line $MS (EX $uMid) (EY ($gfFfl + $sill)) (EX $uMid) (EY ($gfFfl + $sill + $wh)) "A-GLAZ" | Out-Null
        if ($prof.HasRetail -and ($u2 - $u1) -ge 1.8) {
            Add-Rect  $MS (EX ($u1 + 0.15)) (EY ($signBot + 0.08)) (EX ($u2 - 0.15)) (EY ($signTop - 0.08)) "A-ELEV-SIGN" 0.02 | Out-Null
            Add-Label $MS (EX $uMid) (EY (($signBot + $signTop) * 0.5)) ("SHOP 0$shopIdx SIGNAGE") 0.19 ([Math]::Max(1.8, ($u2 - $u1) - 0.4)) "A-ELEV-SIGN" "ARCH_BOLD" 5 | Out-Null
            $shopIdx++
        }
    }
    foreach ($d in @($gf.doors)) {
        if ($null -eq $d) { continue }
        $dHostType = if ($null -ne $d.PSObject.Properties['host_type']) { [string]$d.host_type } else { "" }
        if ([string]$d.orientation -ne $frontOri -or $dHostType -eq "gate" -or [string]$d.type -eq "sliding") { continue }
        $depthCoord = if ($useYFront) { [double]$d.x1 } else { [double]$d.y1 }
        if ($depthCoord -gt ($setbackDepth + 3.5)) { continue }
        $u1 = if ($useYFront) { [double]$d.y1 } else { [double]$d.x1 }
        $u2 = if ($useYFront) { [double]$d.y2 } else { [double]$d.x2 }
        $um = ($u1 + $u2) * 0.5
        $dh = if ($null -ne $d.PSObject.Properties['height_m'] -and $null -ne $d.height_m) { [double]$d.height_m } else { 2.40 }
        $connStr = if ($null -ne $d.PSObject.Properties['connects'] -and $null -ne $d.connects) { ($d.connects -join " ") } else { "" }
        $isOfficeEntry = ($prof.HasRetail -and (([string]$d.id -match "LOB|OFF|HQ|D2") -or ($connStr -match "LOBBY|OFFICE")))
        if ($isOfficeEntry) {
            # V6 Chamfered Al-Madinah Heritage Arch Portal around Office HQ Entrance!
            $ox1 = [Math]::Max($bU1 + 0.15, $u1 - 0.55); $ox2 = [Math]::Min($bU2 - 0.15, $u2 + 0.55)
            Add-Poly $MS @((EX $ox1), (EY $gfFfl), (EX $ox1), (EY ($signBot - 0.05)), (EX ($ox1 + 0.42)), (EY ($signTop - 0.05)), (EX ($ox2 - 0.42)), (EY ($signTop - 0.05)), (EX $ox2), (EY ($signBot - 0.05)), (EX $ox2), (EY $gfFfl)) "A-ELEV-ROSH" $false 0.05 | Out-Null
            Add-Label $MS (EX $um) (EY (($signBot + $signTop) * 0.5)) "OFFICE HQ" 0.19 ([Math]::Max(2.0, $ox2 - $ox1 - 0.5)) "A-ELEV-SIGN" "ARCH_BOLD" 5 | Out-Null
        }
        Add-Rect $MS (EX $u1) (EY $gfFfl) (EX $u2) (EY ($gfFfl + $dh)) "A-DOOR" 0.03 | Out-Null
        if ([string]$d.type -eq "double" -or ($u2 - $u1) -ge 1.50) {
            Add-Line $MS (EX $um) (EY $gfFfl) (EX $um) (EY ($gfFfl + $dh)) "A-DOOR" | Out-Null
        }
        if (($gfFfl + $dh) -lt ($signBot - 0.15)) {
            Add-Rect $MS (EX $u1) (EY ($gfFfl + $dh)) (EX $u2) (EY $signBot) "A-GLAZ" | Out-Null
        }
    }
    # 1:12 ADA Ramp with Dual Handrails in Elevation if front ramp exists
    foreach ($rmp in @($gf.ramps)) {
        if ($null -eq $rmp) { continue }
        $ru1 = if ($useYFront) { [double]$rmp.y1 } else { [double]$rmp.x1 }
        $ru2 = if ($useYFront) { [double]$rmp.y2 } else { [double]$rmp.x2 }
        if ($ru2 -gt $ru1) {
            Add-Rect $MS (EX $ru1) (EY 0.0) (EX $ru2) (EY $gfFfl) "A-STAIR" | Out-Null
            Add-Line $MS (EX ($ru1 + 0.05)) (EY $gfFfl) (EX ($ru1 + 0.05)) (EY ($gfFfl + 0.90)) "A-DOOR" | Out-Null
            Add-Line $MS (EX ($ru2 - 0.05)) (EY $gfFfl) (EX ($ru2 - 0.05)) (EY ($gfFfl + 0.90)) "A-DOOR" | Out-Null
            Add-Line $MS (EX ($ru1 + 0.05)) (EY ($gfFfl + 0.90)) (EX ($ru2 - 0.05)) (EY ($gfFfl + 0.90)) "A-DOOR" | Out-Null
            Add-Line $MS (EX ($ru1 + 0.05)) (EY ($gfFfl + 0.55)) (EX ($ru2 - 0.05)) (EY ($gfFfl + 0.55)) "A-DOOR" | Out-Null
        }
    }

    # Open-to-sky driveway sliding gate + optional warehouse silhouette (ONLY when HasWarehouse is true!)
    if ($null -ne $drv) {
        $gu1 = if ($useYFront) { [double]$drv.y1 } else { [double]$drv.x1 }
        $gu2 = if ($useYFront) { [double]$drv.y2 } else { [double]$drv.x2 }
        $gMid = ($gu1 + $gu2) * 0.5
        $gateH = 3.00
        if ($prof.HasWarehouse) {
            $whEaveZ = $gfFfl + $WarehouseClearH
            Add-Rect $MS (EX $gu1) (EY $gateH) (EX $gu2) (EY ($whEaveZ + 0.85)) "A-SECT-BEYD" 0 0.6 | Out-Null
            Add-Line $MS (EX $gu1) (EY $whEaveZ) (EX $gu2) (EY $whEaveZ) "A-SECT-BEYD" 0.6 | Out-Null
            Add-Rect $MS (EX ($gu1 + 0.25)) (EY $gateH) (EX ($gu2 - 0.25)) (EY ($gfFfl + 4.50)) "A-SECT-BEYD" 0 0.6 | Out-Null
            Add-Label $MS (EX $gMid) (EY ($whEaveZ - 0.65)) "WAREHOUSE & SHUTTER\PBEYOND (ALIGNED)" 0.15 ([Math]::Max(2.2, $gu2 - $gu1 - 0.3)) "A-SECT-BEYD" "ARCH_EN" 5 | Out-Null
            Add-Rect $MS (EX ($gu1 + 0.05)) (EY 0.0) (EX ($gu2 - 0.05)) (EY $gateH) "A-DOOR" 0.03 | Out-Null
            Add-Line $MS (EX ($gu1 + 0.05)) (EY 1.00) (EX ($gu2 - 0.05)) (EY 1.00) "A-DOOR" | Out-Null
            for ($bar = $gu1 + 0.35; $bar -lt ($gu2 - 0.25); $bar += 0.32) {
                Add-Line $MS (EX $bar) (EY 1.00) (EX $bar) (EY ($gateH - 0.05)) "A-ELEV-ROSH" | Out-Null
            }
            Add-Rect $MS (EX ($gu1 + 0.20)) (EY 1.75) (EX ($gu2 - 0.20)) (EY 2.35) "A-ELEV-ROSH" | Out-Null
            Add-Label $MS (EX $gMid) (EY 0.52) ("SLIDING GATE ({0:N2}m)" -f ($gu2 - $gu1)) 0.16 ([Math]::Max(2.2, $gu2 - $gu1)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
        } else {
            # Residential Carport / Villa Garage Bay Gate (zero warehouse jargon!)
            Add-Rect $MS (EX ($gu1 + 0.05)) (EY 0.0) (EX ($gu2 - 0.05)) (EY $gateH) "A-DOOR" 0.03 | Out-Null
            for ($bar = $gu1 + 0.45; $bar -lt ($gu2 - 0.35); $bar += 0.40) {
                Add-Line $MS (EX $bar) (EY 0.25) (EX $bar) (EY ($gateH - 0.25)) "A-ELEV-ROSH" | Out-Null
            }
            Add-Label $MS (EX $gMid) (EY ($gateH + 0.42)) ("COVERED GARAGE BAY ({0:N2}m)" -f ($gu2 - $gu1)) 0.16 ([Math]::Max(2.4, $gu2 - $gu1)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
        }
    }

    # 2. Dynamic Upper Floors (1..N above-grade storeys, including repeated typical_count floors!)
    $topSpanU1 = $bU1; $topSpanU2 = $bU2
    $firstRoshU = -9999.0; $firstRoshTopZ = 0.0
    for ($fi = 1; $fi -lt $elevStoreys.Count; $fi++) {
        $stObj = $elevStoreys[$fi]
        $uf = $stObj.Floor
        $isTop = ($fi -eq ($elevStoreys.Count - 1))
        $uFfl = [double]$stObj.Ffl
        $uH   = [double]$stObj.H
        $uTop = if ($isTop) { $paraZ } else { $uFfl + $uH }

        $uBnd = Get-SpecFloorBounds -Floor $uf
        $fu1 = if ($useYFront) { $uBnd.y1 } else { $uBnd.x1 }
        $fu2 = if ($useYFront) { $uBnd.y2 } else { $uBnd.x2 }
        $topSpanU1 = $fu1; $topSpanU2 = $fu2
        Add-Rect $MS (EX $fu1) (EY $uFfl) (EX $fu2) (EY $uTop) "A-ELEV-BODY" 0.05 | Out-Null
        Add-Line $MS (EX $fu1) (EY ($uFfl + 0.18)) (EX $fu2) (EY ($uFfl + 0.18)) "A-FURN" | Out-Null
        if ($isTop) {
            Add-Rect $MS (EX ($fu1 - 0.15)) (EY $roofZ) (EX ($fu2 + 0.15)) (EY ($roofZ + 0.28)) "A-ELEV-BODY" 0.05 | Out-Null
            Add-Rect $MS (EX ($fu1 - 0.12)) (EY $paraZ) (EX ($fu2 + 0.12)) (EY ($paraZ + 0.22)) "A-ELEV-BODY" 0.04 | Out-Null
            for ($fx = $fu1 + 0.45; $fx -le ($fu2 - 1.10); $fx += 1.25) {
                Add-Rect $MS (EX $fx) (EY ($roofZ + 0.46)) (EX ($fx + 0.78)) (EY ($paraZ - 0.28)) "A-ELEV-ROSH" | Out-Null
            }
        } elseif (($fu2 - $fu1) -lt ($bU2 - $bU1 - 1.5)) {
            # Set-back roof terrace parapet railing along exposed lower slab!
            if ($fu1 -gt ($bU1 + 0.6)) { Add-Rect $MS (EX $bU1) (EY $uFfl) (EX $fu1) (EY ($uFfl + 1.10)) "A-GLAZ" 0.02 | Out-Null }
            if ($fu2 -lt ($bU2 - 0.6)) { Add-Rect $MS (EX $fu2) (EY $uFfl) (EX $bU2) (EY ($uFfl + 1.10)) "A-GLAZ" 0.02 | Out-Null }
        }

        $uFrontDepth = if ($useYFront) { $uBnd.x1 } else { $uBnd.y1 }
        foreach ($fw in @($uf.windows)) {
            if ([string]$fw.orientation -ne $frontOri) { continue }
            $wd = if ($useYFront) { [double]$fw.x1 } else { [double]$fw.y1 }
            if ($wd -gt ($uFrontDepth + 3.5)) { continue }
            $wu1 = if ($useYFront) { [double]$fw.y1 } else { [double]$fw.x1 }
            $wu2 = if ($useYFront) { [double]$fw.y2 } else { [double]$fw.x2 }
            $rw = $wu2 - $wu1
            $rh = if ($null -ne $fw.PSObject.Properties['height_m'] -and $null -ne $fw.height_m) { [double]$fw.height_m } else { [Math]::Min(2.20, $uH - 1.30) }
            $rsill = if ($null -ne $fw.PSObject.Properties['sill_m'] -and $null -ne $fw.sill_m) { [double]$fw.sill_m } else { 0.95 }
            $rdep = if ($null -ne $fw.PSObject.Properties['roshan_depth_m'] -and $null -ne $fw.roshan_depth_m) { [double]$fw.roshan_depth_m } else { 0.0 }
            if ($rdep -gt 0.05 -or [string]$fw.tag -match "^R") {
                Add-RoshanBay $MS (EX $wu1) (EY ($uFfl + $rsill)) $rw $rh
                if ($firstRoshU -lt -9000.0) { $firstRoshU = ($wu1 + $wu2) * 0.5; $firstRoshTopZ = $uFfl + $rsill + $rh }
            } else {
                Add-Rect $MS (EX ($wu1 - 0.12)) (EY ($uFfl + $rsill - 0.12)) (EX ($wu2 + 0.12)) (EY ($uFfl + $rsill + $rh + 0.12)) "A-ELEV-BASE" 0.03 | Out-Null
                Add-Rect $MS (EX $wu1) (EY ($uFfl + $rsill)) (EX $wu2) (EY ($uFfl + $rsill + $rh)) "A-GLAZ" 0.03 | Out-Null
                Add-Line $MS (EX (($wu1 + $wu2) * 0.5)) (EY ($uFfl + $rsill)) (EX (($wu1 + $wu2) * 0.5)) (EY ($uFfl + $rsill + $rh)) "A-GLAZ" | Out-Null
                Add-Line $MS (EX $wu1) (EY ($uFfl + $rsill + $rh * 0.5)) (EX $wu2) (EY ($uFfl + $rsill + $rh * 0.5)) "A-GLAZ" | Out-Null
            }
        }
    }
    if ($elevStoreys.Count -le 1) {
        Add-Rect $MS (EX $bU1) (EY $roofZ) (EX $bU2) (EY $paraZ) "A-ELEV-BODY" 0.04 | Out-Null
        Add-Rect $MS (EX ($bU1 - 0.15)) (EY $paraZ) (EX ($bU2 + 0.15)) (EY ($paraZ + 0.22)) "A-ELEV-BODY" 0.04 | Out-Null
    }

    # Recessed Stair Penthouse silhouette on roof (exact synchronized +2.95m top with Section A-A!)
    $topLabelZ = $paraZ + 0.22
    $pentTopZ = $roofZ + 2.95
    $topStairs = @(if ($null -ne $topFl.PSObject.Properties['stairs'] -and $null -ne $topFl.stairs) { $topFl.stairs })
    if ($topStairs.Count -gt 0 -and $null -ne $topStairs[0].PSObject.Properties['enclosure_clear'] -and $null -ne $topStairs[0].enclosure_clear) {
        $ec = $topStairs[0].enclosure_clear
        $pu1 = if ($useYFront) { [double]$ec.y1 } else { [double]$ec.x1 }
        $pu2 = if ($useYFront) { [double]$ec.y2 } else { [double]$ec.x2 }
        $pentZ = $roofZ + 2.75
        if ($pentZ -gt ($paraZ + 0.35)) {
            Add-Rect $MS (EX $pu1) (EY ($paraZ + 0.22)) (EX $pu2) (EY $pentZ) "A-SECT-BEYD" | Out-Null
            Add-Rect $MS (EX ($pu1 - 0.12)) (EY $pentZ) (EX ($pu2 + 0.12)) (EY $pentTopZ) "A-SECT-BEYD" | Out-Null
            Add-Label $MS (EX (($pu1 + $pu2) * 0.5)) (EY (($paraZ + $pentZ) * 0.5 + 0.1)) "STAIR P.H.\P(SET BACK)" 0.15 ([Math]::Max(2.2, $pu2 - $pu1)) "A-SECT-BEYD" "ARCH_EN" 5 | Out-Null
            $topLabelZ = $pentTopZ
        }
    }

    # Top Roshan Mashrabiya Callout Leader (V6 signature detail!)
    if ($firstRoshU -gt -9000.0) {
        $callZ = $topLabelZ + 0.65
        Add-Line  $MS (EX $firstRoshU) (EY ($firstRoshTopZ + 0.20)) (EX $firstRoshU) (EY $callZ) "A-ANNO-DIMS" | Out-Null
        Add-Label $MS (EX ($frontMin + $plotW * 0.38)) (EY ($callZ + 0.55)) "CONTEMPORARY MADINAH ROSHAN BAYS (PROJ <= 1.25m | SILL +0.95m)\P(LASER-CUT MASHRABIYA + CONCEALED ROOF HVAC BEHIND 1.50m PARAPET)" 0.18 15.0 "A-ELEV-ROSH" "ARCH_BOLD" 5 | Out-Null
        $topLabelZ = $callZ + 1.25
    }

    # Dynamic non-overlapping datum level stack on right side!
    $lvlList = New-Object System.Collections.ArrayList
    $null = $lvlList.Add([PSCustomObject]@{ Z = 0.0; Note = "STREET" })
    foreach ($es in $elevStoreys) {
        $null = $lvlList.Add([PSCustomObject]@{ Z = [double]$es.Ffl; Note = "$($es.Label) FFL" })
    }
    $null = $lvlList.Add([PSCustomObject]@{ Z = $roofZ; Note = "ROOF" })
    $null = $lvlList.Add([PSCustomObject]@{ Z = $paraZ; Note = "PARAPET" })
    if ($topLabelZ -gt ($paraZ + 0.5)) { $null = $lvlList.Add([PSCustomObject]@{ Z = $pentTopZ; Note = "PENTHOUSE" }) }
    Add-LevelTagStack $MS (EX ($frontMax + 0.8)) $OriginY ($lvlList.ToArray()) $true 0.68

    # Grid bubbles (including both outer boundary grids!) & overall frontage width dimension strictly BELOW bubbles!
    if (-not ($gridCoords | Where-Object { [Math]::Abs($_ - $frontMin) -lt 0.25 })) { $gridCoords.Add($frontMin) }
    if (-not ($gridCoords | Where-Object { [Math]::Abs($_ - $frontMax) -lt 0.25 })) { $gridCoords.Add($frontMax) }
    $gSorted = @($gridCoords | Sort-Object)
    for ($gi = 0; $gi -lt $gSorted.Count; $gi++) {
        $gTag = if ($Face.ToUpper() -eq "SIDE") { "$($gi + 1)" } else { [string][char](65 + ($gi % 26)) }
        Add-GridLineV $MS (EX $gSorted[$gi]) (EY -1.00) (EY 0.0) $gTag $false $true 0.36
    }
    Add-DimAligned $MS (EX $frontMin) (EY -1.95) (EX $frontMax) (EY -1.95) (EX (($frontMin + $frontMax) * 0.5)) (EY -2.55) | Out-Null

    # Material callout leaders on left side (Typology & FacadePalette driven!)
    $fp = $prof.FacadePalette
    $baseMatLbl = ("$($fp.Accent1Lbl)\PBASE ({0:N0}%)" -f $fp.Accent1Pct)
    $bodyMatLbl = ("$($fp.PrimaryLbl)\PPRIMARY ({0:N0}%)" -f $fp.PrimaryPct)
    Add-Line  $MS (EX ($bU1 + 0.20)) (EY (($gfFfl + $gfTopZ) * 0.5)) (EX ($frontMin - 1.1)) (EY (($gfFfl + $gfTopZ) * 0.5)) "A-ANNO-DIMS" | Out-Null
    Add-Label $MS (EX ($frontMin - 3.6)) (EY (($gfFfl + $gfTopZ) * 0.5)) $baseMatLbl 0.18 4.2 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    if ($elevStoreys.Count -gt 1) {
        Add-Line  $MS (EX ($topSpanU1 + 0.20)) (EY (($gfTopZ + $roofZ) * 0.5)) (EX ($frontMin - 1.1)) (EY (($gfTopZ + $roofZ) * 0.5)) "A-ANNO-DIMS" | Out-Null
        Add-Label $MS (EX ($frontMin - 3.6)) (EY (($gfTopZ + $roofZ) * 0.5)) $bodyMatLbl 0.18 4.2 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    }
    Add-Label $MS (EX (($frontMin + $frontMax) * 0.5)) (EY ($topLabelZ + 1.45)) ("$NumPrefix " + $Title) 0.44 ($plotW + 8.0) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS (EX (($frontMin + $frontMax) * 0.5)) (EY ($topLabelZ + 0.65)) ("$($fp.StyleTitle) (BASE +{0:N2}  |  ROOF +{1:N2}  |  PARAPET +{2:N2})" -f $gfTopZ, $roofZ, $paraZ) 0.21 ($plotW + 8.0) "A-AREA-IDEN" "ARCH_EN" 5 | Out-Null

    return [PSCustomObject]@{
        x1 = $OriginX - 5.9; y1 = $OriginY - 2.9
        x2 = $OriginX + $plotW + 5.8; y2 = $OriginY + $topLabelZ + 2.2
    }
}

function Draw-SpecSection {
    param(
        $MS,
        $Spec,
        [double]$SectionX = -9999.0,
        [double]$OriginX = 0.0,
        [double]$OriginY = 0.0,
        [string]$Title = "LONGITUDINAL SECTION A-A (SCALE 1:100)",
        [double]$ParapetH = 1.50,
        [double]$WarehouseClearH = 6.00,
        [string]$CutAxisOverride = "",
        [string]$NumPrefix = "04."
    )
    $pb = $Spec.project.plot_bounds
    $siteObj = if ($null -ne $Spec.PSObject.Properties['site'] -and $null -ne $Spec.site) { $Spec.site } elseif ($null -ne $Spec.PSObject.Properties['_site'] -and $null -ne $Spec._site) { $Spec._site } else { $null }
    $prof = Get-SpecProfile -Spec $Spec
    $streetSide = Get-SpecStreetSide -Spec $Spec
    $cutAlongX = ($streetSide -eq "W" -or $streetSide -eq "E")
    if ($CutAxisOverride.ToUpper() -eq "Y") { $cutAlongX = $true }
    elseif ($CutAxisOverride.ToUpper() -eq "X") { $cutAlongX = $false }
    $cutAxis   = if ($cutAlongX) { "Y" } else { "X" }

    $plotD1 = if ($cutAlongX) { if ($null -ne $pb) { [double]$pb.x1 } else { 0.0 } } else { if ($null -ne $pb) { [double]$pb.y1 } else { 0.0 } }
    $plotD2 = if ($cutAlongX) { if ($null -ne $pb) { [double]$pb.x2 } else { 36.0 } } else { if ($null -ne $pb) { [double]$pb.y2 } else { 36.0 } }
    $plotD  = $plotD2 - $plotD1

    $rawFloors = @($Spec.floors | Sort-Object { if ($null -ne $_.ffl_m) { [double]$_.ffl_m } else { 0.0 } })
    $gfId = Get-SpecGroundFloorId -Spec $Spec
    $gfFind = @($rawFloors | Where-Object { [string]$_.id -eq $gfId } | Select-Object -First 1)
    $gf = if ($gfFind.Count -gt 0) { $gfFind[0] } else { $rawFloors[0] }

    # Expand storeys including basements (ffl < 0) AND repeated typical_count floors!
    $secStoreys = New-Object System.Collections.ArrayList
    $aboveCurZ = if ($null -ne $gf.PSObject.Properties['ffl_m']) { [double]$gf.ffl_m } else { 0.30 }
    foreach ($fl in $rawFloors) {
        $isBase = (($null -ne $fl.PSObject.Properties['is_basement'] -and [bool]$fl.is_basement) -or ($null -ne $fl.PSObject.Properties['ffl_m'] -and [double]$fl.ffl_m -lt -0.1))
        $fH = if ($null -ne $fl.PSObject.Properties['floor_to_floor_h_m'] -and [double]$fl.floor_to_floor_h_m -gt 0.5) { [double]$fl.floor_to_floor_h_m } else { 3.80 }
        $cnt = if ($null -ne $fl.PSObject.Properties['typical_count'] -and [int]$fl.typical_count -gt 1) { [int]$fl.typical_count } else { 1 }
        if ($isBase) {
            $bFfl = if ($null -ne $fl.PSObject.Properties['ffl_m']) { [double]$fl.ffl_m } else { -$fH }
            $null = $secStoreys.Add([PSCustomObject]@{ Floor = $fl; Ffl = [Math]::Round($bFfl, 2); H = $fH; Label = [string]$fl.id; IsBase = $true; IsGf = $false })
        } else {
            $isGfRow = ([string]$fl.id -eq [string]$gf.id)
            if ($isGfRow -and $null -ne $fl.PSObject.Properties['ffl_m']) { $aboveCurZ = [double]$fl.ffl_m }
            elseif ($cnt -eq 1 -and $null -ne $fl.PSObject.Properties['ffl_m'] -and [double]$fl.ffl_m -gt $aboveCurZ) { $aboveCurZ = [double]$fl.ffl_m }
            for ($r = 0; $r -lt $cnt; $r++) {
                $lbl = if ($cnt -gt 1) { "$($fl.id)-$($r + 1)" } else { [string]$fl.id }
                $null = $secStoreys.Add([PSCustomObject]@{ Floor = $fl; Ffl = [Math]::Round($aboveCurZ, 2); H = $fH; Label = $lbl; IsBase = $false; IsGf = ($isGfRow -and $r -eq 0) })
                $aboveCurZ += $fH
            }
        }
    }
    $topSt = $secStoreys[$secStoreys.Count - 1]
    $gfFfl = if ($null -ne $gf.PSObject.Properties['ffl_m']) { [double]$gf.ffl_m } else { 0.30 }
    $gfH   = if ($null -ne $gf.PSObject.Properties['floor_to_floor_h_m']) { [double]$gf.floor_to_floor_h_m } else { 4.20 }
    $roofZ = [Math]::Round($topSt.Ffl + $topSt.H, 2)
    $paraZ = [Math]::Round($roofZ + $ParapetH, 2)

    $whRidgeRise = 0.85
    if ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['levels'] -and $null -ne $siteObj.levels) {
        if ($null -ne $siteObj.levels.PSObject.Properties['wh_clear'] -and $null -ne $siteObj.levels.wh_clear) { $WarehouseClearH = [double]$siteObj.levels.wh_clear }
        if ($null -ne $siteObj.levels.PSObject.Properties['parapet'] -and $null -ne $siteObj.levels.parapet) { $paraZ = [double]$siteObj.levels.parapet }
        if ($null -ne $siteObj.levels.PSObject.Properties['wh_eaves'] -and $null -ne $siteObj.levels.PSObject.Properties['wh_ridge']) {
            $whRidgeRise = [Math]::Max(0.45, [double]$siteObj.levels.wh_ridge - [double]$siteObj.levels.wh_eaves)
        }
    }

    # Resolve Section Cut Coordinate (honors explicit param, _site.section_AA_x/y, stair midpoint, or plot center)
    if ($SectionX -lt -9000.0) {
        $gfStairs = @(if ($null -ne $gf.PSObject.Properties['stairs'] -and $null -ne $gf.stairs) { $gf.stairs })
        if ($null -ne $siteObj -and -not $cutAlongX -and $null -ne $siteObj.PSObject.Properties['section_AA_x'] -and $null -ne $siteObj.section_AA_x) {
            $SectionX = [double]$siteObj.section_AA_x
        } elseif ($null -ne $siteObj -and $cutAlongX -and $null -ne $siteObj.PSObject.Properties['section_AA_y'] -and $null -ne $siteObj.section_AA_y) {
            $SectionX = [double]$siteObj.section_AA_y
        } elseif ($gfStairs.Count -gt 0 -and $null -ne $gfStairs[0].PSObject.Properties['enclosure_clear'] -and $null -ne $gfStairs[0].enclosure_clear) {
            $ec = $gfStairs[0].enclosure_clear
            $SectionX = if ($cutAlongX) { ([double]$ec.y1 + [double]$ec.y2) * 0.5 } else { ([double]$ec.x1 + [double]$ec.x2) * 0.5 }
        } elseif ($null -ne $pb) {
            $SectionX = if ($cutAlongX) { ([double]$pb.y1 + [double]$pb.y2) * 0.5 } else { ([double]$pb.x1 + [double]$pb.x2) * 0.5 }
        } else { $SectionX = 10.0 }
    }

    function SX([double]$d) { return $OriginX + ($d - $plotD1) }
    function SY([double]$z) { return $OriginY + $z }

    # 1. Ground grade line, earth hatching & V6 Context (DesignCenter Palm Tree + Sedan in Front Setback!)
    Add-Line      $MS (SX ($plotD1 - 1.8)) (SY 0.0) (SX ($plotD2 + 1.5)) (SY 0.0) "A-SECT-CUT" | Out-Null
    Add-HatchRect $MS (SX ($plotD1 - 1.8)) (SY -0.45) (SX ($plotD2 + 1.5)) (SY 0.0) "ANSI31" 0.06 0.0 "A-FURN" | Out-Null
    Add-Line      $MS (SX $plotD1) (SY -1.5) (SX $plotD1) (SY ($paraZ + 0.5)) "A-SITE-BNDY" 1.2 | Out-Null
    Add-Line      $MS (SX $plotD2) (SY -1.5) (SX $plotD2) (SY ($paraZ + 0.5)) "A-SITE-BNDY" 1.2 | Out-Null

    $sbDepthSec = if ($cutAlongX) {
        if ($null -ne $Spec.project.PSObject.Properties['front_setback_x']) { [double]$Spec.project.front_setback_x } else { 0.0 }
    } else {
        if ($null -ne $Spec.project.PSObject.Properties['front_setback_y']) { [double]$Spec.project.front_setback_y } else { 0.0 }
    }
    if ($sbDepthSec -ge 3.5) {
        Add-Rect $MS (SX $plotD1) (SY 0.0) (SX ($plotD1 + $sbDepthSec - 0.8)) (SY 0.10) "A-SITE-ROAD" | Out-Null
        try { Insert-ProBlock $MS "Car - sedan  side"     (SX ($plotD1 + $sbDepthSec * 0.42)) (SY 0.80) 0.0254 0.0254 0.0 -86.99 24.67  "A-FURN"  | Out-Null } catch {}
        try { Insert-ProBlock $MS "Tree - palm elevation" (SX ($plotD1 - 1.20))               (SY 2.95) 0.028  0.028  0.0   4.77 100.58 "A-STAIR" | Out-Null } catch {}
        Add-Label $MS (SX ($plotD1 + $sbDepthSec * 0.42)) (SY 2.25) ("FRONT SETBACK\P& PARKING ({0:N2}m)" -f $sbDepthSec) 0.19 ([Math]::Max(3.2, $sbDepthSec - 1.2)) "A-ANNO-TEXT" "ARCH_EN" 5 | Out-Null
    }

    $whEnvs = @($gf.allowed_envelope_rects | Where-Object { $null -ne $_ -and $null -ne $_.PSObject.Properties['id'] -and [string]$_.id -match "WAREHOUSE|WH" })
    $hasWarehouse = ($whEnvs.Count -gt 0)
    $topLabelZ = $paraZ
    $zoneBreaks = New-Object System.Collections.Generic.List[double]
    $zoneBreaks.Add($plotD1); $zoneBreaks.Add($plotD2)
    $frontBlockEnd = -9999.0; $whStart = 9999.0; $frontBlockStart = 9999.0

    # 2. Cut TRUE built slabs & walls along SectionX on every storey (supports basements + repeated typical floors!)
    $slabT = 0.30
    $minStructZ = -1.60
    for ($si = 0; $si -lt $secStoreys.Count; $si++) {
        $stRow = $secStoreys[$si]
        $fl    = $stRow.Floor
        $isGf  = [bool]$stRow.IsGf
        $isBase = [bool]$stRow.IsBase
        $isTop = ($si -eq ($secStoreys.Count - 1))
        $zBot  = [double]$stRow.Ffl
        $fH    = [double]$stRow.H
        $zTop  = $zBot + $fH
        if ($isBase -and ($zBot - 0.85) -lt $minStructZ) { $minStructZ = $zBot - 0.85 }

        # True built spans intersected by the section cut (from rooms + walls + cores!)
        $spans = Get-SpecSectionSpans -Floor $fl -CutCoord $SectionX -CutAxis $cutAxis
        foreach ($sp in @($spans)) {
            $sa = [double]$sp.a; $sb = [double]$sp.b
            if ($isGf) {
                if (-not ($zoneBreaks | Where-Object { [Math]::Abs($_ - $sa) -lt 0.4 })) { $zoneBreaks.Add($sa) }
                if (-not ($zoneBreaks | Where-Object { [Math]::Abs($_ - $sb) -lt 0.4 })) { $zoneBreaks.Add($sb) }
            }
            $inWh = $false
            if ($isGf -and $hasWarehouse) {
                $sMid = ($sa + $sb) * 0.5
                foreach ($we in $whEnvs) {
                    $weA = if ($cutAlongX) { [double]$we.x1 } else { [double]$we.y1 }
                    $weB = if ($cutAlongX) { [double]$we.x2 } else { [double]$we.y2 }
                    if ($sMid -ge ($weA - 0.2) -and $sMid -le ($weB + 0.2)) { $inWh = $true; break }
                }
            }
            if ($inWh) {
                if ($sa -lt $whStart) { $whStart = $sa }
                # Warehouse grade slab + V6 Pitched Insulated Steel Roof Truss WITH Web Struts & 6.00m Clear Dim!
                Add-HatchRect $MS (SX $sa) (SY 0.0) (SX $sb) (SY $gfFfl) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                Add-Rect      $MS (SX $sa) (SY 0.0) (SX $sb) (SY $gfFfl) "A-SECT-CUT" 0.04 | Out-Null
                $eaveZ  = $gfFfl + $WarehouseClearH
                $ridgeZ = $eaveZ + $whRidgeRise
                $eMid   = ($sa + $sb) * 0.5
                $halfSp = [Math]::Max(1.0, ($sb - $sa) * 0.5)
                Add-Poly $MS @((SX $sa),(SY ($eaveZ + 0.25)), (SX $eMid),(SY ($ridgeZ + 0.25)), (SX $sb),(SY ($eaveZ + 0.25))) "A-SECT-CUT" $false 0.05 | Out-Null
                Add-Poly $MS @((SX $sa),(SY $eaveZ), (SX $eMid),(SY $ridgeZ), (SX $sb),(SY $eaveZ)) "A-SECT-CUT" $false 0.03 | Out-Null
                Add-Line $MS (SX $sa) (SY $eaveZ) (SX $sb) (SY $eaveZ) "A-STAIR" | Out-Null
                # Truss vertical web members!
                $webStep = ($sb - $sa) / 6.0
                for ($tx = $sa + $webStep; $tx -lt ($sb - 0.5); $tx += $webStep) {
                    $wyTop = $eaveZ + ($whRidgeRise * (1.0 - [Math]::Abs($tx - $eMid) / $halfSp))
                    Add-Line $MS (SX $tx) (SY $eaveZ) (SX $tx) (SY $wyTop) "A-STAIR" | Out-Null
                }
                Add-DimAligned $MS (SX ($sb - 0.65)) (SY $gfFfl) (SX ($sb - 0.65)) (SY $eaveZ) (SX ($sb - 0.65)) (SY ($gfFfl + $WarehouseClearH * 0.5)) "A-ANNO-IDIM" 0.20 | Out-Null
                Add-Label $MS (SX ($eMid - 0.40)) (SY ($gfFfl + $WarehouseClearH * 0.50)) ("REAR WAREHOUSE HALL\P{0:N1}m CLEAR SPAN  |  CLEAR H = {1:N2}m" -f ($sb - $sa), $WarehouseClearH) 0.22 ([Math]::Max(3.0, ($sb - $sa) - 2.6)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
                Add-Label $MS (SX $eMid) (SY ($ridgeZ + 0.75)) "100mm PIR INSULATED SANDWICH ROOF (SBC 601)" 0.18 ([Math]::Max(5.0, ($sb - $sa))) "A-ANNO-TEXT" "ARCH_EN" 5 | Out-Null
            } else {
                if ($isGf) {
                    if ($sa -lt $frontBlockStart) { $frontBlockStart = $sa }
                    if ($sb -gt $frontBlockEnd)   { $frontBlockEnd = $sb }
                }
                # True building RC floor slab + Dashed Suspended Drop Ceiling (handles basements below grade!)
                $slabBot = if ($isGf -and -not $prof.HasBasement) { 0.0 } else { $zBot - $slabT }
                Add-HatchRect $MS (SX $sa) (SY $slabBot) (SX $sb) (SY $zBot) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                Add-Rect      $MS (SX $sa) (SY $slabBot) (SX $sb) (SY $zBot) "A-SECT-CUT" 0.04 | Out-Null
                if ($isBase) {
                    # Concrete basement raft / retaining edge seal
                    Add-HatchRect $MS (SX ($sa - 0.25)) (SY ($zBot - $slabT)) (SX ($sb + 0.25)) (SY ($zBot - $slabT - 0.25)) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                    Add-Rect      $MS (SX ($sa - 0.25)) (SY ($zBot - $slabT)) (SX ($sb + 0.25)) (SY ($zBot - $slabT - 0.25)) "A-SECT-CUT" 0.03 | Out-Null
                }
                # Dashed acoustic/MEP drop ceiling 0.45m below slab soffit
                Add-Line $MS (SX ($sa + 0.25)) (SY ($zTop - 0.55)) (SX ($sb - 0.25)) (SY ($zTop - 0.55)) "A-SITE-SETB" 0.6 | Out-Null
                # Green vertical floor-to-floor clear height dimension on left side of front block!
                Add-DimAligned $MS (SX ($sa - 0.65)) (SY $zBot) (SX ($sa - 0.65)) (SY $zTop) (SX ($sa - 0.65)) (SY (($zBot + $zTop) * 0.5)) "A-ANNO-IDIM" 0.19 | Out-Null

                if ($isTop) {
                    Add-HatchRect $MS (SX $sa) (SY $zTop) (SX $sb) (SY ($zTop + $slabT)) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                    Add-Rect      $MS (SX $sa) (SY $zTop) (SX $sb) (SY ($zTop + $slabT)) "A-SECT-CUT" 0.04 | Out-Null
                    Add-HatchRect $MS (SX $sa) (SY ($zTop + $slabT)) (SX ($sa + 0.25)) (SY $paraZ) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                    Add-Rect      $MS (SX $sa) (SY ($zTop + $slabT)) (SX ($sa + 0.25)) (SY $paraZ) "A-SECT-CUT" 0.04 | Out-Null
                    Add-HatchRect $MS (SX ($sb - 0.25)) (SY ($zTop + $slabT)) (SX $sb) (SY $paraZ) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                    Add-Rect      $MS (SX ($sb - 0.25)) (SY ($zTop + $slabT)) (SX $sb) (SY $paraZ) "A-SECT-CUT" 0.04 | Out-Null
                    # Concealed Roof HVAC Unit behind 1.50m parapet (V6 detail!)
                    if (($sb - $sa) -ge 6.0) {
                        $hvX = $sa + 1.1
                        Add-Rect  $MS (SX $hvX) (SY ($zTop + $slabT)) (SX ($hvX + 1.9)) (SY ($zTop + $slabT + 0.95)) "A-FURN" | Out-Null
                        Add-Label $MS (SX ($hvX + 0.95)) (SY ($zTop + $slabT + 0.48)) "HVAC" 0.17 1.7 "A-FURN" "ARCH_EN" 5 | Out-Null
                    }
                }
            }
        }

        # Cut walls intersected by SectionX
        $cutWalls = @(if ($cutAlongX) {
            $fl.walls | Where-Object { [double]$_.y1 -le ($SectionX + 0.02) -and [double]$_.y2 -ge ($SectionX - 0.02) }
        } else {
            $fl.walls | Where-Object { [double]$_.x1 -le ($SectionX + 0.02) -and [double]$_.x2 -ge ($SectionX - 0.02) }
        })
        $lastFootingPos = -9999.0
        $sortedCutWalls = @($cutWalls | Sort-Object { if ($cutAlongX) { [double]$_.x1 } else { [double]$_.y1 } })
        $cutWallCenters = New-Object System.Collections.Generic.List[double]
        foreach ($cw in $sortedCutWalls) {
            $wa = if ($cutAlongX) { [double]$cw.x1 } else { [double]$cw.y1 }
            $wb = if ($cutAlongX) { [double]$cw.x2 } else { [double]$cw.y2 }
            $wThick = $wb - $wa
            $cutWallCenters.Add(($wa + $wb) * 0.5)
            $hUse = $fH
            if ($isGf -and $hasWarehouse) {
                $wMid = ($wa + $wb) * 0.5
                foreach ($we in $whEnvs) {
                    $weA = if ($cutAlongX) { [double]$we.x1 } else { [double]$we.y1 }
                    $weB = if ($cutAlongX) { [double]$we.x2 } else { [double]$we.y2 }
                    if ($wMid -ge ($weA - 0.3) -and $wMid -le ($weB + 0.3)) { $hUse = $WarehouseClearH + 0.25 }
                }
            }
            Add-HatchRect $MS (SX $wa) (SY $zBot) (SX $wb) (SY ($zBot + $hUse)) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
            Add-Rect      $MS (SX $wa) (SY $zBot) (SX $wb) (SY ($zBot + $hUse)) "A-SECT-CUT" 0.04 | Out-Null

            if ((($isGf -and -not $prof.HasBasement) -or $isBase) -and $wThick -ge 0.18) {
                $fMid = ($wa + $wb) * 0.5
                if (($fMid - $lastFootingPos) -ge 1.45) {
                    $fTop = if ($isBase) { $zBot - $slabT } else { -0.85 }
                    $fBot = $fTop - 0.50
                    Add-HatchRect $MS (SX ($fMid - 0.60)) (SY $fBot) (SX ($fMid + 0.60)) (SY $fTop) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                    Add-Rect      $MS (SX ($fMid - 0.60)) (SY $fBot) (SX ($fMid + 0.60)) (SY $fTop) "A-SECT-CUT" 0.03 | Out-Null
                    if (-not $isBase) { Add-Rect $MS (SX ($fMid - 0.15)) (SY $fTop) (SX ($fMid + 0.15)) (SY 0.0) "A-SECT-CUT" 0.03 | Out-Null }
                    $lastFootingPos = $fMid
                }
            }
        }
        foreach ($sp in @($spans)) {
            $sa = [double]$sp.a; $sb = [double]$sp.b
            $inWhSp = $false
            if ($isGf -and $hasWarehouse) {
                $sMid = ($sa + $sb) * 0.5
                foreach ($we in $whEnvs) {
                    $weA = if ($cutAlongX) { [double]$we.x1 } else { [double]$we.y1 }
                    $weB = if ($cutAlongX) { [double]$we.x2 } else { [double]$we.y2 }
                    if ($sMid -ge ($weA - 0.2) -and $sMid -le ($weB + 0.2)) { $inWhSp = $true; break }
                }
            }
            if ($inWhSp) { continue }
            foreach ($edgeD in @($sa, $sb)) {
                $hasWall = $false
                foreach ($wcPos in $cutWallCenters) { if ([Math]::Abs($wcPos - $edgeD) -le 0.45) { $hasWall = $true; break } }
                if (-not $hasWall) {
                    $edIn = if ($edgeD -eq $sa) { $edgeD + 0.20 } else { $edgeD - 0.20 }
                    $ea = [Math]::Min($edgeD, $edIn); $eb = [Math]::Max($edgeD, $edIn)
                    $lintelZ = [Math]::Min($zTop - 0.35, $zBot + 2.40)
                    Add-Rect      $MS (SX $ea) (SY $zBot)    (SX $eb) (SY $lintelZ) "A-GLAZ" 0.02 | Out-Null
                    Add-HatchRect $MS (SX $ea) (SY $lintelZ) (SX $eb) (SY $zTop)    "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                    Add-Rect      $MS (SX $ea) (SY $lintelZ) (SX $eb) (SY $zTop)    "A-SECT-CUT" 0.03 | Out-Null
                }
            }
        }

        # 3. TRUE STEPPED STAIRCASE IN SECTION + ROOF STAIR PENTHOUSE ABOVE TOP FLIGHT!
        foreach ($st in @($fl.stairs)) {
            $ec = $st.enclosure_clear
            if ($null -eq $ec) { continue }
            $ecCutMid = if ($cutAlongX) { ([double]$ec.y1 + [double]$ec.y2) * 0.5 } else { ([double]$ec.x1 + [double]$ec.x2) * 0.5 }
            if ([Math]::Abs($SectionX - $ecCutMid) -le 4.5) {
                $nRisers = if ($null -ne $st.total_risers) { [int]$st.total_risers } else { 24 }
                $halfR = [int][Math]::Floor($nRisers / 2)
                $rH = $fH / [double]$nRisers
                $stFlts = @(if ($null -ne $st.PSObject.Properties['flights'] -and $null -ne $st.flights) { $st.flights })
                $flt = if ($stFlts.Count -gt 0) { $stFlts[0] } else { $null }
                $ecD1 = if ($cutAlongX) { [double]$ec.x1 } else { [double]$ec.y1 }
                $ecD2 = if ($cutAlongX) { [double]$ec.x2 } else { [double]$ec.y2 }
                $sd1 = if ($null -ne $flt) { if ($cutAlongX) { [double]$flt.x1 } else { [double]$flt.y1 } } else { $ecD1 + 1.1 }
                $sd2 = if ($null -ne $flt) { if ($cutAlongX) { [double]$flt.x2 } else { [double]$flt.y2 } } else { $ecD2 - 1.1 }
                $treadRun = ($sd2 - $sd1) / [Math]::Max(1, $halfR)
                $midZ = $zBot + $halfR * $rH

                $ptsUp = New-Object System.Collections.Generic.List[double]
                for ($r = 0; $r -lt $halfR; $r++) {
                    $rd = $sd1 + $r * $treadRun; $rz = $zBot + $r * $rH
                    $ptsUp.Add((SX $rd)); $ptsUp.Add((SY $rz))
                    $ptsUp.Add((SX $rd)); $ptsUp.Add((SY ($rz + $rH)))
                    $ptsUp.Add((SX ($rd + $treadRun))); $ptsUp.Add((SY ($rz + $rH)))
                }
                Add-Poly $MS ($ptsUp.ToArray()) "A-STAIR" $false 0.03 | Out-Null
                Add-Line $MS (SX $sd1) (SY ($zBot - 0.16)) (SX $sd2) (SY ($midZ - 0.16)) "A-STAIR" | Out-Null
                Add-Rect $MS (SX $sd2) (SY ($midZ - 0.18)) (SX $ecD2) (SY $midZ) "A-SECT-CUT" 0.03 | Out-Null

                $ptsDn = New-Object System.Collections.Generic.List[double]
                for ($r = 0; $r -lt ($nRisers - $halfR); $r++) {
                    $rd = $sd2 - $r * $treadRun; $rz = $midZ + $r * $rH
                    $ptsDn.Add((SX $rd)); $ptsDn.Add((SY $rz))
                    $ptsDn.Add((SX $rd)); $ptsDn.Add((SY ($rz + $rH)))
                    $ptsDn.Add((SX ($rd - $treadRun))); $ptsDn.Add((SY ($rz + $rH)))
                }
                Add-Poly $MS ($ptsDn.ToArray()) "A-SECT-BEYD" $false 0 0.6 | Out-Null

                if ($isTop) {
                    $pentZ = $zTop + 2.75
                    $pentRoofTop = $zTop + 2.95
                    Add-HatchRect $MS (SX ($ecD1 - 0.20)) (SY $zTop) (SX $ecD1) (SY $pentZ) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                    Add-Rect      $MS (SX ($ecD1 - 0.20)) (SY $zTop) (SX $ecD1) (SY $pentZ) "A-SECT-CUT" 0.04 | Out-Null
                    Add-HatchRect $MS (SX $ecD2) (SY $zTop) (SX ($ecD2 + 0.20)) (SY $pentZ) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                    Add-Rect      $MS (SX $ecD2) (SY $zTop) (SX ($ecD2 + 0.20)) (SY $pentZ) "A-SECT-CUT" 0.04 | Out-Null
                    Add-HatchRect $MS (SX ($ecD1 - 0.35)) (SY $pentZ) (SX ($ecD2 + 0.35)) (SY $pentRoofTop) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                    Add-Rect      $MS (SX ($ecD1 - 0.35)) (SY $pentZ) (SX ($ecD2 + 0.35)) (SY $pentRoofTop) "A-SECT-CUT" 0.04 | Out-Null
                    Add-Label     $MS (SX (($ecD1 + $ecD2) * 0.5)) (SY ($zTop + 1.45)) "ROOF STAIR\PPENTHOUSE" 0.17 ([Math]::Max(2.2, $ecD2 - $ecD1)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
                    if ($pentRoofTop -gt $topLabelZ) { $topLabelZ = $pentRoofTop }
                }
            }
        }

        # Room labels cleanly centered in EVERY cut room
        foreach ($rm in @($fl.rooms)) {
            $rmName = if ($null -ne $rm.PSObject.Properties['name'] -and -not [string]::IsNullOrWhiteSpace([string]$rm.name)) { ([string]$rm.name).ToUpper() } else { ([string]$rm.id).ToUpper() }
            if ($rmName -match "WAREHOUSE|STAIR") { continue }
            foreach ($rr in @($rm.rects)) {
                $hit = if ($cutAlongX) { ([double]$rr.y1 -le $SectionX -and [double]$rr.y2 -ge $SectionX) } else { ([double]$rr.x1 -le $SectionX -and [double]$rr.x2 -ge $SectionX) }
                if ($hit) {
                    $ra = if ($cutAlongX) { [double]$rr.x1 } else { [double]$rr.y1 }
                    $rb = if ($cutAlongX) { [double]$rr.x2 } else { [double]$rr.y2 }
                    $spanD = $rb - $ra
                    if ($spanD -ge 1.25) {
                        $rmMid = ($ra + $rb) * 0.5
                        $txtW  = [Math]::Max(1.0, $spanD - 0.35)
                        $lblH  = [Math]::Max(0.14, [Math]::Min(0.22, $txtW / ([Math]::Max(8, $rmName.Length) * 0.52)))
                        Add-Label $MS (SX $rmMid) (SY ($zBot + $fH * 0.50)) $rmName $lblH $txtW "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
                    }
                    break
                }
            }
        }
    }

    # Rear Open Courtyard Paving + V6 Perimeter Yard Wall Beyond (H = 3.00m)!
    if ($frontBlockEnd -gt -9000.0 -and $whStart -lt 9000.0 -and ($whStart - $frontBlockEnd) -ge 3.0) {
        Add-Rect  $MS (SX $frontBlockEnd) (SY 0.0) (SX $whStart) (SY 0.16) "A-SITE-ROAD" | Out-Null
        Add-Line  $MS (SX $frontBlockEnd) (SY 3.16) (SX $whStart) (SY 3.16) "A-WALL-FENC" | Out-Null
        $cMid = ($frontBlockEnd + $whStart) * 0.5
        Add-Label $MS (SX $cMid) (SY 3.55) "PERIMETER YARD WALL BEYOND (H = 3.00m)" 0.18 ([Math]::Max(5.0, $whStart - $frontBlockEnd - 0.5)) "A-WALL-FENC" "ARCH_EN" 5 | Out-Null
        Add-Label $MS (SX $cMid) (SY 1.55) ("REAR COURTYARD & TRUCK K-TURN APRON\P({0:N2}m OPEN DEPTH)" -f ($whStart - $frontBlockEnd)) 0.21 ([Math]::Max(5.0, $whStart - $frontBlockEnd - 0.8)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    }

    # Color-Coded Underground Tanks below grade (Blue Potable, Orange Septic, Red Fire — staggered & strictly above dim chain!)
    $minTankZ = -1.60
    if ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['tanks'] -and $null -ne $siteObj.tanks) {
        $drawnTankZones = New-Object System.Collections.ArrayList
        foreach ($tk in @($siteObj.tanks)) {
            $tr = Get-TankRect -Tank $tk
            if ($null -eq $tr) { continue }
            $ta = if ($cutAlongX) { $tr.x1 } else { $tr.y1 }
            $tb = if ($cutAlongX) { $tr.x2 } else { $tr.y2 }
            $td = if ($null -ne $tk.PSObject.Properties['depth_m'] -and [double]$tk.depth_m -gt 0.2) { [double]$tk.depth_m } else { 1.80 }
            $tId = ([string]$tk.id).ToUpper()
            $tLay = if ($tId -match "FIRE") { "A-EGRESS" } elseif ($tId -match "SEP|BAY") { "A-ELEV-ROSH" } else { "A-GLAZ" }
            $overlapCnt = 0
            foreach ($dz in $drawnTankZones) { if ($ta -lt $dz.b -and $tb -gt $dz.a) { $overlapCnt++ } }
            $null = $drawnTankZones.Add([PSCustomObject]@{ a = $ta; b = $tb })
            $tankBot = -0.30 - $td
            if ($tankBot -lt $minTankZ) { $minTankZ = $tankBot }
            $ltSc = if ($overlapCnt -gt 0) { 0.35 } else { 0.7 }
            Add-Rect  $MS (SX $ta) (SY $tankBot) (SX $tb) (SY -0.30) $tLay 0 $ltSc | Out-Null
            $lblZ = if ($overlapCnt -eq 0) { -0.30 - $td * 0.30 } else { $tankBot + 0.45 }
            $volTxt = if ($null -ne $tk.PSObject.Properties['vol_m3'] -and [double]$tk.vol_m3 -gt 0) { (" ({0:N0}m3)" -f [double]$tk.vol_m3) } else { "" }
            Add-Label $MS (SX (($ta + $tb) * 0.5)) (SY $lblZ) ("$tId$volTxt") 0.14 ([Math]::Max(1.8, $tb - $ta)) $tLay "ARCH_BOLD" 5 | Out-Null
        }
    }

    # Zone + overall plot depth dimensions strictly BELOW all underground tanks & basements!
    $lowestZ = [Math]::Min($minTankZ, $minStructZ)
    $dimY1 = [Math]::Min(-2.35, $lowestZ - 0.65)
    $dimY2 = $dimY1 - 0.90
    $zSorted = @($zoneBreaks | Sort-Object)
    for ($zi = 0; $zi -lt ($zSorted.Count - 1); $zi++) {
        $za = [double]$zSorted[$zi]; $zb = [double]$zSorted[$zi + 1]
        if (($zb - $za) -ge 2.0) {
            Add-DimAligned $MS (SX $za) (SY ($lowestZ - 0.15)) (SX $zb) (SY ($lowestZ - 0.15)) (SX (($za + $zb) * 0.5)) (SY $dimY1) | Out-Null
        }
    }

    # Dynamic non-overlapping datum level stack on right side!
    $lvlList = New-Object System.Collections.ArrayList
    $null = $lvlList.Add([PSCustomObject]@{ Z = 0.0; Note = "STREET" })
    foreach ($stRow in $secStoreys) {
        $null = $lvlList.Add([PSCustomObject]@{ Z = [double]$stRow.Ffl; Note = "$($stRow.Label) FFL" })
    }
    if ($hasWarehouse) { $null = $lvlList.Add([PSCustomObject]@{ Z = ($gfFfl + $WarehouseClearH); Note = "WH EAVE" }) }
    $null = $lvlList.Add([PSCustomObject]@{ Z = $roofZ; Note = "ROOF" })
    $null = $lvlList.Add([PSCustomObject]@{ Z = $paraZ; Note = "PARAPET" })
    if ($topLabelZ -gt ($paraZ + 0.4)) { $null = $lvlList.Add([PSCustomObject]@{ Z = $topLabelZ; Note = "PENTHOUSE" }) }
    Add-LevelTagStack $MS (SX ($plotD2 + 0.8)) $OriginY ($lvlList.ToArray()) $true 0.68

    Add-DimAligned $MS (SX $plotD1) (SY ($lowestZ - 0.15)) (SX $plotD2) (SY ($lowestZ - 0.15)) (SX (($plotD1 + $plotD2) * 0.5)) (SY $dimY2) | Out-Null
    Add-Label $MS (SX (($plotD1 + $plotD2) * 0.5)) (SY ($topLabelZ + 1.35)) ("$NumPrefix " + $Title + (" (CUT AT {0}={1:N2})" -f $cutAxis, $SectionX)) 0.42 ($plotD + 6.0) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    return [PSCustomObject]@{
        x1 = $OriginX - 2.6; y1 = $OriginY + $dimY2 - 0.65
        x2 = $OriginX + $plotD + 5.8; y2 = $OriginY + $topLabelZ + 2.2
    }
}

# ==============================================================================
# V1.5 TYPOLOGY-AGNOSTIC RIGHT SIDEBAR FOR SHEETS A-201 / A-202
# Giant True North Compass + Survey Coordinates Table + Architectural Design Notes + Title Block
# ==============================================================================
function Draw-SpecElevSectSidebar {
    param(
        $MS, $Spec, $SiteObj, $Metrics,
        [double]$x1, [double]$y1, [double]$y2, [double]$Width = 18.0,
        [string]$ProjName = "ARCHITECTURAL DESIGN PACKAGE",
        [string]$OptCode = "A",
        [string]$SheetNo = "A-201",
        [string]$SheetSub = "ELEVATION & SECTION"
    )
    $x2 = $x1 + $Width; $xm = ($x1 + $x2) * 0.5
    $prof = Get-SpecProfile -Spec $Spec
    $northAz = if ($null -ne $SiteObj -and $null -ne $SiteObj.PSObject.Properties['north_azimuth_deg'] -and $null -ne $SiteObj.north_azimuth_deg) { [double]$SiteObj.north_azimuth_deg } else { 0.0 }

    # 1. Giant True North Compass (Top of Sidebar)
    $ny = $y2 - 4.2
    Add-NorthArrow $MS $xm $ny 2.35 $northAz
    Add-Label $MS $xm ($ny - 3.35) ("TRUE NORTH ({0:N1} DEG AZIMUTH)\PFROM OFFICIAL SITE SURVEY" -f $northAz) 0.22 ($Width - 1.0) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    # 2. Official Site Survey Coordinates Table (honors survey_coords OR plot_polygon vertices OR plot_bounds!)
    $survTop = $ny - 4.75
    $survNo = if ($null -ne $Spec.project.PSObject.Properties['survey'] -and -not [string]::IsNullOrWhiteSpace([string]$Spec.project.survey)) { "SURVEY #$($Spec.project.survey)" } else { "SITE SURVEY BOUNDARY COORDS" }
    $cRows = New-Object System.Collections.ArrayList
    if ($null -ne $Spec.project.PSObject.Properties['survey_coords'] -and @($Spec.project.survey_coords).Count -gt 0) {
        foreach ($pt in @($Spec.project.survey_coords)) { $null = $cRows.Add(@([string]$pt.id, [string]$pt.n, [string]$pt.e)) }
    } elseif ($prof.HasPolygon) {
        $pIdx = 1
        foreach ($vp in @($Spec.project.plot_polygon)) {
            $null = $cRows.Add(@(("PT-{0:D2}" -f $pIdx), ("{0:N2} N" -f [double]$vp[1]), ("{0:N2} E" -f [double]$vp[0])))
            $pIdx++
        }
    } else {
        $pb = $Spec.project.plot_bounds
        $wP = if ($null -ne $pb) { [double]$pb.x2 - [double]$pb.x1 } else { 24.0 }
        $dP = if ($null -ne $pb) { [double]$pb.y2 - [double]$pb.y1 } else { 36.0 }
        $null = $cRows.Add(@("PT-01", "0.00 N (SW)",  "0.00 E"))
        $null = $cRows.Add(@("PT-02", ("{0:N2} N (NW)" -f $dP), "0.00 E"))
        $null = $cRows.Add(@("PT-03", ("{0:N2} N (NE)" -f $dP), ("{0:N2} E" -f $wP)))
        $null = $cRows.Add(@("PT-04", "0.00 N (SE)",  ("{0:N2} E" -f $wP)))
    }
    $sRowH = [Math]::Max(0.68, [Math]::Min(0.90, 4.2 / [Math]::Max(1, $cRows.Count)))
    $tSurv = Add-RuledScheduleTable $MS ($x1 + 0.4) $survTop ($Width - 0.8) $survNo @("PT ID","NORTHING","EASTING") @(2.2, 3.9, 3.9) ($cRows.ToArray()) $sRowH 0.85 1.05 0.19

    # 3. Typology-Aware Architectural Design Notes Box + Consultancy Title Block
    $boxTop = $tSurv.y1 - 1.1
    $boxBot = $y1 + 0.9
    Add-Rect      $MS ($x1 + 0.4) $boxBot ($x2 - 0.4) $boxTop "A-TITLE" 0.05 | Out-Null
    Add-HatchRect $MS ($x1 + 0.4) ($boxTop - 1.35) ($x2 - 0.4) $boxTop "SOLID" 1.0 0.0 "A-WALL-PATT" | Out-Null
    Add-Line      $MS ($x1 + 0.4) ($boxTop - 1.35) ($x2 - 0.4) ($boxTop - 1.35) "A-TITLE" | Out-Null
    Add-Label     $MS $xm ($boxTop - 0.68) "ARCHITECTURAL DESIGN & CODE NOTES" 0.23 ($Width - 1.4) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    $nPk = if ($null -ne $SiteObj -and $null -ne $SiteObj.PSObject.Properties['parking']) { @($SiteObj.parking).Count } else { 0 }
    $fp = $prof.FacadePalette
    $sb = $prof.Setbacks
    $gfCovTag = if ($Metrics.GfCoveragePct -le $prof.MaxGfCoveragePct) { ("<= {0:N0}% PASS" -f $prof.MaxGfCoveragePct) } else { ("MAX {0:N0}% CHECK" -f $prof.MaxGfCoveragePct) }
    $flHParts = @($Spec.floors | Sort-Object { if ($null -ne $_.ffl_m) { [double]$_.ffl_m } else { 0.0 } } | ForEach-Object {
        $fhv = if ($null -ne $_.PSObject.Properties['floor_to_floor_h_m']) { [double]$_.floor_to_floor_h_m } else { 3.80 }
        ("{0}:{1:N1}m" -f $_.id, $fhv)
    }) -join " | "

    $noteList = New-Object System.Collections.ArrayList
    if ($fp.Notes.Count -gt 0) {
        foreach ($nt in $fp.Notes) { $null = $noteList.Add([string]$nt) }
    } else {
        $null = $noteList.Add(("FACADE BODY ({0:N0}%): $($fp.PrimaryLbl)" -f $fp.PrimaryPct))
        $null = $noteList.Add(("FACADE ACCENT ({0:N0}%): $($fp.Accent1Lbl) + $($fp.Accent2Lbl)" -f ($fp.Accent1Pct + $fp.Accent2Pct)))
        $null = $noteList.Add(("CODE PROFILE: " + $prof.CodeName))
        if ($prof.HasRoshans) { $null = $noteList.Add("ROSHAN BAYS: Laser-Cut Mashrabiya (Proj <= 1.25m)") }
    }
    $null = $noteList.Add(("SETBACKS: S={0:N1}m | N={1:N1}m | W={2:N1}m | E={3:N1}m" -f $sb.S, $sb.N, $sb.W, $sb.E))
    $null = $noteList.Add(("FLOOR HEIGHTS: " + $flHParts))
    $null = $noteList.Add(("BUILT-UP AREA: {0:N1} m2 (FAR {1:N2}) | GF {2:N1}% ($gfCovTag)" -f $Metrics.TotalBua, $Metrics.Far, $Metrics.GfCoveragePct))
    $null = $noteList.Add(("OPEN SITE: {0:N1} m2 ({1:N1}%) | ON-SITE PARKING: $nPk Stalls" -f $Metrics.OpenSiteArea, $Metrics.OpenSitePct))
    $null = $noteList.Add(("LIFE SAFETY: Verified Single-Source Egress <= {0:N0}m" -f $prof.MaxEgressM))
    $null = $noteList.Add("THERMAL ENVELOPE: Insulated Masonry + Low-E DGU (SBC 601)")
    if ($prof.HasElevator) { $null = $noteList.Add("VERTICAL CORE: Stacked Staircase + Passenger Lift") }

    $tbLineY = $boxBot + 6.4
    Add-WrappedNotesColumn $MS ($x1 + 0.85) ($boxTop - 1.75) ($tbLineY + 0.4) ($Width - 1.7) "" ($noteList.ToArray()) 0.19 "A-ANNO-TEXT" | Out-Null

    Add-Line $MS ($x1 + 0.4) $tbLineY ($x2 - 0.4) $tbLineY "A-TITLE" | Out-Null
    $pH = [Math]::Max(0.18, [Math]::Min(0.28, ($Width - 1.6) / ([Math]::Max(12, $ProjName.Length) * 0.78)))
    Add-Label $MS $xm ($tbLineY - 1.45) $ProjName.ToUpper() $pH ($Width - 1.4) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS $xm ($tbLineY - 2.90) ("$SheetSub (PROPOSAL $OptCode)") 0.22 ($Width - 1.4) "A-AREA-IDEN" "ARCH_BOLD" 5 | Out-Null
    Add-Line  $MS ($x1 + 0.4) ($boxBot + 2.35) ($x2 - 0.4) ($boxBot + 2.35) "A-TITLE" | Out-Null
    $dtStr = (Get-Date).ToString("MMM yyyy").ToUpper()
    Add-Label $MS $xm ($boxBot + 1.15) "SHEET $SheetNo ($OptCode)  |  SCALE 1:100  |  $dtStr" 0.23 ($Width - 1.4) "A-TAG" "ARCH_BOLD" 5 | Out-Null

    return [PSCustomObject]@{ x1 = $x1; y1 = $y1; x2 = $x2; y2 = $y2 }
}

