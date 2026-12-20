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

# ==============================================================================
# V2.0 ARCHITECTURAL ELEVATION & SECTION PRIMITIVES (Multi-Plane Facade & True-Cut)
# ==============================================================================
function Draw-ElevWindow {
    param(
        $MS, [double]$x1, [double]$y1, [double]$x2, [double]$y2,
        [bool]$IsBackground = $false, [bool]$IsStorefront = $false, [bool]$WithFins = $false
    )
    $w = $x2 - $x1; $h = $y2 - $y1
    if ($w -lt 0.35 -or $h -lt 0.35) { return }
    $frmLay = if ($IsBackground) { "A-SECT-BEYD" } else { "A-ELEV-BASE" }
    $glzLay = if ($IsBackground) { "A-SECT-BEYD" } else { "A-GLAZ" }
    $lw = if ($IsBackground) { 0.015 } else { 0.03 }

    # Recessed architectural surround + lintel shadow + projecting stone sill
    if (-not $IsStorefront) {
        Add-Rect $MS ($x1 - 0.09) ($y1 - 0.08) ($x2 + 0.09) ($y2 + 0.10) $frmLay $lw | Out-Null
        # Projecting stone sill + drip shadow
        Add-Rect $MS ($x1 - 0.14) ($y1 - 0.13) ($x2 + 0.14) ($y1 - 0.03) $frmLay $lw | Out-Null
        # Deep reveal shadow strip at top lintel
        Add-HatchRect $MS $x1 ($y2 - 0.10) $x2 $y2 "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    }
    # Outer + inner thermally broken aluminum sash frame
    Add-Rect $MS $x1 $y1 $x2 $y2 $glzLay $lw | Out-Null
    $ins = [Math]::Min(0.07, $w * 0.06)
    Add-Rect $MS ($x1 + $ins) ($y1 + $ins) ($x2 - $ins) ($y2 - $ins) $glzLay | Out-Null

    # Multi-panel mullions (proportional to width) + transom bar
    $nPanels = if ($w -ge 3.1) { 4 } elseif ($w -ge 2.05) { 3 } elseif ($w -ge 1.15) { 2 } else { 1 }
    $pw = ($w - 2.0 * $ins) / [double]$nPanels
    $transY = if ($h -ge 1.55) { $y1 + $h * 0.74 } else { -9999.0 }
    if ($transY -gt $y1) { Add-Line $MS ($x1 + $ins) $transY ($x2 - $ins) $transY $glzLay | Out-Null }

    for ($p = 0; $p -lt $nPanels; $p++) {
        $px1 = $x1 + $ins + $p * $pw
        $px2 = $px1 + $pw
        if ($p -gt 0) {
            Add-Line $MS ($px1 - 0.025) ($y1 + $ins) ($px1 - 0.025) ($y2 - $ins) $glzLay | Out-Null
            Add-Line $MS ($px1 + 0.025) ($y1 + $ins) ($px1 + 0.025) ($y2 - $ins) $glzLay | Out-Null
        }
        # Crisp 45-degree architectural glazing reflection strokes
        $gTop = if ($transY -gt $y1) { $transY - 0.10 } else { $y2 - $ins - 0.10 }
        $gBot = $y1 + $ins + 0.14
        if (($gTop - $gBot) -gt 0.35 -and $pw -gt 0.35) {
            $rx1 = $px1 + $pw * 0.22; $rx2 = $px1 + $pw * 0.72
            $ry1 = $gBot + ($gTop - $gBot) * 0.18; $ry2 = $gBot + ($gTop - $gBot) * 0.68
            Add-Line $MS $rx1 $ry1 $rx2 $ry2 "A-FURN" | Out-Null
            Add-Line $MS ($rx1 + 0.10) ($ry1 - 0.06) ($rx2 + 0.04) ($ry2 - 0.14) "A-FURN" | Out-Null
        }
    }
    # Optional Salmani / Contemporary architectural vertical shade fins
    if ($WithFins -and -not $IsBackground -and $w -ge 1.40) {
        for ($fx = $x1 + 0.22; $fx -lt ($x2 - 0.12); $fx += 0.24) {
            Add-Line $MS $fx ($y2 - 0.06) $fx ($y2 - [Math]::Min(0.45, $h * 0.28)) "A-ELEV-ROSH" | Out-Null
        }
    }
}

function Draw-ElevDoor {
    param(
        $MS, [double]$x1, [double]$y1, [double]$x2, [double]$y2, [double]$GradeY,
        [bool]$IsDouble = $false, [bool]$IsSliding = $false, [bool]$IsMainEntry = $false, [bool]$IsBackground = $false
    )
    $w = $x2 - $x1; $h = $y2 - $y1; $xm = ($x1 + $x2) * 0.5
    $dLay = if ($IsBackground) { "A-SECT-BEYD" } elseif ($IsSliding) { "A-GLAZ" } else { "A-DOOR" }
    if ($IsSliding) {
        # Multi-track panoramic aluminum sliding terrace door
        Add-Rect $MS ($x1 - 0.06) $y1 ($x2 + 0.06) ($y2 + 0.08) "A-ELEV-BASE" 0.03 | Out-Null
        Add-Rect $MS $x1 $y1 $x2 $y2 $dLay 0.03 | Out-Null
        $mid = $xm
        Add-Rect $MS ($x1 + 0.06) ($y1 + 0.05) ($mid + 0.04) ($y2 - 0.06) $dLay | Out-Null
        Add-Rect $MS ($mid - 0.04) ($y1 + 0.05) ($x2 - 0.06) ($y2 - 0.06) $dLay | Out-Null
        Add-Line $MS ($x1 + 0.25) ($y1 + 0.45) ($mid - 0.20) ($y2 - 0.55) "A-FURN" | Out-Null
        Add-Line $MS ($mid + 0.25) ($y1 + 0.45) ($x2 - 0.20) ($y2 - 0.55) "A-FURN" | Out-Null
        return
    }
    if ($IsMainEntry -and -not $IsBackground) {
        # Contemporary stone/travertine entrance portal surround + cantilevered shade canopy!
        $px1 = $x1 - 0.48; $px2 = $x2 + 0.48; $pyTop = $y2 + 0.65
        Add-Rect $MS $px1 $y1 $px2 $pyTop "A-ELEV-BASE" 0.05 | Out-Null
        Add-Rect $MS ($px1 - 0.35) $pyTop ($px2 + 0.35) ($pyTop + 0.24) "A-ELEV-BODY" 0.05 | Out-Null
        Add-HatchRect $MS ($px1 - 0.35) ($pyTop - 0.08) ($px2 + 0.35) $pyTop "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
        # Transom fanlight glazing above main door
        Add-Rect $MS $x1 ($y2 + 0.04) $x2 ($pyTop - 0.08) "A-GLAZ" 0.02 | Out-Null
        # Exterior entry steps from street grade up to GF FFL
        $rise = $y1 - $GradeY
        if ($rise -gt 0.14) {
            $nSteps = [Math]::Max(2, [int][Math]::Round($rise / 0.15))
            $sr = $rise / [double]$nSteps
            for ($s = 0; $s -lt $nSteps; $s++) {
                $sy1 = $GradeY + $s * $sr; $sy2 = $sy1 + $sr
                $pad = ($nSteps - 1 - $s) * 0.20
                Add-Rect $MS ($px1 - $pad) $sy1 ($px2 + $pad) $sy2 "A-ELEV-BASE" 0.02 | Out-Null
            }
        }
    }
    # Architectural wood/steel door leaves with recessed paneling & vertical pull handles
    Add-Rect $MS $x1 $y1 $x2 $y2 $dLay 0.04 | Out-Null
    if ($IsDouble -or $w -ge 1.45) {
        Add-Line $MS $xm $y1 $xm $y2 $dLay | Out-Null
        $leaves = @(
            @(([double]($x1 + 0.10)), ([double]($xm - 0.08))),
            @(([double]($xm + 0.08)), ([double]($x2 - 0.10)))
        )
        foreach ($lf in $leaves) {
            Add-Rect $MS $lf[0] ($y1 + 0.16) $lf[1] ($y2 - 0.16) "A-ELEV-ROSH" | Out-Null
            Add-Line $MS $lf[0] ($y1 + $h * 0.42) $lf[1] ($y1 + $h * 0.42) "A-ELEV-ROSH" | Out-Null
        }
        # Tall modern stainless steel door pull bars
        Add-Line $MS ($xm - 0.12) ($y1 + 0.85) ($xm - 0.12) ($y1 + 1.55) "A-SECT-CUT" | Out-Null
        Add-Line $MS ($xm + 0.12) ($y1 + 0.85) ($xm + 0.12) ($y1 + 1.55) "A-SECT-CUT" | Out-Null
    } else {
        Add-Rect $MS ($x1 + 0.10) ($y1 + 0.16) ($x2 - 0.10) ($y2 - 0.16) "A-ELEV-ROSH" | Out-Null
        Add-Circle $MS ($x2 - 0.16) ($y1 + 1.02) 0.04 "A-SECT-CUT" | Out-Null
    }
}

function Draw-ElevGlassRailing {
    param($MS, [double]$x1, [double]$yBot, [double]$x2, [double]$RailH = 1.10)
    if (($x2 - $x1) -lt 0.60) { return }
    $yTop = $yBot + $RailH
    # Bottom anodized shoe track + top brushed stainless handrail
    Add-Rect $MS $x1 $yBot $x2 ($yBot + 0.08) "A-ELEV-BASE" 0.02 | Out-Null
    Add-Rect $MS $x1 ($yTop - 0.05) $x2 $yTop "A-ELEV-BASE" 0.03 | Out-Null
    $nPosts = [Math]::Max(2, [int][Math]::Ceiling(($x2 - $x1) / 1.35))
    $step = ($x2 - $x1) / [double]$nPosts
    for ($i = 0; $i -le $nPosts; $i++) {
        $px = $x1 + $i * $step
        Add-Line $MS $px ($yBot + 0.08) $px ($yTop - 0.05) "A-GLAZ" | Out-Null
        if ($i -lt $nPosts) {
            Add-Line $MS ($px + $step * 0.25) ($yBot + 0.28) ($px + $step * 0.65) ($yTop - 0.24) "A-FURN" | Out-Null
        }
    }
}

function Draw-ElevPergola {
    param($MS, [double]$x1, [double]$yBot, [double]$x2, [double]$H = 2.55)
    $w = $x2 - $x1
    if ($w -lt 2.2) { return }
    $yTop = $yBot + $H
    # Slender architectural aluminum/wood pergola posts + louvered shade beam
    Add-Rect $MS $x1 $yBot ($x1 + 0.14) $yTop "A-ELEV-ROSH" 0.03 | Out-Null
    Add-Rect $MS ($x2 - 0.14) $yBot $x2 $yTop "A-ELEV-ROSH" 0.03 | Out-Null
    Add-Rect $MS ($x1 - 0.20) ($yTop - 0.22) ($x2 + 0.20) $yTop "A-ELEV-ROSH" 0.04 | Out-Null
    for ($lx = $x1 + 0.35; $lx -lt ($x2 - 0.20); $lx += 0.42) {
        Add-Line $MS $lx ($yTop - 0.22) $lx $yTop "A-ELEV-ROSH" | Out-Null
    }
}

function Draw-ElevTreeVector {
    param($MS, [double]$cx, [double]$GradeY, [double]$Scale = 1.0)
    $tH = 2.0 * $Scale; $r = 1.35 * $Scale
    Add-Line $MS $cx $GradeY $cx ($GradeY + $tH + $r * 0.3) "A-ELEV-ROSH" | Out-Null
    Add-Line $MS $cx ($GradeY + $tH * 0.72) ($cx - 0.45 * $Scale) ($GradeY + $tH * 1.05) "A-ELEV-ROSH" | Out-Null
    Add-Line $MS $cx ($GradeY + $tH * 0.80) ($cx + 0.45 * $Scale) ($GradeY + $tH * 1.12) "A-ELEV-ROSH" | Out-Null
    Add-Circle $MS $cx ($GradeY + $tH + $r * 0.55) $r "A-STAIR" | Out-Null
    Add-Circle $MS ($cx - $r * 0.55) ($GradeY + $tH + $r * 0.18) ($r * 0.65) "A-STAIR" | Out-Null
    Add-Circle $MS ($cx + $r * 0.52) ($GradeY + $tH + $r * 0.22) ($r * 0.62) "A-STAIR" | Out-Null
}

function Get-FloorElevationPlanes {
    param($Floor, [bool]$UseYFront, [double]$DepthOrigin)
    # Extracts distinct horizontal building massing volumes [u1..u2] with their exact closest depth `d` from street!
    # Enables true Painter's-Algorithm back-to-front 3D massing, cantilevers, recesses & detached Guard Houses!
    $built = @(Get-SpecFloorBuiltRects -Floor $Floor)
    if ($built.Count -eq 0) { return @() }

    # 1. Cluster built rectangles along depth axis (any gap > 0.85m along depth separates foreground vs background volumes, e.g. Guard House vs Main Villa!)
    $items = New-Object System.Collections.ArrayList
    foreach ($r in $built) {
        $u1 = if ($UseYFront) { [double]$r.y1 } else { [double]$r.x1 }
        $u2 = if ($UseYFront) { [double]$r.y2 } else { [double]$r.x2 }
        $d1 = if ($UseYFront) { [double]$r.x1 } else { [double]$r.y1 }
        $d2 = if ($UseYFront) { [double]$r.x2 } else { [double]$r.y2 }
        if (($u2 - $u1) -lt 0.35) { continue }
        $null = $items.Add([PSCustomObject]@{ u1 = $u1; u2 = $u2; d1 = $d1; d2 = $d2; dist = ($d1 - $DepthOrigin) })
    }
    if ($items.Count -eq 0) { return @() }

    # Partition frontage U into elementary columns and record the frontmost mass depth in each column
    $rawU = New-Object System.Collections.Generic.List[double]
    foreach ($it in $items) { $rawU.Add($it.u1); $rawU.Add($it.u2) }
    $rawU.Sort()
    $us = New-Object System.Collections.Generic.List[double]
    foreach ($v in $rawU) { if ($us.Count -eq 0 -or ($v - $us[$us.Count - 1]) -gt 0.08) { $us.Add($v) } }

    # Collect Guard/Driver/Security room rectangles for accurate detached Guard House classification
    $guardRects = New-Object System.Collections.ArrayList
    foreach ($rm in @($Floor.rooms)) {
        if ($null -eq $rm -or $null -eq $rm.rects) { continue }
        $rNm = ("$($rm.id) $($rm.name)").ToUpper()
        if ($rNm -match "GUARD|DRIVER|SECURITY|GATEHOUSE") {
            foreach ($rr in @($rm.rects)) {
                $gu1 = if ($UseYFront) { [double]$rr.y1 } else { [double]$rr.x1 }
                $gu2 = if ($UseYFront) { [double]$rr.y2 } else { [double]$rr.x2 }
                $gd1 = if ($UseYFront) { [double]$rr.x1 } else { [double]$rr.y1 }
                $gd2 = if ($UseYFront) { [double]$rr.x2 } else { [double]$rr.y2 }
                $null = $guardRects.Add([PSCustomObject]@{ u1 = $gu1; u2 = $gu2; d1 = $gd1; d2 = $gd2 })
            }
        }
    }

    # Extract distinct depth slices per elementary frontage column (ignoring thin < 1.0m fence/carport walls!)
    $rawSlices = New-Object System.Collections.ArrayList
    for ($i = 0; $i -lt ($us.Count - 1); $i++) {
        $ua = $us[$i]; $ub = $us[$i + 1]; $um = ($ua + $ub) * 0.5
        if (($ub - $ua) -lt 0.15) { continue }
        $dInts = New-Object System.Collections.ArrayList
        foreach ($it in $items) {
            if ($um -ge ($it.u1 - 0.02) -and $um -le ($it.u2 + 0.02)) { $null = $dInts.Add([PSCustomObject]@{ a = $it.d1; b = $it.d2 }) }
        }
        if ($dInts.Count -eq 0) { continue }
        $dSorted = @($dInts | Sort-Object a)
        $mInts = New-Object System.Collections.ArrayList
        $ca = $dSorted[0].a; $cb = $dSorted[0].b
        for ($k = 1; $k -lt $dSorted.Count; $k++) {
            if ($dSorted[$k].a -le ($cb + 0.70)) { if ($dSorted[$k].b -gt $cb) { $cb = $dSorted[$k].b } }
            else { $null = $mInts.Add([PSCustomObject]@{ a = $ca; b = $cb }); $ca = $dSorted[$k].a; $cb = $dSorted[$k].b }
        }
        $null = $mInts.Add([PSCustomObject]@{ a = $ca; b = $cb })
        foreach ($mi in $mInts) {
            # Skip thin standalone wall strips (< 1.0m deep, e.g. carport side wall or garden parapet)
            if (($mi.b - $mi.a) -lt 1.00) { continue }
            $isGuard = $false
            foreach ($gr in $guardRects) {
                if ($um -ge ($gr.u1 - 0.35) -and $um -le ($gr.u2 + 0.35) -and $mi.a -le ($gr.d2 + 0.25) -and $mi.b -ge ($gr.d1 - 0.25) -and ($mi.b - $mi.a) -le 6.5) {
                    $isGuard = $true; break
                }
            }
            $null = $rawSlices.Add([PSCustomObject]@{ u1 = $ua; u2 = $ub; d1 = $mi.a; d2 = $mi.b; isDetached = $isGuard })
        }
    }
    if ($rawSlices.Count -eq 0) { return @() }

    # Merge adjacent U slices sharing coplanar depth within +/- 0.55m (eliminates 20cm window-gap wall seams!)
    $planes = New-Object System.Collections.ArrayList
    $used = New-Object bool[] $rawSlices.Count
    $ordered = @($rawSlices | Sort-Object -Property d1, u1)
    for ($a = 0; $a -lt $ordered.Count; $a++) {
        if ($used[$a]) { continue }
        $used[$a] = $true
        $seed = $ordered[$a]
        $grp = New-Object System.Collections.ArrayList
        $null = $grp.Add($seed)
        for ($b = $a + 1; $b -lt $ordered.Count; $b++) {
            if ($used[$b]) { continue }
            $cand = $ordered[$b]
            if ($cand.isDetached -eq $seed.isDetached -and [Math]::Abs($cand.d1 - $seed.d1) -le 0.55) {
                $used[$b] = $true
                $null = $grp.Add($cand)
            }
        }
        $sl = @($grp | Sort-Object u1)
        $cu1 = $sl[0].u1; $cu2 = $sl[0].u2; $cd1 = $sl[0].d1; $cd2 = $sl[0].d2; $cdet = $sl[0].isDetached
        for ($k = 1; $k -lt $sl.Count; $k++) {
            if ($sl[$k].u1 -le ($cu2 + 0.65)) {
                if ($sl[$k].u2 -gt $cu2) { $cu2 = $sl[$k].u2 }
                if ($sl[$k].d1 -lt $cd1) { $cd1 = $sl[$k].d1 }
                if ($sl[$k].d2 -gt $cd2) { $cd2 = $sl[$k].d2 }
            } else {
                if (($cu2 - $cu1) -ge 0.80) {
                    $null = $planes.Add([PSCustomObject]@{ u1 = $cu1; u2 = $cu2; d1 = $cd1; d2 = $cd2; isDetached = $cdet })
                }
                $cu1 = $sl[$k].u1; $cu2 = $sl[$k].u2; $cd1 = $sl[$k].d1; $cd2 = $sl[$k].d2; $cdet = $sl[$k].isDetached
            }
        }
        if (($cu2 - $cu1) -ge 0.80) {
            $null = $planes.Add([PSCustomObject]@{ u1 = $cu1; u2 = $cu2; d1 = $cd1; d2 = $cd2; isDetached = $cdet })
        }
    }
    return @($planes | Sort-Object -Property d1 -Descending)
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
    $depthMin = if ($useYFront) { if ($null -ne $pb) { [double]$pb.x1 } else { 0.0 } } else { if ($null -ne $pb) { [double]$pb.y1 } else { 0.0 } }
    $plotW    = $frontMax - $frontMin

    $rawFloors = @($Spec.floors | Sort-Object { if ($null -ne $_.ffl_m) { [double]$_.ffl_m } else { 0.0 } })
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
            $null = $elevStoreys.Add([PSCustomObject]@{ Floor = $fl; Ffl = [Math]::Round($curZ, 2); H = $fH; Label = $lbl; FlIdx = $i })
            $curZ += $fH
        }
    }
    $gf = $elevStoreys[0].Floor
    $topSt = $elevStoreys[$elevStoreys.Count - 1]
    $topFl = $topSt.Floor
    $gfFfl = [double]$elevStoreys[0].Ffl
    $gfH   = [double]$elevStoreys[0].H
    $gfTopZ = $gfFfl + $gfH
    $roofZ = [Math]::Round($topSt.Ffl + $topSt.H, 2)
    $paraZ = [Math]::Round($roofZ + $ParapetH, 2)

    if ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['levels'] -and $null -ne $siteObj.levels) {
        if ($null -ne $siteObj.levels.PSObject.Properties['wh_clear'] -and $null -ne $siteObj.levels.wh_clear) { $WarehouseClearH = [double]$siteObj.levels.wh_clear }
        if ($null -ne $siteObj.levels.PSObject.Properties['parapet'] -and $null -ne $siteObj.levels.parapet) { $paraZ = [double]$siteObj.levels.parapet }
    }

    function EX([double]$u) { return $OriginX + ($u - $frontMin) }
    function EY([double]$z) { return $OriginY + $z }

    # Ground line, earth poché & flanking architectural trees for human scale!
    Add-Line      $MS (EX ($frontMin - 2.6)) (EY 0.0) (EX ($frontMax + 2.6)) (EY 0.0) "A-SECT-CUT" | Out-Null
    Add-HatchRect $MS (EX ($frontMin - 2.6)) (EY -0.26) (EX ($frontMax + 2.6)) (EY 0.0) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
    if (-not $prof.HasWarehouse) {
        Draw-ElevTreeVector $MS (EX ($frontMin - 1.55)) (EY 0.0) 0.95
        Draw-ElevTreeVector $MS (EX ($frontMax + 1.55)) (EY 0.0) 0.85
    }

    $frontOri = if ($useYFront) { "V" } else { "H" }
    $withFins = ($prof.CodeName -match "SALMANI|RIYADH" -or $prof.Typology -eq "villa")
    $firstRoshU = -9999.0; $firstRoshTopZ = 0.0
    $prevMainPlanes = @()
    $bU1 = $frontMin; $bU2 = $frontMax; $topSpanU1 = $frontMin; $topSpanU2 = $frontMax
    $gridCoords = New-Object System.Collections.Generic.List[double]
    $shopIdx = 1

    # Gather front structural columns for elevation gridlines
    $sbRef = if ($useYFront) { [Math]::Max($prof.Setbacks.W, 4.0) } else { [Math]::Max($prof.Setbacks.S, 4.0) }
    $frontCols = @(if ($useYFront) {
        $gf.columns | Where-Object { [double]$_.cx -le ($depthMin + $sbRef + 3.0) } | Sort-Object cy
    } else {
        $gf.columns | Where-Object { [double]$_.cy -le ($depthMin + $sbRef + 3.0) } | Sort-Object cx
    })
    foreach ($fc in $frontCols) {
        $uPos = if ($useYFront) { [double]$fc.cy } else { [double]$fc.cx }
        if (-not ($gridCoords | Where-Object { [Math]::Abs($_ - $uPos) -lt 0.15 })) { $gridCoords.Add($uPos) }
    }

    # Pre-compute true 3D depth-sorted massing planes for every above-grade storey
    $allStoreyPlanes = New-Object System.Collections.ArrayList
    foreach ($stObj in $elevStoreys) {
        $pls = @(Get-FloorElevationPlanes -Floor $stObj.Floor -UseYFront $useYFront -DepthOrigin $depthMin)
        # Filter out far-rear warehouse behind open courtyard on commercial plots (drawn separately behind driveway gate)
        if ($prof.HasWarehouse -and $stObj.FlIdx -eq 0 -and $pls.Count -gt 1) {
            $minD = ($pls | Measure-Object -Property d1 -Minimum).Minimum
            $pls = @($pls | Where-Object { ($_.d1 - $minD) -le 6.5 })
        }
        $null = $allStoreyPlanes.Add($pls)
    }

    # Draw EVERY storey from Ground to Top with TRUE Painter's-Algorithm back-to-front depth planes!
    for ($fi = 0; $fi -lt $elevStoreys.Count; $fi++) {
        $stObj = $elevStoreys[$fi]
        $fl    = $stObj.Floor
        $isGf  = ($fi -eq 0)
        $isTop = ($fi -eq ($elevStoreys.Count - 1))
        $zBot  = [double]$stObj.Ffl
        $fH    = [double]$stObj.H
        $zTop  = $zBot + $fH
        $pls   = @($allStoreyPlanes[$fi])
        if ($pls.Count -eq 0) { continue }

        $minDFl = ($pls | Measure-Object -Property d1 -Minimum).Minimum
        $maxDFl = ($pls | Measure-Object -Property d1 -Maximum).Maximum
        $flU1   = ($pls | Measure-Object -Property u1 -Minimum).Minimum
        $flU2   = ($pls | Measure-Object -Property u2 -Maximum).Maximum
        if ($isGf) { $bU1 = $flU1; $bU2 = $flU2 }
        $topSpanU1 = $flU1; $topSpanU2 = $flU2

        # Determine if lower floor projects wider than THIS upper floor -> draw glass terrace balustrade & pergola!
        if ($fi -gt 0 -and $prevMainPlanes.Count -gt 0) {
            $prevU1 = ($prevMainPlanes | Measure-Object -Property u1 -Minimum).Minimum
            $prevU2 = ($prevMainPlanes | Measure-Object -Property u2 -Maximum).Maximum
            $prevMinD = ($prevMainPlanes | Measure-Object -Property d1 -Minimum).Minimum
            # Exposed side terraces (where upper floor steps in laterally)
            if (($flU1 - $prevU1) -ge 1.2) { Draw-ElevGlassRailing $MS (EX $prevU1) (EY $zBot) (EX $flU1) 1.10 }
            if (($prevU2 - $flU2) -ge 1.2) { Draw-ElevGlassRailing $MS (EX $flU2) (EY $zBot) (EX $prevU2) 1.10 }
            # Exposed FRONT roof terrace (where upper floor steps BACK >= 1.5m behind lower roof, e.g. PH Open Roof 02!)
            foreach ($pp in $prevMainPlanes) {
                if ($pp.isDetached) { continue }
                # Find any sub-span of $pp where this upper floor is stepped back > 1.5m deeper
                $isRecessedFront = $true
                foreach ($cp in $pls) {
                    if ($cp.u1 -lt ($pp.u2 - 0.5) -and $cp.u2 -gt ($pp.u1 + 0.5) -and ($cp.d1 - $pp.d1) -lt 1.5) {
                        $isRecessedFront = $false; break
                    }
                }
                if ($isRecessedFront -and ($pp.u2 - $pp.u1) -ge 2.2) {
                    Draw-ElevGlassRailing $MS (EX $pp.u1) (EY $zBot) (EX $pp.u2) 1.10
                    # Place pergola ONLY over the open lounge terrace bay (strictly avoiding any top-floor windows behind it!)
                    if ($isTop -and ($pp.u2 - $pp.u1) -ge 4.5 -and -not $prof.HasRetail) {
                        $pgU1 = $pp.u1 + 0.6; $pgU2 = [Math]::Min($pp.u2 - 0.6, $pgU1 + 6.2)
                        foreach ($fwChk in @($fl.windows)) {
                            if ($null -eq $fwChk -or [string]$fwChk.orientation -ne $frontOri) { continue }
                            $fwA = if ($useYFront) { [double]$fwChk.y1 } else { [double]$fwChk.x1 }
                            $fwB = if ($useYFront) { [double]$fwChk.y2 } else { [double]$fwChk.x2 }
                            if ($fwA -lt $pgU2 -and $fwB -gt $pgU1) {
                                # Trim pergola right edge cleanly before the window bay!
                                if ($fwA -gt ($pgU1 + 2.4)) { $pgU2 = $fwA - 0.55 }
                                elseif ($fwB -lt ($pgU2 - 2.4)) { $pgU1 = $fwB + 0.55 }
                                else { $pgU2 = $pgU1 }
                            }
                        }
                        if (($pgU2 - $pgU1) -ge 2.6) {
                            Draw-ElevPergola $MS (EX $pgU1) (EY $zBot) (EX $pgU2) 2.55
                        }
                    }
                }
            }
        }

        # Precompute foreground occlusion masks on THIS floor so deeper planes NEVER X-ray bleed through foreground volumes (e.g. Guard House)!
        $fgMasks = New-Object System.Collections.ArrayList
        foreach ($plM in $pls) {
            $mTop = if ($isGf -and $plM.isDetached) { $zBot + 3.10 } elseif ($isTop -and ($plM.d1 - $minDFl) -le 4.5) { $paraZ } else { $zTop }
            $null = $fgMasks.Add([PSCustomObject]@{ u1 = [double]$plM.u1; u2 = [double]$plM.u2; d1 = [double]$plM.d1; zTop = $mTop; isDet = [bool]$plM.isDetached })
        }

        # Draw each depth plane of this floor BACK-TO-FRONT (farthest -> closest!)
        $nonDetachedPlanes = @()
        foreach ($pl in $pls) {
            $u1 = [double]$pl.u1; $u2 = [double]$pl.u2; $d1 = [double]$pl.d1
            $isFg = (($d1 - $minDFl) -le 0.85)
            $isBg = (($d1 - $minDFl) -gt 2.40)
            $isDetachedGuard = ($isGf -and $pl.isDetached)
            if (-not $isDetachedGuard) { $nonDetachedPlanes += $pl }

            $massBot = $zBot
            $massTop = if ($isDetachedGuard) { $zBot + 3.10 }
                       elseif ($isTop -and ($d1 - $minDFl) -le 4.5) { $paraZ }
                       else { $zTop }
            $layMass = if ($isGf) { "A-ELEV-BASE" } elseif ($isBg) { "A-SECT-BEYD" } else { "A-ELEV-BODY" }
            $lwMass  = if ($isFg) { 0.055 } elseif ($isBg) { 0.02 } else { 0.04 }

            # Plinth on GF
            if ($isGf) {
                Add-Rect $MS (EX $u1) (EY 0.0) (EX $u2) (EY $zBot) "A-ELEV-BASE" 0.04 | Out-Null
            }
            # Main mass elevation outline
            Add-Rect $MS (EX $u1) (EY $massBot) (EX $u2) (EY $massTop) $layMass $lwMass | Out-Null

            # Cantilever cast soffit shadow under any upper-floor mass projecting > 0.60m forward of floor below!
            if ($fi -gt 0 -and $prevMainPlanes.Count -gt 0) {
                foreach ($pp in $prevMainPlanes) {
                    if ($pp.isDetached) { continue }
                    $ovA = [Math]::Max($u1, $pp.u1); $ovB = [Math]::Min($u2, $pp.u2)
                    if (($ovB - $ovA) -ge 1.0 -and ($pp.d1 - $d1) -ge 0.60) {
                        Add-HatchRect $MS (EX $ovA) (EY ($zBot - 0.26)) (EX $ovB) (EY $zBot) "ANSI31" 0.04 45.0 "A-COLS-PATT" | Out-Null
                        Add-Line $MS (EX $ovA) (EY ($zBot - 0.26)) (EX $ovB) (EY ($zBot - 0.26)) "A-ELEV-BASE" | Out-Null
                    }
                }
            }

            # Material texture: subtle stone ashlar coursing on GF base (clipped cleanly behind any closer foreground volume!)
            if ($isGf -and -not $isBg) {
                for ($jy = $zBot + 0.55; $jy -lt ($massTop - 0.20); $jy += 0.55) {
                    $segStart = $u1; $segEnd = $u2
                    foreach ($fm in $fgMasks) {
                        if ($fm.d1 -lt ($d1 - 0.85) -and $jy -le ($fm.zTop + 0.20)) {
                            if ($fm.u1 -le $segStart -and $fm.u2 -ge $segEnd) { $segStart = $segEnd }
                            elseif ($fm.u1 -gt $segStart -and $fm.u1 -lt $segEnd -and $fm.u2 -ge $segEnd) { $segEnd = $fm.u1 }
                            elseif ($fm.u2 -gt $segStart -and $fm.u2 -lt $segEnd -and $fm.u1 -le $segStart) { $segStart = $fm.u2 }
                        }
                    }
                    if (($segEnd - $segStart) -ge 0.40) {
                        Add-Line $MS (EX $segStart) (EY $jy) (EX $segEnd) (EY $jy) "A-FURN" | Out-Null
                    }
                }
                if ($prof.HasRetail) {
                    $signBot = $zTop - 0.95; $signTop = $zTop - 0.15
                    Add-Line $MS (EX $u1) (EY $signBot) (EX $u2) (EY $signBot) "A-ELEV-BASE" | Out-Null
                    Add-Line $MS (EX $u1) (EY $signTop) (EX $u2) (EY $signTop) "A-SECT-CUT" | Out-Null
                }
            } else {
                # Crisp slab-edge architectural reveal band between floors
                Add-Line $MS (EX $u1) (EY ($zBot + 0.16)) (EX $u2) (EY ($zBot + 0.16)) "A-FURN" | Out-Null
                if ($isDetachedGuard) {
                    Add-Rect $MS (EX ($u1 - 0.10)) (EY $massTop) (EX ($u2 + 0.10)) (EY ($massTop + 0.16)) "A-ELEV-BODY" 0.04 | Out-Null
                }
            }

            # Top roof cornice, parapet coping & recessed architectural crown slots
            if ($isTop -and -not $isDetachedGuard -and $massTop -ge ($paraZ - 0.1)) {
                Add-Rect $MS (EX ($u1 - 0.16)) (EY $roofZ) (EX ($u2 + 0.16)) (EY ($roofZ + 0.24)) "A-ELEV-BODY" 0.05 | Out-Null
                Add-Rect $MS (EX ($u1 - 0.14)) (EY $paraZ) (EX ($u2 + 0.14)) (EY ($paraZ + 0.20)) "A-ELEV-BODY" 0.045 | Out-Null
                for ($fx = $u1 + 0.55; $fx -le ($u2 - 1.15); $fx += 1.45) {
                    Add-Rect $MS (EX $fx) (EY ($roofZ + 0.44)) (EX ($fx + 0.72)) (EY ($paraZ - 0.28)) "A-ELEV-ROSH" | Out-Null
                }
            }

            # Project ALL non-occluded windows belonging to this massing plane (within +/- 0.75m of d1)
            foreach ($fw in @($fl.windows)) {
                if ($null -eq $fw -or [string]$fw.orientation -ne $frontOri) { continue }
                $wd  = if ($useYFront) { [double]$fw.x1 } else { [double]$fw.y1 }
                $wu1 = if ($useYFront) { [double]$fw.y1 } else { [double]$fw.x1 }
                $wu2 = if ($useYFront) { [double]$fw.y2 } else { [double]$fw.x2 }
                if ([Math]::Abs($wd - $d1) -gt 0.75) { continue }
                if ($wu1 -lt ($u1 - 0.30) -or $wu2 -gt ($u2 + 0.30)) { continue }
                $rw = $wu2 - $wu1
                $isSf = ([string]$fw.tag -match "^SF")
                $rsill = if ($null -ne $fw.PSObject.Properties['sill_m'] -and $null -ne $fw.sill_m) { [double]$fw.sill_m } elseif ($isSf) { 0.05 } else { 0.85 }
                $rh = if ($null -ne $fw.PSObject.Properties['height_m'] -and $null -ne $fw.height_m) { [double]$fw.height_m } else { [Math]::Min(2.00, $fH - $rsill - 0.55) }
                # TRUE FOREGROUND OCCLUSION CHECK: Skip any background window hidden behind a closer foreground mass (e.g. Guard House)!
                $wMidU = ($wu1 + $wu2) * 0.5; $wMidZ = $zBot + $rsill + $rh * 0.5
                $occluded = $false
                foreach ($fm in $fgMasks) {
                    if ($fm.d1 -lt ($d1 - 0.85) -and $wMidU -ge ($fm.u1 - 0.15) -and $wMidU -le ($fm.u2 + 0.15) -and $wMidZ -le ($fm.zTop + 0.20)) {
                        $occluded = $true; break
                    }
                }
                if ($occluded) { continue }
                $rdep = if ($null -ne $fw.PSObject.Properties['roshan_depth_m'] -and $null -ne $fw.roshan_depth_m) { [double]$fw.roshan_depth_m } else { 0.0 }
                if ($rdep -gt 0.05 -or [string]$fw.tag -match "^R") {
                    Add-RoshanBay $MS (EX $wu1) (EY ($zBot + $rsill)) $rw $rh
                    if ($firstRoshU -lt -9000.0) { $firstRoshU = ($wu1 + $wu2) * 0.5; $firstRoshTopZ = $zBot + $rsill + $rh }
                } else {
                    Draw-ElevWindow $MS (EX $wu1) (EY ($zBot + $rsill)) (EX $wu2) (EY ($zBot + $rsill + $rh)) $isBg $isSf $withFins
                    if ($isGf -and $prof.HasRetail -and $rw -ge 1.8) {
                        $signBot = $zTop - 0.95; $signTop = $zTop - 0.15
                        Add-Rect  $MS (EX ($wu1 + 0.15)) (EY ($signBot + 0.08)) (EX ($wu2 - 0.15)) (EY ($signTop - 0.08)) "A-ELEV-SIGN" 0.02 | Out-Null
                        Add-Label $MS (EX (($wu1 + $wu2) * 0.5)) (EY (($signBot + $signTop) * 0.5)) ("SHOP 0$shopIdx SIGNAGE") 0.19 ([Math]::Max(1.8, $rw - 0.4)) "A-ELEV-SIGN" "ARCH_BOLD" 5 | Out-Null
                        $shopIdx++
                    }
                }
            }

            # Project ALL non-occluded exterior doors & sliding terrace doors on this plane!
            foreach ($fd in @($fl.doors)) {
                if ($null -eq $fd -or [string]$fd.orientation -ne $frontOri) { continue }
                $dHost = if ($null -ne $fd.PSObject.Properties['host_type']) { [string]$fd.host_type } else { "" }
                $dtp = ([string]$fd.type).ToLower()
                if ($dHost -eq "gate" -or $dtp -eq "portal") { continue }
                $dd  = if ($useYFront) { [double]$fd.x1 } else { [double]$fd.y1 }
                $du1 = if ($useYFront) { [double]$fd.y1 } else { [double]$fd.x1 }
                $du2 = if ($useYFront) { [double]$fd.y2 } else { [double]$fd.x2 }
                if ([Math]::Abs($dd - $d1) -gt 0.75) { continue }
                if ($du1 -lt ($u1 - 0.30) -or $du2 -gt ($u2 + 0.30)) { continue }
                $dh = if ($null -ne $fd.PSObject.Properties['height_m'] -and $null -ne $fd.height_m) { [double]$fd.height_m } else { 2.30 }
                $dMidU = ($du1 + $du2) * 0.5; $dMidZ = $zBot + $dh * 0.5
                $occludedD = $false
                foreach ($fm in $fgMasks) {
                    if ($fm.d1 -lt ($d1 - 0.85) -and $dMidU -ge ($fm.u1 - 0.15) -and $dMidU -le ($fm.u2 + 0.15) -and $dMidZ -le ($fm.zTop + 0.20)) {
                        $occludedD = $true; break
                    }
                }
                if ($occludedD) { continue }
                $connStr = if ($null -ne $fd.PSObject.Properties['connects'] -and $null -ne $fd.connects) { ($fd.connects -join " ").ToUpper() } else { "" }
                $isMain = ($isGf -and ($connStr -match "EXTERIOR") -and -not $isDetachedGuard -and ($dtp -eq "double" -or [string]$fd.tag -eq "D1"))
                $isOfficeEntry = ($isGf -and $prof.HasRetail -and (([string]$fd.id -match "LOB|OFF|HQ|D2") -or ($connStr -match "LOBBY|OFFICE")))
                if ($isOfficeEntry) {
                    $signBot = $zTop - 0.95; $signTop = $zTop - 0.15
                    $ox1 = [Math]::Max($u1 + 0.15, $du1 - 0.55); $ox2 = [Math]::Min($u2 - 0.15, $du2 + 0.55)
                    Add-Poly $MS @((EX $ox1), (EY $zBot), (EX $ox1), (EY ($signBot - 0.05)), (EX ($ox1 + 0.42)), (EY ($signTop - 0.05)), (EX ($ox2 - 0.42)), (EY ($signTop - 0.05)), (EX $ox2), (EY ($signBot - 0.05)), (EX $ox2), (EY $zBot)) "A-ELEV-ROSH" $false 0.05 | Out-Null
                    Add-Label $MS (EX (($du1 + $du2) * 0.5)) (EY (($signBot + $signTop) * 0.5)) "OFFICE HQ" 0.19 ([Math]::Max(2.0, $ox2 - $ox1 - 0.5)) "A-ELEV-SIGN" "ARCH_BOLD" 5 | Out-Null
                }
                Draw-ElevDoor $MS (EX $du1) (EY $zBot) (EX $du2) (EY ($zBot + $dh)) (EY 0.0) ($dtp -eq "double") ($dtp -eq "sliding") ($isMain -and -not $prof.HasRetail) $isBg
            }

            if ($isDetachedGuard) {
                Add-Label $MS (EX (($u1 + $u2) * 0.5)) (EY ($massTop + 0.45)) "GUARD HOUSE" 0.15 ([Math]::Max(2.2, $u2 - $u1)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
            }
        }
        $prevMainPlanes = $nonDetachedPlanes
    }

    # ADA Ramp in Elevation (if present on GF)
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

    # Driveway Sliding Gate (Commercial Warehouse vs Residential Shaded Carport!)
    $drvList = @(if ($null -ne $gf.PSObject.Properties['driveways'] -and $null -ne $gf.driveways) { $gf.driveways })
    if ($drvList.Count -gt 0) {
        $drv = $drvList[0]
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
            # Sleek residential louvered carport canopy + motorized garage gate
            Add-Rect $MS (EX ($gu1 + 0.05)) (EY 0.0) (EX ($gu2 - 0.05)) (EY 2.85) "A-DOOR" 0.03 | Out-Null
            Add-Rect $MS (EX ($gu1 - 0.15)) (EY 2.85) (EX ($gu2 + 0.15)) (EY 3.15) "A-ELEV-BODY" 0.045 | Out-Null
            for ($bar = $gu1 + 0.35; $bar -lt ($gu2 - 0.25); $bar += 0.35) {
                Add-Line $MS (EX $bar) (EY 0.15) (EX $bar) (EY 2.80) "A-ELEV-ROSH" | Out-Null
            }
            Add-Label $MS (EX $gMid) (EY 3.45) ("SHADED CARPORT ({0:N2}m)" -f ($gu2 - $gu1)) 0.15 ([Math]::Max(2.4, $gu2 - $gu1)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
        }
    }

    # Subtle cut-away perimeter boundary fence reference line for walled residential villas (so GF remains 100% readable!)
    if ($prof.Typology -eq "villa" -and $prof.Setbacks.S -ge 3.0) {
        Add-Line $MS (EX $frontMin) (EY 2.20) (EX $frontMax) (EY 2.20) "A-WALL-FENC" 0.7 | Out-Null
        Add-Label $MS (EX ($frontMin + 2.5)) (EY 2.42) "PERIMETER FENCE LINE (H=2.20m CUT AWAY)" 0.13 5.2 "A-WALL-FENC" "ARCH_EN" 4 | Out-Null
    }

    # Recessed Stair Penthouse silhouette on roof (synchronized +2.95m top with Section!)
    $topLabelZ = $paraZ + 0.22
    $pentTopZ = $roofZ + 2.95
    $topStairs = @(if ($null -ne $topFl.PSObject.Properties['stairs'] -and $null -ne $topFl.stairs) { $topFl.stairs })
    if ($topStairs.Count -gt 0 -and $null -ne $topStairs[0].PSObject.Properties['enclosure_clear'] -and $null -ne $topStairs[0].enclosure_clear) {
        $ec = $topStairs[0].enclosure_clear
        $pu1 = if ($useYFront) { [double]$ec.y1 } else { [double]$ec.x1 }
        $pu2 = if ($useYFront) { [double]$ec.y2 } else { [double]$ec.x2 }
        $pentZ = $roofZ + 2.75
        if ($pentZ -gt ($paraZ + 0.35)) {
            Add-Rect $MS (EX $pu1) (EY ($paraZ + 0.20)) (EX $pu2) (EY $pentZ) "A-SECT-BEYD" 0.025 | Out-Null
            Add-Rect $MS (EX ($pu1 - 0.14)) (EY $pentZ) (EX ($pu2 + 0.14)) (EY $pentTopZ) "A-SECT-BEYD" 0.03 | Out-Null
            Add-Label $MS (EX (($pu1 + $pu2) * 0.5)) (EY (($paraZ + $pentZ) * 0.5 + 0.1)) "STAIR P.H.\P(SET BACK)" 0.15 ([Math]::Max(2.2, $pu2 - $pu1)) "A-SECT-BEYD" "ARCH_EN" 5 | Out-Null
            $topLabelZ = $pentTopZ
        }
    }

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
    Add-LevelTagStack $MS (EX ($frontMax + 1.2)) $OriginY ($lvlList.ToArray()) $true 0.68

    # Grid bubbles & overall frontage width dimension strictly BELOW bubbles!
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
        x2 = $OriginX + $plotW + 6.0; y2 = $OriginY + $topLabelZ + 2.2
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
    $cutWallOri = if ($cutAlongX) { "V" } else { "H" }
    $parWallOri = if ($cutAlongX) { "H" } else { "V" }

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

    $sbDepthSec = if ($cutAlongX) { $prof.Setbacks.W } else { $prof.Setbacks.S }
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

    # Pre-collect basement footprints so underground tanks NEVER render inside basement rooms!
    $basementSpans = New-Object System.Collections.ArrayList
    foreach ($stR in $secStoreys) {
        if ($stR.IsBase) {
            foreach ($bsp in @(Get-SpecSectionSpans -Floor $stR.Floor -CutCoord $SectionX -CutAxis $cutAxis)) {
                $null = $basementSpans.Add($bsp)
            }
        }
    }

    # 2. Cut TRUE built slabs, drop beams, openings, interiors-beyond & true stair profiles!
    $slabT = 0.28
    $minStructZ = -1.60
    $prevFloorSpans = @()
    for ($si = 0; $si -lt $secStoreys.Count; $si++) {
        $stRow  = $secStoreys[$si]
        $fl     = $stRow.Floor
        $isGf   = [bool]$stRow.IsGf
        $isBase = [bool]$stRow.IsBase
        $isTop  = ($si -eq ($secStoreys.Count - 1))
        $zBot   = [double]$stRow.Ffl
        $fH     = [double]$stRow.H
        $zTop   = $zBot + $fH
        if ($isBase -and ($zBot - 0.85) -lt $minStructZ) { $minStructZ = $zBot - 0.85 }

        $spans = @(Get-SpecSectionSpans -Floor $fl -CutCoord $SectionX -CutAxis $cutAxis)

        # Open roof terraces (is_outdoor: true) cut at SectionX above a lower floor -> draw waterproof slab + 1.10m glass balustrade!
        if ($si -gt 0) {
            foreach ($rm in @($fl.rooms)) {
                if ($null -eq $rm -or -not ($null -ne $rm.PSObject.Properties['is_outdoor'] -and [bool]$rm.is_outdoor)) { continue }
                foreach ($rr in @($rm.rects)) {
                    $hitO = if ($cutAlongX) { ([double]$rr.y1 -le $SectionX -and [double]$rr.y2 -ge $SectionX) } else { ([double]$rr.x1 -le $SectionX -and [double]$rr.x2 -ge $SectionX) }
                    if (-not $hitO) { continue }
                    $oa = if ($cutAlongX) { [double]$rr.x1 } else { [double]$rr.y1 }
                    $ob = if ($cutAlongX) { [double]$rr.x2 } else { [double]$rr.y2 }
                    if (($ob - $oa) -lt 1.0) { continue }
                    # Terrace slab (stepped -0.05m for rainwater waterproofing!)
                    Add-HatchRect $MS (SX $oa) (SY ($zBot - $slabT)) (SX $ob) (SY ($zBot - 0.05)) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                    Add-Rect      $MS (SX $oa) (SY ($zBot - $slabT)) (SX $ob) (SY ($zBot - 0.05)) "A-SECT-CUT" 0.03 | Out-Null
                    # 1.10m Glass Balustrade at exposed terrace edge (away from cut building walls)
                    $builtAtA = $false; $builtAtB = $false
                    foreach ($sp in $spans) {
                        if ([Math]::Abs($sp.a - $oa) -lt 0.5 -or [Math]::Abs($sp.b - $oa) -lt 0.5) { $builtAtA = $true }
                        if ([Math]::Abs($sp.a - $ob) -lt 0.5 -or [Math]::Abs($sp.b - $ob) -lt 0.5) { $builtAtB = $true }
                    }
                    if (-not $builtAtA) {
                        Add-Rect $MS (SX $oa) (SY ($zBot - 0.05)) (SX ($oa + 0.16)) (SY ($zBot + 1.05)) "A-SECT-CUT" 0.03 | Out-Null
                    }
                    if (-not $builtAtB) {
                        Add-Rect $MS (SX ($ob - 0.16)) (SY ($zBot - 0.05)) (SX $ob) (SY ($zBot + 1.05)) "A-SECT-CUT" 0.03 | Out-Null
                    }
                    # Also draw glass balustrade line in elevation beyond along the terrace
                    Draw-ElevGlassRailing $MS (SX ($oa + 0.16)) (SY ($zBot - 0.05)) (SX ($ob - 0.16)) 1.05
                }
            }
        }

        foreach ($sp in $spans) {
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
                Add-HatchRect $MS (SX $sa) (SY 0.0) (SX $sb) (SY $gfFfl) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                Add-Rect      $MS (SX $sa) (SY 0.0) (SX $sb) (SY $gfFfl) "A-SECT-CUT" 0.04 | Out-Null
                $eaveZ  = $gfFfl + $WarehouseClearH
                $ridgeZ = $eaveZ + $whRidgeRise
                $eMid   = ($sa + $sb) * 0.5; $halfSp = [Math]::Max(1.0, ($sb - $sa) * 0.5)
                Add-Poly $MS @((SX $sa),(SY ($eaveZ + 0.25)), (SX $eMid),(SY ($ridgeZ + 0.25)), (SX $sb),(SY ($eaveZ + 0.25))) "A-SECT-CUT" $false 0.05 | Out-Null
                Add-Poly $MS @((SX $sa),(SY $eaveZ), (SX $eMid),(SY $ridgeZ), (SX $sb),(SY $eaveZ)) "A-SECT-CUT" $false 0.03 | Out-Null
                Add-Line $MS (SX $sa) (SY $eaveZ) (SX $sb) (SY $eaveZ) "A-STAIR" | Out-Null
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
                # True RC Structural Floor Slab + 8cm Screed Finish Line + Suspended Ceiling!
                $slabBot = if ($isGf -and -not $prof.HasBasement) { 0.0 } else { $zBot - $slabT }
                Add-HatchRect $MS (SX $sa) (SY $slabBot) (SX $sb) (SY $zBot) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                Add-Rect      $MS (SX $sa) (SY $slabBot) (SX $sb) (SY $zBot) "A-SECT-CUT" 0.04 | Out-Null
                Add-Line      $MS (SX $sa) (SY ($zBot - 0.08)) (SX $sb) (SY ($zBot - 0.08)) "A-FURN" | Out-Null
                if ($isGf -and -not $prof.HasBasement) {
                    # Ground RC tie beam below grade slab
                    Add-Rect $MS (SX $sa) (SY -0.45) (SX $sb) (SY 0.0) "A-SECT-CUT" 0.025 | Out-Null
                }
                if ($isBase) {
                    Add-HatchRect $MS (SX ($sa - 0.30)) (SY ($zBot - $slabT - 0.25)) (SX ($sb + 0.30)) (SY ($zBot - $slabT)) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                    Add-Rect      $MS (SX ($sa - 0.30)) (SY ($zBot - $slabT - 0.25)) (SX ($sb + 0.30)) (SY ($zBot - $slabT)) "A-SECT-CUT" 0.03 | Out-Null
                }
                # Suspended gypsum drop ceiling (-0.42m below slab soffit)
                Add-Line $MS (SX ($sa + 0.22)) (SY ($zTop - $slabT - 0.28)) (SX ($sb - 0.22)) (SY ($zTop - $slabT - 0.28)) "A-SITE-SETB" 0.6 | Out-Null
                $dimColX = if ($frontBlockStart -lt 9000.0) { [Math]::Min($sa, $frontBlockStart) - 0.65 } else { $sa - 0.65 }
                Add-DimAligned $MS (SX $dimColX) (SY $zBot) (SX $dimColX) (SY $zTop) (SX $dimColX) (SY (($zBot + $zTop) * 0.5)) "A-ANNO-IDIM" 0.19 | Out-Null

                if ($isTop) {
                    # Insulated top roof slab (28cm RC + 10cm XPS thermal insulation + parapet with coping!)
                    Add-HatchRect $MS (SX $sa) (SY $zTop) (SX $sb) (SY ($zTop + $slabT)) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                    Add-Rect      $MS (SX $sa) (SY $zTop) (SX $sb) (SY ($zTop + $slabT)) "A-SECT-CUT" 0.04 | Out-Null
                    Add-HatchRect $MS (SX ($sa + 0.25)) (SY ($zTop + $slabT)) (SX ($sb - 0.25)) (SY ($zTop + $slabT + 0.12)) "ANSI31" 0.04 0.0 "A-STAIR" | Out-Null
                    Add-HatchRect $MS (SX $sa) (SY ($zTop + $slabT)) (SX ($sa + 0.25)) (SY $paraZ) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                    Add-Rect      $MS (SX $sa) (SY ($zTop + $slabT)) (SX ($sa + 0.25)) (SY $paraZ) "A-SECT-CUT" 0.04 | Out-Null
                    Add-Rect      $MS (SX ($sa - 0.06)) (SY $paraZ) (SX ($sa + 0.31)) (SY ($paraZ + 0.10)) "A-SECT-CUT" 0.03 | Out-Null
                    Add-HatchRect $MS (SX ($sb - 0.25)) (SY ($zTop + $slabT)) (SX $sb) (SY $paraZ) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                    Add-Rect      $MS (SX ($sb - 0.25)) (SY ($zTop + $slabT)) (SX $sb) (SY $paraZ) "A-SECT-CUT" 0.04 | Out-Null
                    Add-Rect      $MS (SX ($sb - 0.31)) (SY $paraZ) (SX ($sb + 0.06)) (SY ($paraZ + 0.10)) "A-SECT-CUT" 0.03 | Out-Null
                    if (($sb - $sa) -ge 6.0) {
                        $hvX = $sa + 1.1
                        Add-Rect  $MS (SX $hvX) (SY ($zTop + $slabT + 0.12)) (SX ($hvX + 1.9)) (SY ($zTop + $slabT + 1.02)) "A-FURN" | Out-Null
                        Add-Label $MS (SX ($hvX + 0.95)) (SY ($zTop + $slabT + 0.56)) "HVAC" 0.16 1.7 "A-FURN" "ARCH_EN" 5 | Out-Null
                    }
                }
            }
        }

        # 2A. TRUE INTERIOR ELEVATIONS BEYOND THE CUT PLANE (Doors & Windows visible up to 5.0m behind SectionX!)
        foreach ($bd in @($fl.doors)) {
            if ($null -eq $bd -or [string]$bd.orientation -ne $parWallOri) { continue }
            $bDist = if ($cutAlongX) { [double]$bd.y1 - $SectionX } else { [double]$bd.x1 - $SectionX }
            if ($bDist -lt 0.15 -or $bDist -gt 5.20) { continue }
            $da = if ($cutAlongX) { [double]$bd.x1 } else { [double]$bd.y1 }
            $db = if ($cutAlongX) { [double]$bd.x2 } else { [double]$bd.y2 }
            $dh = if ($null -ne $bd.PSObject.Properties['height_m'] -and [double]$bd.height_m -gt 0.5) { [double]$bd.height_m } else { 2.20 }
            $dtp = ([string]$bd.type).ToLower()
            if ($dtp -eq "portal") {
                Add-Rect $MS (SX $da) (SY $zBot) (SX $db) (SY ($zBot + $dh)) "A-SECT-BEYD" 0.015 | Out-Null
            } else {
                Draw-ElevDoor $MS (SX $da) (SY $zBot) (SX $db) (SY ($zBot + $dh)) (SY $zBot) ($dtp -eq "double") ($dtp -eq "sliding") $false $true
            }
        }
        foreach ($bw in @($fl.windows)) {
            if ($null -eq $bw -or [string]$bw.orientation -ne $parWallOri) { continue }
            $bDist = if ($cutAlongX) { [double]$bw.y1 - $SectionX } else { [double]$bw.x1 - $SectionX }
            if ($bDist -lt 0.15 -or $bDist -gt 5.20) { continue }
            $wa = if ($cutAlongX) { [double]$bw.x1 } else { [double]$bw.y1 }
            $wb = if ($cutAlongX) { [double]$bw.x2 } else { [double]$bw.y2 }
            $wsill = if ($null -ne $bw.PSObject.Properties['sill_m'] -and $null -ne $bw.sill_m) { [double]$bw.sill_m } else { 0.90 }
            $wh = if ($null -ne $bw.PSObject.Properties['height_m'] -and [double]$bw.height_m -gt 0.2) { [double]$bw.height_m } else { 1.65 }
            Draw-ElevWindow $MS (SX $wa) (SY ($zBot + $wsill)) (SX $wb) (SY ($zBot + $wsill + $wh)) $true $false $false
        }

        # 2B. TRUE CUT WALLS WITH STRUCTURAL DROP BEAMS & FOOTINGS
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
            $wMid   = ($wa + $wb) * 0.5
            $cutWallCenters.Add($wMid)
            $hUse = $fH
            if ($isGf -and $hasWarehouse) {
                foreach ($we in $whEnvs) {
                    $weA = if ($cutAlongX) { [double]$we.x1 } else { [double]$we.y1 }
                    $weB = if ($cutAlongX) { [double]$we.x2 } else { [double]$we.y2 }
                    if ($wMid -ge ($weA - 0.3) -and $wMid -le ($weB + 0.3)) { $hUse = $WarehouseClearH + 0.25 }
                }
            }
            Add-HatchRect $MS (SX $wa) (SY $zBot) (SX $wb) (SY ($zBot + $hUse)) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
            Add-Rect      $MS (SX $wa) (SY $zBot) (SX $wb) (SY ($zBot + $hUse)) "A-SECT-CUT" 0.04 | Out-Null
            # Structural RC Drop Beam at slab soffit (45cm deep below floor above)
            if ($wThick -ge 0.18 -and $hUse -le ($fH + 0.1)) {
                Add-HatchRect $MS (SX ($wa - 0.04)) (SY ($zTop - $slabT - 0.22)) (SX ($wb + 0.04)) (SY ($zTop - $slabT)) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                Add-Rect      $MS (SX ($wa - 0.04)) (SY ($zTop - $slabT - 0.22)) (SX ($wb + 0.04)) (SY ($zTop - $slabT)) "A-SECT-CUT" 0.03 | Out-Null
            }
            # True RC Footings + Neck Column + Lean Concrete Blinding under EVERY cut load-bearing wall!
            if ((($isGf -and -not $prof.HasBasement) -or $isBase) -and $wThick -ge 0.18) {
                if (($wMid - $lastFootingPos) -ge 1.40) {
                    $fTop = if ($isBase) { $zBot - $slabT - 0.25 } else { -0.95 }
                    $fBot = $fTop - 0.45
                    Add-HatchRect $MS (SX ($wMid - 0.65)) (SY $fBot) (SX ($wMid + 0.65)) (SY $fTop) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                    Add-Rect      $MS (SX ($wMid - 0.65)) (SY $fBot) (SX ($wMid + 0.65)) (SY $fTop) "A-SECT-CUT" 0.03 | Out-Null
                    Add-Rect      $MS (SX ($wMid - 0.72)) (SY ($fBot - 0.10)) (SX ($wMid + 0.72)) (SY $fBot) "A-FURN" | Out-Null
                    if (-not $isBase) {
                        Add-HatchRect $MS (SX ($wMid - 0.15)) (SY $fTop) (SX ($wMid + 0.15)) (SY -0.45) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                        Add-Rect      $MS (SX ($wMid - 0.15)) (SY $fTop) (SX ($wMid + 0.15)) (SY -0.45) "A-SECT-CUT" 0.03 | Out-Null
                    }
                    $lastFootingPos = $wMid
                }
            }
        }

        # 2C. TRUE CUT OPENINGS (Doors & Windows ACTUALLY INTERSECTED by SectionX — exact sill, glazing, lintel & door frame!)
        foreach ($cd in @($fl.doors)) {
            if ($null -eq $cd -or [string]$cd.orientation -ne $cutWallOri) { continue }
            $hitsD = if ($cutAlongX) { ([double]$cd.y1 -le ($SectionX + 0.02) -and [double]$cd.y2 -ge ($SectionX - 0.02)) } else { ([double]$cd.x1 -le ($SectionX + 0.02) -and [double]$cd.x2 -ge ($SectionX - 0.02)) }
            if (-not $hitsD) { continue }
            $da = if ($cutAlongX) { [double]$cd.x1 } else { [double]$cd.y1 }
            $db = if ($cutAlongX) { [double]$cd.x2 } else { [double]$cd.y2 }
            $dMid = ($da + $db) * 0.5
            $dh = if ($null -ne $cd.PSObject.Properties['height_m'] -and [double]$cd.height_m -gt 0.5) { [double]$cd.height_m } else { 2.20 }
            $linZ = [Math]::Min($zTop - $slabT, $zBot + $dh)
            $cutWallCenters.Add($dMid)
            # Cut lintel & RC beam ABOVE cut door
            Add-HatchRect $MS (SX $da) (SY $linZ) (SX $db) (SY $zTop) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
            Add-Rect      $MS (SX $da) (SY $linZ) (SX $db) (SY $zTop) "A-SECT-CUT" 0.04 | Out-Null
            # Crisp double-line cut door jamb/leaf below lintel (skip leaf on open portals!)
            $cdType = ([string]$cd.type).ToLower()
            if ($cdType -ne "portal") {
                $dLayCut = if ($cdType -eq "sliding") { "A-GLAZ" } else { "A-DOOR" }
                Add-Rect $MS (SX $da) (SY $zBot) (SX $db) (SY $linZ) $dLayCut 0.025 | Out-Null
                Add-Line $MS (SX $dMid) (SY $zBot) (SX $dMid) (SY $linZ) $dLayCut | Out-Null
            }
        }
        foreach ($cwWin in @($fl.windows)) {
            if ($null -eq $cwWin -or [string]$cwWin.orientation -ne $cutWallOri) { continue }
            $hitsW = if ($cutAlongX) { ([double]$cwWin.y1 -le ($SectionX + 0.02) -and [double]$cwWin.y2 -ge ($SectionX - 0.02)) } else { ([double]$cwWin.x1 -le ($SectionX + 0.02) -and [double]$cwWin.x2 -ge ($SectionX - 0.02)) }
            if (-not $hitsW) { continue }
            $wa = if ($cutAlongX) { [double]$cwWin.x1 } else { [double]$cwWin.y1 }
            $wb = if ($cutAlongX) { [double]$cwWin.x2 } else { [double]$cwWin.y2 }
            $wMid = ($wa + $wb) * 0.5
            $wsill = if ($null -ne $cwWin.PSObject.Properties['sill_m'] -and $null -ne $cwWin.sill_m) { [double]$cwWin.sill_m } else { 0.85 }
            $wh    = if ($null -ne $cwWin.PSObject.Properties['height_m'] -and [double]$cwWin.height_m -gt 0.2) { [double]$cwWin.height_m } else { 1.80 }
            $sillZ = $zBot + $wsill; $headZ = [Math]::Min($zTop - $slabT, $sillZ + $wh)
            $cutWallCenters.Add($wMid)
            # Solid spandrel below sill
            if ($wsill -gt 0.05) {
                Add-HatchRect $MS (SX $wa) (SY $zBot) (SX $wb) (SY $sillZ) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                Add-Rect      $MS (SX $wa) (SY $zBot) (SX $wb) (SY $sillZ) "A-SECT-CUT" 0.04 | Out-Null
            }
            # Double-glazed window profile in section (2 glass panes + sill/head frames)
            Add-Rect $MS (SX $wa) (SY $sillZ) (SX $wb) (SY $headZ) "A-GLAZ" 0.025 | Out-Null
            Add-Line $MS (SX ($wMid - 0.025)) (SY $sillZ) (SX ($wMid - 0.025)) (SY $headZ) "A-GLAZ" | Out-Null
            Add-Line $MS (SX ($wMid + 0.025)) (SY $sillZ) (SX ($wMid + 0.025)) (SY $headZ) "A-GLAZ" | Out-Null
            # Solid lintel & beam above window head
            Add-HatchRect $MS (SX $wa) (SY $headZ) (SX $wb) (SY $zTop) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
            Add-Rect      $MS (SX $wa) (SY $headZ) (SX $wb) (SY $zTop) "A-SECT-CUT" 0.04 | Out-Null
        }

        # 3. TRUE ARCHITECTURAL STAIRCASE IN SECTION (Strictly respects actual flight run axis & cut intersection!)
        foreach ($st in @($fl.stairs)) {
            $ec = $st.enclosure_clear
            if ($null -eq $ec) { continue }
            $ecCut1 = if ($cutAlongX) { [double]$ec.y1 } else { [double]$ec.x1 }
            $ecCut2 = if ($cutAlongX) { [double]$ec.y2 } else { [double]$ec.x2 }
            $ecD1   = if ($cutAlongX) { [double]$ec.x1 } else { [double]$ec.y1 }
            $ecD2   = if ($cutAlongX) { [double]$ec.x2 } else { [double]$ec.y2 }
            # Only draw stair section if cut line passes INSIDE the stair enclosure!
            if ($SectionX -lt ($ecCut1 - 0.25) -or $SectionX -gt ($ecCut2 + 0.25)) { continue }

            $nRisers = if ($null -ne $st.total_risers) { [int]$st.total_risers } else { 22 }
            $halfR = [int][Math]::Floor($nRisers / 2)
            $rH = $fH / [double]$nRisers
            $stFlts = @(if ($null -ne $st.PSObject.Properties['flights'] -and $null -ne $st.flights) { $st.flights })

            # Check whether flights run ALONG the section display axis (profile view) or PERPENDICULAR (elevation of risers!)
            $runsAlongDisplay = $true
            $cutFlight = $null
            if ($stFlts.Count -gt 0) {
                $f0 = $stFlts[0]
                $fLenX = [double]$f0.x2 - [double]$f0.x1; $fLenY = [double]$f0.y2 - [double]$f0.y1
                $fltRunsY = ($fLenY -ge $fLenX)
                $runsAlongDisplay = (($cutAlongX -and -not $fltRunsY) -or (-not $cutAlongX -and $fltRunsY))
                foreach ($fItem in $stFlts) {
                    $fC1 = if ($cutAlongX) { [double]$fItem.y1 } else { [double]$fItem.x1 }
                    $fC2 = if ($cutAlongX) { [double]$fItem.y2 } else { [double]$fItem.x2 }
                    if ($SectionX -ge ($fC1 - 0.15) -and $SectionX -le ($fC2 + 0.15)) { $cutFlight = $fItem; break }
                }
            }

            if ($runsAlongDisplay) {
                # TRUE PROFILE VIEW: flights run along the horizontal section axis!
                $refFlt = if ($null -ne $cutFlight) { $cutFlight } elseif ($stFlts.Count -gt 0) { $stFlts[0] } else { $null }
                $sd1 = if ($null -ne $refFlt) { if ($cutAlongX) { [double]$refFlt.x1 } else { [double]$refFlt.y1 } } else { $ecD1 + 1.2 }
                $sd2 = if ($null -ne $refFlt) { if ($cutAlongX) { [double]$refFlt.x2 } else { [double]$refFlt.y2 } } else { $ecD2 - 1.2 }
                $treadRun = ($sd2 - $sd1) / [Math]::Max(1, $halfR)
                $midZ = $zBot + $halfR * $rH

                # Draw ascending flight ONLY if not top floor (or if top floor leads to roof penthouse)
                $ptsUp = New-Object System.Collections.Generic.List[double]
                for ($r = 0; $r -lt $halfR; $r++) {
                    $rd = $sd1 + $r * $treadRun; $rz = $zBot + $r * $rH
                    $ptsUp.Add((SX $rd)); $ptsUp.Add((SY $rz))
                    $ptsUp.Add((SX $rd)); $ptsUp.Add((SY ($rz + $rH)))
                    $ptsUp.Add((SX ($rd + $treadRun))); $ptsUp.Add((SY ($rz + $rH)))
                }
                $stLay = if ($null -ne $cutFlight) { "A-SECT-CUT" } else { "A-STAIR" }
                Add-Poly $MS ($ptsUp.ToArray()) $stLay $false 0.03 | Out-Null
                # Concrete stair waist slab soffit (16cm structural thickness) + 95cm handrail
                Add-Line $MS (SX $sd1) (SY ($zBot - 0.16)) (SX $sd2) (SY ($midZ - 0.16)) $stLay | Out-Null
                Add-Line $MS (SX $sd1) (SY ($zBot + 0.95)) (SX $sd2) (SY ($midZ + 0.95)) "A-DOOR" | Out-Null
                # Mid-landing RC slab
                Add-HatchRect $MS (SX $sd2) (SY ($midZ - 0.18)) (SX $ecD2) (SY $midZ) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                Add-Rect      $MS (SX $sd2) (SY ($midZ - 0.18)) (SX $ecD2) (SY $midZ) "A-SECT-CUT" 0.03 | Out-Null

                # Upper return flight (in elevation beyond)
                $ptsDn = New-Object System.Collections.Generic.List[double]
                for ($r = 0; $r -lt ($nRisers - $halfR); $r++) {
                    $rd = $sd2 - $r * $treadRun; $rz = $midZ + $r * $rH
                    $ptsDn.Add((SX $rd)); $ptsDn.Add((SY $rz))
                    $ptsDn.Add((SX $rd)); $ptsDn.Add((SY ($rz + $rH)))
                    $ptsDn.Add((SX ($rd - $treadRun))); $ptsDn.Add((SY ($rz + $rH)))
                }
                Add-Poly $MS ($ptsDn.ToArray()) "A-SECT-BEYD" $false 0 0.6 | Out-Null
                Add-Line $MS (SX $sd2) (SY ($midZ + 0.95)) (SX $sd1) (SY ($zTop + 0.95)) "A-SECT-BEYD" | Out-Null
            } else {
                # TRUE TRANSVERSE VIEW (cut across landing looking at perpendicular stair flights beyond — NO fake diagonal stairs on flat landing!)
                $midZ = $zBot + $halfR * $rH
                Add-Line $MS (SX $ecD1) (SY $midZ) (SX $ecD2) (SY $midZ) "A-SECT-BEYD" | Out-Null
                Add-Line $MS (SX $ecD1) (SY ($midZ - 0.16)) (SX $ecD2) (SY ($midZ - 0.16)) "A-SECT-BEYD" | Out-Null
                foreach ($fItem in $stFlts) {
                    $fa = if ($cutAlongX) { [double]$fItem.x1 } else { [double]$fItem.y1 }
                    $fb = if ($cutAlongX) { [double]$fItem.x2 } else { [double]$fItem.y2 }
                    for ($r = 1; $r -lt $halfR; $r++) {
                        $rz = $zBot + $r * $rH
                        Add-Line $MS (SX $fa) (SY $rz) (SX $fb) (SY $rz) "A-SECT-BEYD" | Out-Null
                    }
                    Add-Line $MS (SX $fa) (SY ($zBot + 0.95)) (SX $fa) (SY ($midZ + 0.95)) "A-SECT-BEYD" | Out-Null
                    Add-Line $MS (SX $fb) (SY ($zBot + 0.95)) (SX $fb) (SY ($midZ + 0.95)) "A-SECT-BEYD" | Out-Null
                }
            }

            # Roof Stair Penthouse strictly aligned to cut stair enclosure on top floor!
            if ($isTop) {
                $pentZ = $zTop + 2.75; $pentRoofTop = $zTop + 2.95
                Add-HatchRect $MS (SX ($ecD1 - 0.20)) (SY $zTop) (SX $ecD1) (SY $pentZ) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                Add-Rect      $MS (SX ($ecD1 - 0.20)) (SY $zTop) (SX $ecD1) (SY $pentZ) "A-SECT-CUT" 0.04 | Out-Null
                Add-HatchRect $MS (SX $ecD2) (SY $zTop) (SX ($ecD2 + 0.20)) (SY $pentZ) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                Add-Rect      $MS (SX $ecD2) (SY $zTop) (SX ($ecD2 + 0.20)) (SY $pentZ) "A-SECT-CUT" 0.04 | Out-Null
                Add-HatchRect $MS (SX ($ecD1 - 0.35)) (SY $pentZ) (SX ($ecD2 + 0.35)) (SY $pentRoofTop) "SOLID" 1.0 0.0 "A-SECT-FILL" | Out-Null
                Add-Rect      $MS (SX ($ecD1 - 0.35)) (SY $pentZ) (SX ($ecD2 + 0.35)) (SY $pentRoofTop) "A-SECT-CUT" 0.04 | Out-Null
                # Roof access door on penthouse wall
                Add-Rect      $MS (SX ($ecD1 - 0.20)) (SY ($zTop + $slabT)) (SX $ecD1) (SY ($zTop + $slabT + 2.10)) "A-DOOR" 0.025 | Out-Null
                Add-Label     $MS (SX (($ecD1 + $ecD2) * 0.5)) (SY ($zTop + 1.50)) "ROOF STAIR\PPENTHOUSE" 0.17 ([Math]::Max(2.2, $ecD2 - $ecD1)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
                if ($pentRoofTop -gt $topLabelZ) { $topLabelZ = $pentRoofTop }
            }
        }

        # Room labels cleanly placed in UPPER WALL BAND (above 2.20m interior doors beyond, below drop ceiling!)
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
                        $txtW  = [Math]::Max(1.0, $spanD - 0.30)
                        $lblH  = [Math]::Max(0.13, [Math]::Min(0.20, $txtW / ([Math]::Max(8, $rmName.Length) * 0.55)))
                        $lblZ  = if ($isBase) { $zBot + $fH * 0.55 } else { [Math]::Min($zTop - $slabT - 0.48, $zBot + [Math]::Max(2.55, $fH * 0.72)) }
                        Add-Label $MS (SX $rmMid) (SY $lblZ) $rmName $lblH $txtW "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
                    }
                    break
                }
            }
        }
        $prevFloorSpans = $spans
    }

    # Rear Open Courtyard Paving + V6 Perimeter Yard Wall Beyond (H = 3.00m)!
    if ($frontBlockEnd -gt -9000.0 -and $whStart -lt 9000.0 -and ($whStart - $frontBlockEnd) -ge 3.0) {
        Add-Rect  $MS (SX $frontBlockEnd) (SY 0.0) (SX $whStart) (SY 0.16) "A-SITE-ROAD" | Out-Null
        Add-Line  $MS (SX $frontBlockEnd) (SY 3.16) (SX $whStart) (SY 3.16) "A-WALL-FENC" | Out-Null
        $cMid = ($frontBlockEnd + $whStart) * 0.5
        Add-Label $MS (SX $cMid) (SY 3.55) "PERIMETER YARD WALL BEYOND (H = 3.00m)" 0.18 ([Math]::Max(5.0, $whStart - $frontBlockEnd - 0.5)) "A-WALL-FENC" "ARCH_EN" 5 | Out-Null
        Add-Label $MS (SX $cMid) (SY 1.55) ("REAR COURTYARD & TRUCK K-TURN APRON\P({0:N2}m OPEN DEPTH)" -f ($whStart - $frontBlockEnd)) 0.21 ([Math]::Max(5.0, $whStart - $frontBlockEnd - 0.8)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    }

    # TRUE-CUT Underground Tanks: ONLY draw tanks within 5.5m of SectionX AND NEVER inside a Basement room!
    $minTankZ = -1.60
    if ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['tanks'] -and $null -ne $siteObj.tanks) {
        $drawnTankZones = New-Object System.Collections.ArrayList
        foreach ($tk in @($siteObj.tanks)) {
            $tr = Get-TankRect -Tank $tk
            if ($null -eq $tr) { continue }
            $tPerp1 = if ($cutAlongX) { $tr.y1 } else { $tr.x1 }
            $tPerp2 = if ($cutAlongX) { $tr.y2 } else { $tr.x2 }
            $perpDist = if ($SectionX -ge $tPerp1 -and $SectionX -le $tPerp2) { 0.0 } else { [Math]::Min([Math]::Abs($SectionX - $tPerp1), [Math]::Abs($SectionX - $tPerp2)) }
            # Skip tanks far away from section cut (strictly <= 3.0m so adjacent front-yard tanks don't double-project!)
            if ($perpDist -gt 3.0) { continue }
            $ta = if ($cutAlongX) { $tr.x1 } else { $tr.y1 }
            $tb = if ($cutAlongX) { $tr.x2 } else { $tr.y2 }
            # NEVER draw an underground tank overlapping a Basement floor room!
            $hitsBase = $false
            foreach ($bsp in $basementSpans) {
                if ($ta -lt ($bsp.b - 0.15) -and $tb -gt ($bsp.a + 0.15)) { $hitsBase = $true; break }
            }
            if ($hitsBase) { continue }

            $td = if ($null -ne $tk.PSObject.Properties['depth_m'] -and [double]$tk.depth_m -gt 0.2) { [double]$tk.depth_m } else { 1.80 }
            $tId = ([string]$tk.id).ToUpper()
            $tLay = if ($tId -match "FIRE") { "A-EGRESS" } elseif ($tId -match "SEP|BAY") { "A-ELEV-ROSH" } else { "A-GLAZ" }
            $overlapCnt = 0
            foreach ($dz in $drawnTankZones) { if ($ta -lt $dz.b -and $tb -gt $dz.a) { $overlapCnt++ } }
            $null = $drawnTankZones.Add([PSCustomObject]@{ a = $ta; b = $tb })
            $tankBot = -0.30 - $td
            if ($tankBot -lt $minTankZ) { $minTankZ = $tankBot }
            $ltSc = if ($perpDist -gt 0.1 -or $overlapCnt -gt 0) { 0.35 } else { 0.7 }
            Add-Rect  $MS (SX $ta) (SY $tankBot) (SX $tb) (SY -0.30) $tLay 0 $ltSc | Out-Null
            $lblZ = if ($overlapCnt -eq 0) { -0.30 - $td * 0.32 } else { $tankBot + 0.45 }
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
        if (($zb - $za) -ge 1.2) {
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

