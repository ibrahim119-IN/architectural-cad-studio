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
        [double]$WarehouseClearH = 6.00
    )
    $pb = $Spec.project.plot_bounds
    $plotX1 = if ($null -ne $pb) { [double]$pb.x1 } else { 0.0 }
    $plotX2 = if ($null -ne $pb) { [double]$pb.x2 } else { 24.0 }
    $plotW  = $plotX2 - $plotX1

    $floors = @($Spec.floors | Sort-Object { if ($null -ne $_.ffl_m) { [double]$_.ffl_m } else { 0.0 } })
    $gf = $floors[0]
    $ff = if ($floors.Count -gt 1) { $floors[1] } else { $null }
    $gfFfl = if ($null -ne $gf.PSObject.Properties['ffl_m']) { [double]$gf.ffl_m } else { 0.30 }
    $gfH   = if ($null -ne $gf.PSObject.Properties['floor_to_floor_h_m']) { [double]$gf.floor_to_floor_h_m } else { 4.20 }
    $ffFfl = if ($null -ne $ff -and $null -ne $ff.PSObject.Properties['ffl_m']) { [double]$ff.ffl_m } else { $gfFfl + $gfH }
    $ffH   = if ($null -ne $ff -and $null -ne $ff.PSObject.Properties['floor_to_floor_h_m']) { [double]$ff.floor_to_floor_h_m } else { 4.00 }
    $roofZ = $ffFfl + $ffH
    $paraZ = $roofZ + $ParapetH

    function EX([double]$x) { return $OriginX + ($x - $plotX1) }
    function EY([double]$z) { return $OriginY + $z }

    # Ground line & solid earth poché band
    Add-Line      $MS (EX ($plotX1 - 2.0)) (EY 0.0) (EX ($plotX2 + 2.0)) (EY 0.0) "A-SECT-CUT" | Out-Null
    Add-HatchRect $MS (EX ($plotX1 - 2.0)) (EY -0.24) (EX ($plotX2 + 2.0)) (EY 0.0) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null

    # Determine front building span (min..max X of front-block GF walls excluding perimeter fence/driveway)
    $setbackY = if ($null -ne $Spec.project.PSObject.Properties['front_setback_y']) { [double]$Spec.project.front_setback_y } else { 6.0 }
    $frontWalls = @($gf.walls | Where-Object { [double]$_.y1 -le ($setbackY + 4.0) -and [double]$_.y2 -ge ($setbackY - 0.5) })
    $bX1 = $plotX1; $bX2 = $plotX2
    if ($frontWalls.Count -gt 0) {
        $bX1 = ($frontWalls | Measure-Object -Property x1 -Minimum).Minimum
        $bX2 = ($frontWalls | Measure-Object -Property x2 -Maximum).Maximum
    }
    # Check if driveway sits on right or left side
    $drv = @($gf.driveways)[0]
    if ($null -ne $drv) {
        if ([double]$drv.x1 -gt (($plotX1 + $plotX2) * 0.5)) { $bX2 = [Math]::Min($bX2, [double]$drv.x1) }
        elseif ([double]$drv.x2 -lt (($plotX1 + $plotX2) * 0.5)) { $bX1 = [Math]::Max($bX1, [double]$drv.x2) }
    }

    # 1. Plinth & Base (Dark Basalt Cladding <= 20% of facade with stone coursing joints)
    Add-Rect $MS (EX $bX1) (EY 0.0) (EX $bX2) (EY $gfFfl) "A-ELEV-BASE" 0.04 | Out-Null
    Add-Rect $MS (EX $bX1) (EY $gfFfl) (EX $bX2) (EY $ffFfl) "A-ELEV-BASE" 0.05 | Out-Null

    # Draw vertical basalt piers at GF front columns with horizontal stone coursing
    $frontCols = @($gf.columns | Where-Object { [double]$_.cy -le ($setbackY + 2.5) -and [double]$_.cx -ge ($bX1 - 0.5) -and [double]$_.cx -le ($bX2 + 0.5) } | Sort-Object cx)
    foreach ($fc in $frontCols) {
        $pw = [Math]::Max(0.40, [double]$fc.w)
        $px1 = [Math]::Max($bX1, [double]$fc.cx - $pw * 0.5)
        $px2 = [Math]::Min($bX2, [double]$fc.cx + $pw * 0.5)
        Add-Rect $MS (EX $px1) (EY $gfFfl) (EX $px2) (EY $ffFfl) "A-ELEV-BASE" 0.04 | Out-Null
        for ($jy = $gfFfl + 0.50; $jy -lt ($ffFfl - 0.15); $jy += 0.50) {
            Add-Line $MS (EX $px1) (EY $jy) (EX $px2) (EY $jy) "A-FURN" | Out-Null
        }
    }

    # Unified recessed signage fascia band at top of GF
    $signBot = $ffFfl - 0.95; $signTop = $ffFfl - 0.15
    Add-Line $MS (EX $bX1) (EY $signBot) (EX $bX2) (EY $signBot) "A-ELEV-BASE" | Out-Null
    Add-Line $MS (EX $bX1) (EY $signTop) (EX $bX2) (EY $signTop) "A-SECT-CUT" | Out-Null

    # Draw GF front windows/storefronts & front doors
    foreach ($w in @($gf.windows)) {
        if ([string]$w.orientation -ne "H" -or [double]$w.y1 -gt ($setbackY + 3.0)) { continue }
        $sill = if ($null -ne $w.PSObject.Properties['sill_m']) { [double]$w.sill_m } else { 0.10 }
        $wh   = if ($null -ne $w.PSObject.Properties['height_m']) { [double]$w.height_m } else { [Math]::Min(3.10, $signBot - $gfFfl - $sill) }
        $wx1 = [double]$w.x1; $wx2 = [double]$w.x2; $wMid = ($wx1 + $wx2) * 0.5
        Add-Rect $MS (EX $wx1) (EY ($gfFfl + $sill)) (EX $wx2) (EY ($gfFfl + $sill + $wh)) "A-GLAZ" 0.02 | Out-Null
        Add-Line $MS (EX $wx1) (EY ($gfFfl + $sill + $wh * 0.76)) (EX $wx2) (EY ($gfFfl + $sill + $wh * 0.76)) "A-GLAZ" | Out-Null
        Add-Line $MS (EX $wMid) (EY ($gfFfl + $sill)) (EX $wMid) (EY ($gfFfl + $sill + $wh)) "A-GLAZ" | Out-Null
    }
    foreach ($d in @($gf.doors)) {
        if ([string]$d.orientation -ne "H" -or [double]$d.y1 -gt ($setbackY + 3.5)) { continue }
        if ([string]$d.host_type -eq "gate") { continue }
        $dh = if ($null -ne $d.PSObject.Properties['height_m']) { [double]$d.height_m } else { 2.40 }
        $dx1 = [double]$d.x1; $dx2 = [double]$d.x2; $dm = ($dx1 + $dx2) * 0.5
        Add-Rect $MS (EX $dx1) (EY $gfFfl) (EX $dx2) (EY ($gfFfl + $dh)) "A-DOOR" 0.03 | Out-Null
        if ([string]$d.type -eq "double" -or ($dx2 - $dx1) -ge 1.50) {
            Add-Line $MS (EX $dm) (EY $gfFfl) (EX $dm) (EY ($gfFfl + $dh)) "A-DOOR" | Out-Null
        }
        # Transom glass above entry door up to signage band
        if (($gfFfl + $dh) -lt ($signBot - 0.15)) {
            Add-Rect $MS (EX $dx1) (EY ($gfFfl + $dh)) (EX $dx2) (EY $signBot) "A-GLAZ" | Out-Null
        }
    }

    # Sliding gate & background warehouse silhouette over driveway bay (if present)
    if ($null -ne $drv) {
        $gx1 = [double]$drv.x1; $gx2 = [double]$drv.x2; $gMid = ($gx1 + $gx2) * 0.5
        $gateH = 3.00
        # Background warehouse silhouette behind open-to-sky driveway (hairline width=0!)
        $whEaveZ = $gfFfl + $WarehouseClearH
        Add-Rect $MS (EX $gx1) (EY $gateH) (EX $gx2) (EY ($whEaveZ + 0.85)) "A-SECT-BEYD" 0 0.6 | Out-Null
        Add-Line $MS (EX $gx1) (EY $whEaveZ) (EX $gx2) (EY $whEaveZ) "A-SECT-BEYD" 0.6 | Out-Null
        Add-Label $MS (EX $gMid) (EY ($whEaveZ - 0.6)) "WAREHOUSE BEYOND" 0.17 ([Math]::Max(2.0, $gx2 - $gx1 - 0.4)) "A-SECT-BEYD" "ARCH_EN" 5 | Out-Null
        # Sliding gate slats (vertical bars, open to sky, zero top beam!)
        Add-Rect $MS (EX ($gx1 + 0.05)) (EY 0.0) (EX ($gx2 - 0.05)) (EY $gateH) "A-DOOR" 0.03 | Out-Null
        for ($bar = $gx1 + 0.35; $bar -lt ($gx2 - 0.25); $bar += 0.30) {
            Add-Line $MS (EX $bar) (EY 0.12) (EX $bar) (EY ($gateH - 0.12)) "A-FURN" | Out-Null
        }
        Add-Label $MS (EX $gMid) (EY ($gateH + 0.32)) ("SLIDING GATE (H={0:N2}m)" -f $gateH) 0.17 ([Math]::Max(2.2, $gx2 - $gx1)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    }

    # 2. Upper Floor Body (Warm Ivory Stucco >= 80%) + Parapet Crown + Detailed Mashrabiya Roshans
    if ($null -ne $ff) {
        $ffBnd = Get-SpecFloorBounds -Floor $ff
        $fx1 = $ffBnd.x1; $fx2 = $ffBnd.x2
        Add-Rect $MS (EX $fx1) (EY $ffFfl) (EX $fx2) (EY $paraZ) "A-ELEV-BODY" 0.05 | Out-Null
        # Roof cornice coping & parapet horizontal band
        Add-Rect $MS (EX ($fx1 - 0.15)) (EY $paraZ) (EX ($fx2 + 0.15)) (EY ($paraZ + 0.22)) "A-ELEV-BODY" 0.04 | Out-Null
        Add-Line $MS (EX $fx1) (EY $roofZ) (EX $fx2) (EY $roofZ) "A-TITLE-SUB" | Out-Null
        Add-Line $MS (EX $fx1) (EY ($paraZ - 0.35)) (EX $fx2) (EY ($paraZ - 0.35)) "A-ELEV-ROSH" | Out-Null

        # Render EVERY front-facing FF window/Roshan using detailed Add-RoshanBay!
        $ffFrontY = $ffBnd.y1
        foreach ($fw in @($ff.windows)) {
            if ([string]$fw.orientation -ne "H") { continue }
            if ([double]$fw.y1 -gt ($ffFrontY + 3.0)) { continue }
            $rw = [double]$fw.x2 - [double]$fw.x1
            $rh = if ($null -ne $fw.PSObject.Properties['height_m']) { [double]$fw.height_m } else { 2.35 }
            $rsill = if ($null -ne $fw.PSObject.Properties['sill_m']) { [double]$fw.sill_m } else { 0.95 }
            $rdep = if ($null -ne $fw.PSObject.Properties['roshan_depth_m']) { [double]$fw.roshan_depth_m } else { 0.0 }
            if ($rdep -gt 0.05 -or [string]$fw.tag -match "^R") {
                Add-RoshanBay $MS (EX ([double]$fw.x1)) (EY ($ffFfl + $rsill)) $rw $rh
            } else {
                Add-Rect $MS (EX ([double]$fw.x1)) (EY ($ffFfl + $rsill)) (EX ([double]$fw.x2)) (EY ($ffFfl + $rsill + $rh)) "A-GLAZ" 0.03 | Out-Null
                Add-Line $MS (EX (([double]$fw.x1 + [double]$fw.x2) * 0.5)) (EY ($ffFfl + $rsill)) (EX (([double]$fw.x1 + [double]$fw.x2) * 0.5)) (EY ($ffFfl + $rsill + $rh)) "A-GLAZ" | Out-Null
            }
        }
    }

    # Non-overlapping datum level stack on right side!
    $lvlList = @(
        [PSCustomObject]@{ Z = 0.0;    Note = "STREET" },
        [PSCustomObject]@{ Z = $gfFfl; Note = "GF FFL" },
        [PSCustomObject]@{ Z = $ffFfl; Note = "FF FFL" },
        [PSCustomObject]@{ Z = $roofZ; Note = "ROOF" },
        [PSCustomObject]@{ Z = $paraZ; Note = "PARAPET" }
    )
    Add-LevelTagStack $MS (EX ($plotX2 + 0.8)) $OriginY $lvlList $true 0.68

    # Material callouts on left side (well clear of building)
    Add-Label $MS (EX ($plotX1 - 3.6)) (EY (($gfFfl + $ffFfl) * 0.5)) "BASALT STONE BASE\P(<= 20% FACADE)" 0.20 3.8 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS (EX ($plotX1 - 3.6)) (EY (($ffFfl + $roofZ) * 0.5)) "WARM IVORY STUCCO\P(>= 80% BODY)" 0.20 3.8 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS (EX (($plotX1 + $plotX2) * 0.5)) (EY ($paraZ + 1.35)) $Title 0.44 ($plotW + 4.0) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    return [PSCustomObject]@{
        x1 = $OriginX - 5.8; y1 = $OriginY - 1.2
        x2 = $OriginX + $plotW + 5.8; y2 = $OriginY + $paraZ + 2.2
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
        [double]$WarehouseClearH = 6.00
    )
    $pb = $Spec.project.plot_bounds
    $plotY1 = if ($null -ne $pb) { [double]$pb.y1 } else { 0.0 }
    $plotY2 = if ($null -ne $pb) { [double]$pb.y2 } else { 36.0 }
    $plotD  = $plotY2 - $plotY1

    $floors = @($Spec.floors | Sort-Object { if ($null -ne $_.ffl_m) { [double]$_.ffl_m } else { 0.0 } })
    $gf = $floors[0]
    $ff = if ($floors.Count -gt 1) { $floors[1] } else { $null }
    $gfFfl = if ($null -ne $gf.PSObject.Properties['ffl_m']) { [double]$gf.ffl_m } else { 0.30 }
    $gfH   = if ($null -ne $gf.PSObject.Properties['floor_to_floor_h_m']) { [double]$gf.floor_to_floor_h_m } else { 4.20 }
    $ffFfl = if ($null -ne $ff -and $null -ne $ff.PSObject.Properties['ffl_m']) { [double]$ff.ffl_m } else { $gfFfl + $gfH }
    $ffH   = if ($null -ne $ff -and $null -ne $ff.PSObject.Properties['floor_to_floor_h_m']) { [double]$ff.floor_to_floor_h_m } else { 4.00 }
    $roofZ = $ffFfl + $ffH
    $paraZ = $roofZ + $ParapetH

    # Default section cut X: through staircase/core if present, else plot midpoint
    if ($SectionX -lt -9000.0) {
        if ($null -ne $gf.stairs -and @($gf.stairs).Count -gt 0) {
            $ec = $gf.stairs[0].enclosure_clear
            $SectionX = ([double]$ec.x1 + [double]$ec.x2) * 0.5
        } elseif ($null -ne $pb) {
            $SectionX = ([double]$pb.x1 + [double]$pb.x2) * 0.5
        } else { $SectionX = 10.0 }
    }

    function SX([double]$y) { return $OriginX + ($y - $plotY1) }
    function SY([double]$z) { return $OriginY + $z }

    # 1. Ground grade line & earth hatching below grade
    Add-Line      $MS (SX ($plotY1 - 1.5)) (SY 0.0) (SX ($plotY2 + 1.5)) (SY 0.0) "A-SECT-CUT" | Out-Null
    Add-HatchRect $MS (SX ($plotY1 - 1.5)) (SY -0.45) (SX ($plotY2 + 1.5)) (SY 0.0) "ANSI31" 0.06 0.0 "A-FURN" | Out-Null

    # 2. Cut structural slabs & walls along SectionX on every floor!
    $slabT = 0.30
    foreach ($fl in $floors) {
        $zBot = if ($null -ne $fl.PSObject.Properties['ffl_m']) { [double]$fl.ffl_m } else { $gfFfl }
        $fH   = if ($null -ne $fl.PSObject.Properties['floor_to_floor_h_m']) { [double]$fl.floor_to_floor_h_m } else { $gfH }
        $zTop = $zBot + $fH

        # Identify cut walls where SectionX passes through wall [x1..x2]
        $cutWalls = @($fl.walls | Where-Object { [double]$_.x1 -le ($SectionX + 0.02) -and [double]$_.x2 -ge ($SectionX - 0.02) })
        foreach ($cw in $cutWalls) {
            $wy1 = [double]$cw.y1; $wy2 = [double]$cw.y2
            $hUse = $fH
            if ([string]$fl.id -eq [string]$gf.id) {
                # Check if inside warehouse envelope (taller clear height!)
                $whEnv = @($fl.allowed_envelope_rects | Where-Object { [string]$_.id -match "WAREHOUSE|WH" })
                foreach ($we in $whEnv) {
                    if ($wy1 -ge ([double]$we.y1 - 0.3) -and $wy2 -le ([double]$we.y2 + 0.3)) { $hUse = $WarehouseClearH + 0.45 }
                }
            }
            Add-HatchRect $MS (SX $wy1) (SY $zBot) (SX $wy2) (SY ($zBot + $hUse)) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
            Add-Rect      $MS (SX $wy1) (SY $zBot) (SX $wy2) (SY ($zBot + $hUse)) "A-SECT-CUT" 0.04 | Out-Null
            # Add spread footing under GF cut walls
            if ([string]$fl.id -eq [string]$gf.id) {
                $fMid = ($wy1 + $wy2) * 0.5
                Add-HatchRect $MS (SX ($fMid - 0.65)) (SY -1.35) (SX ($fMid + 0.65)) (SY -0.85) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                Add-Rect      $MS (SX ($fMid - 0.65)) (SY -1.35) (SX ($fMid + 0.65)) (SY -0.85) "A-SECT-CUT" 0.03 | Out-Null
                Add-Rect      $MS (SX ($fMid - 0.15)) (SY -0.85) (SX ($fMid + 0.15)) (SY $zBot) "A-SECT-CUT" 0.03 | Out-Null
            }
        }

        # Draw cut floor/roof slab across each envelope rect intersected by SectionX
        foreach ($env in @($fl.allowed_envelope_rects)) {
            if ([double]$env.x1 -gt $SectionX -or [double]$env.x2 -lt $SectionX) { continue }
            $ey1 = [double]$env.y1; $ey2 = [double]$env.y2
            if ([string]$env.id -match "WAREHOUSE|WH") {
                # Grade slab + pitched insulated steel warehouse roof with clear height!
                Add-HatchRect $MS (SX $ey1) (SY 0.0) (SX $ey2) (SY $gfFfl) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                Add-Rect      $MS (SX $ey1) (SY 0.0) (SX $ey2) (SY $gfFfl) "A-SECT-CUT" 0.04 | Out-Null
                $eaveZ = $gfFfl + $WarehouseClearH
                $ridgeZ = $eaveZ + 0.85
                $eMid = ($ey1 + $ey2) * 0.5
                Add-Poly $MS @((SX $ey1),(SY $eaveZ), (SX $eMid),(SY $ridgeZ), (SX $ey2),(SY $eaveZ)) "A-SECT-CUT" $false 0.06 | Out-Null
                Add-Poly $MS @((SX $ey1),(SY ($eaveZ + 0.18)), (SX $eMid),(SY ($ridgeZ + 0.18)), (SX $ey2),(SY ($eaveZ + 0.18))) "A-SECT-CUT" $false 0.03 | Out-Null
                Add-Line $MS (SX $ey1) (SY $eaveZ) (SX $ey2) (SY $eaveZ) "A-STAIR" | Out-Null
                Add-Label $MS (SX $eMid) (SY ($gfFfl + $WarehouseClearH * 0.52)) ("WAREHOUSE HALL\PCLEAR H = {0:N2}m" -f $WarehouseClearH) 0.28 ([Math]::Max(3.0, ($ey2 - $ey1) - 1.0)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
            } else {
                # RC floor slab + roof slab + parapet on top floor
                Add-HatchRect $MS (SX $ey1) (SY ($zBot - $slabT)) (SX $ey2) (SY $zBot) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                Add-Rect      $MS (SX $ey1) (SY ($zBot - $slabT)) (SX $ey2) (SY $zBot) "A-SECT-CUT" 0.04 | Out-Null
                if ([string]$fl.id -eq [string]$floors[$floors.Count - 1].id) {
                    Add-HatchRect $MS (SX $ey1) (SY $zTop) (SX $ey2) (SY ($zTop + $slabT)) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                    Add-Rect      $MS (SX $ey1) (SY $zTop) (SX $ey2) (SY ($zTop + $slabT)) "A-SECT-CUT" 0.04 | Out-Null
                    # Roof parapet walls (left & right ends)
                    Add-HatchRect $MS (SX $ey1) (SY ($zTop + $slabT)) (SX ($ey1 + 0.25)) (SY ($zTop + $ParapetH)) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                    Add-Rect      $MS (SX $ey1) (SY ($zTop + $slabT)) (SX ($ey1 + 0.25)) (SY ($zTop + $ParapetH)) "A-SECT-CUT" 0.04 | Out-Null
                    Add-HatchRect $MS (SX ($ey2 - 0.25)) (SY ($zTop + $slabT)) (SX $ey2) (SY ($zTop + $ParapetH)) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                    Add-Rect      $MS (SX ($ey2 - 0.25)) (SY ($zTop + $slabT)) (SX $ey2) (SY ($zTop + $ParapetH)) "A-SECT-CUT" 0.04 | Out-Null
                }
            }
        }

        # 3. TRUE STEPPED STAIRCASE IN SECTION (NEVER an empty white box!)
        foreach ($st in @($fl.stairs)) {
            $ec = $st.enclosure_clear
            if ($null -eq $ec) { continue }
            # Draw stairs in section if cut passes through or near stair enclosure (within 3.5m in view direction)
            if ([Math]::Abs($SectionX - (([double]$ec.x1 + [double]$ec.x2) * 0.5)) -le 4.5) {
                $nRisers = if ($null -ne $st.total_risers) { [int]$st.total_risers } else { 24 }
                $halfR = [int][Math]::Floor($nRisers / 2)
                $rH = $fH / [double]$nRisers
                $flt = @($st.flights)[0]
                $sy1 = if ($null -ne $flt) { [double]$flt.y1 } else { [double]$ec.y1 + 1.2 }
                $sy2 = if ($null -ne $flt) { [double]$flt.y2 } else { [double]$ec.y2 - 1.2 }
                $treadRun = ($sy2 - $sy1) / [Math]::Max(1, $halfR)
                $midZ = $zBot + $halfR * $rH

                # Lower flight steps going UP from (sy1, zBot) to (sy2, midZ)
                $ptsUp = New-Object System.Collections.Generic.List[double]
                for ($r = 0; $r -lt $halfR; $r++) {
                    $ry = $sy1 + $r * $treadRun
                    $rz = $zBot + $r * $rH
                    $ptsUp.Add((SX $ry)); $ptsUp.Add((SY $rz))
                    $ptsUp.Add((SX $ry)); $ptsUp.Add((SY ($rz + $rH)))
                    $ptsUp.Add((SX ($ry + $treadRun))); $ptsUp.Add((SY ($rz + $rH)))
                }
                Add-Poly $MS ($ptsUp.ToArray()) "A-STAIR" $false 0.03 | Out-Null
                # Waist slab soffit (18cm)
                Add-Line $MS (SX $sy1) (SY ($zBot - 0.18)) (SX $sy2) (SY ($midZ - 0.18)) "A-STAIR" | Out-Null
                # Mid-landing slab
                Add-Rect $MS (SX $sy2) (SY ($midZ - 0.18)) (SX ([double]$ec.y2)) (SY $midZ) "A-SECT-CUT" 0.03 | Out-Null
                # Upper return flight (in background elevation beyond spine) from (sy2, midZ) back to (sy1, zTop)
                $ptsDn = New-Object System.Collections.Generic.List[double]
                for ($r = 0; $r -lt ($nRisers - $halfR); $r++) {
                    $ry = $sy2 - $r * $treadRun
                    $rz = $midZ + $r * $rH
                    $ptsDn.Add((SX $ry)); $ptsDn.Add((SY $rz))
                    $ptsDn.Add((SX $ry)); $ptsDn.Add((SY ($rz + $rH)))
                    $ptsDn.Add((SX ($ry - $treadRun))); $ptsDn.Add((SY ($rz + $rH)))
                }
                Add-Poly $MS ($ptsDn.ToArray()) "A-SECT-BEYD" $false 0 0.6 | Out-Null
            }
        }

        # Room labels cleanly centered in clear vertical bay!
        foreach ($rm in @($fl.rooms)) {
            foreach ($rr in @($rm.rects)) {
                if ([double]$rr.x1 -le $SectionX -and [double]$rr.x2 -ge $SectionX) {
                    $spanY = [double]$rr.y2 - [double]$rr.y1
                    if ($spanY -ge 2.0 -and [string]$rm.name -notmatch "WAREHOUSE") {
                        $rmMidY = ([double]$rr.y1 + [double]$rr.y2) * 0.5
                        $txtW = [Math]::Max(1.6, $spanY - 0.6)
                        Add-Label $MS (SX $rmMidY) (SY ($zBot + $fH * 0.50)) ([string]$rm.name).ToUpper() 0.22 $txtW "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
                    }
                    break
                }
            }
        }
    }

    # Underground tanks shown dashed below grade if present in site/utilities
    $siteObj = if ($null -ne $Spec.PSObject.Properties['site']) { $Spec.site } elseif ($null -ne $Spec.PSObject.Properties['_site']) { $Spec._site } else { $null }
    if ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['tanks']) {
        foreach ($tk in @($siteObj.tanks)) {
            if ($null -eq $tk.y1 -or $null -eq $tk.y2) { continue }
            $td = if ($null -ne $tk.PSObject.Properties['depth_m']) { [double]$tk.depth_m } else { 1.80 }
            Add-Rect $MS (SX ([double]$tk.y1)) (SY (-0.30 - $td)) (SX ([double]$tk.y2)) (SY -0.30) "A-ADA" 0 0.6 | Out-Null
            Add-Label $MS (SX (([double]$tk.y1 + [double]$tk.y2) * 0.5)) (SY (-0.30 - $td * 0.5)) ([string]$tk.id) 0.18 ([Math]::Max(1.8, [double]$tk.y2 - [double]$tk.y1)) "A-AREA-IDEN" "ARCH_EN" 5 | Out-Null
        }
    }

    # Non-overlapping datum level stack on right side!
    $whEave = $gfFfl + $WarehouseClearH
    $lvlList = @(
        [PSCustomObject]@{ Z = 0.0;    Note = "STREET" },
        [PSCustomObject]@{ Z = $gfFfl; Note = "GF/WH FFL" },
        [PSCustomObject]@{ Z = $ffFfl; Note = "FF FFL" },
        [PSCustomObject]@{ Z = $whEave; Note = "WH EAVE" },
        [PSCustomObject]@{ Z = $roofZ; Note = "ROOF" },
        [PSCustomObject]@{ Z = $paraZ; Note = "PARAPET" }
    )
    Add-LevelTagStack $MS (SX ($plotY2 + 0.8)) $OriginY $lvlList $true 0.68

    # Overall plot depth dimension below grade
    Add-DimAligned $MS (SX $plotY1) (SY 0.0) (SX $plotY2) (SY 0.0) (SX (($plotY1 + $plotY2) * 0.5)) (SY -2.60) | Out-Null
    Add-Label $MS (SX (($plotY1 + $plotY2) * 0.5)) (SY ($paraZ + 1.35)) $Title 0.44 ($plotD + 4.0) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    return [PSCustomObject]@{
        x1 = $OriginX - 2.2; y1 = $OriginY - 3.4
        x2 = $OriginX + $plotD + 5.8; y2 = $OriginY + $paraZ + 2.2
    }
}

