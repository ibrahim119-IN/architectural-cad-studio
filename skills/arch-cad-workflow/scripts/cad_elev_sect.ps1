# V2 Elevation & Section Module (Unified Exact V2 Levels: ±0.00, +0.45, +4.95, +8.95, +10.45, +12.05)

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
    # DRAWING 3: WEST MAIN ELEVATION (UNIFIED V2 LEVELS: +0.45 / +4.95 / +8.95 / +10.45 / +12.05)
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

    # Datum Markers (Unified V2 Levels!)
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
    # DRAWING 4: LONGITUDINAL SECTION A-A (UNIFIED V2 LEVELS!)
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
