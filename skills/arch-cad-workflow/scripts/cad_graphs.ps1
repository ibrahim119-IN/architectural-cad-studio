# Column 3 (4 Native Vector Design Study Graphs) + Column 4:
# - Zoning Compliance & Area Schedule Table
# - FULL RULED ENGINEERING DOOR & WINDOW SCHEDULE TABLE (TAG | QTY | SIZE WxH | MATERIAL & HARDWARE | LOCATION)
# - TWO SCALED 1:10 / 1:20 ARCHITECTURAL CONSTRUCTION DETAILS (Interior Door Jamb Detail + SBC 601 Insulated Wall & Window Jamb Detail!)
# - Architectural Title Block

function Add-ArrowLine {
    param($MS, [double]$x1, [double]$y1, [double]$x2, [double]$y2, [string]$Layer = "A-GRAPH-BLU", [double]$HeadLen = 0.45, [double]$LtScale = 0)
    Add-Line $MS $x1 $y1 $x2 $y2 $Layer $LtScale | Out-Null
    $ang = [Math]::Atan2($y2 - $y1, $x2 - $x1)
    $a1 = $ang + 2.65; $a2 = $ang - 2.65
    Add-Line $MS $x2 $y2 ($x2 + $HeadLen * [Math]::Cos($a1)) ($y2 + $HeadLen * [Math]::Sin($a1)) $Layer | Out-Null
    Add-Line $MS $x2 $y2 ($x2 + $HeadLen * [Math]::Cos($a2)) ($y2 + $HeadLen * [Math]::Sin($a2)) $Layer | Out-Null
}

function Add-DonutSlice {
    param($MS, [double]$cx, [double]$cy, [double]$rIn, [double]$rOut, [double]$startDeg, [double]$endDeg, [string]$Layer = "A-GRAPH-BLU")
    $steps = [Math]::Max(8, [int]([Math]::Ceiling([Math]::Abs($endDeg - $startDeg) / 7.5)))
    $pts = New-Object System.Collections.Generic.List[double]
    for ($i = 0; $i -lt $steps; $i++) {
        $a1 = ($startDeg + ($endDeg - $startDeg) * ($i / $steps)) * [Math]::PI / 180.0
        $a2 = ($startDeg + ($endDeg - $startDeg) * (($i + 1) / $steps)) * [Math]::PI / 180.0
        $ix1 = $cx + $rIn  * [Math]::Cos($a1); $iy1 = $cy + $rIn  * [Math]::Sin($a1)
        $ox1 = $cx + $rOut * [Math]::Cos($a1); $oy1 = $cy + $rOut * [Math]::Sin($a1)
        $ox2 = $cx + $rOut * [Math]::Cos($a2); $oy2 = $cy + $rOut * [Math]::Sin($a2)
        $ix2 = $cx + $rIn  * [Math]::Cos($a2); $iy2 = $cy + $rIn  * [Math]::Sin($a2)
        Add-SolidQuad $MS $ix1 $iy1 $ox1 $oy1 $ox2 $oy2 $ix2 $iy2 $Layer | Out-Null
    }
    for ($i = 0; $i -le $steps; $i++) {
        $a = ($startDeg + ($endDeg - $startDeg) * ($i / $steps)) * [Math]::PI / 180.0
        $pts.Add($cx + $rOut * [Math]::Cos($a)); $pts.Add($cy + $rOut * [Math]::Sin($a))
    }
    for ($i = $steps; $i -ge 0; $i--) {
        $a = ($startDeg + ($endDeg - $startDeg) * ($i / $steps)) * [Math]::PI / 180.0
        $pts.Add($cx + $rIn * [Math]::Cos($a)); $pts.Add($cy + $rIn * [Math]::Sin($a))
    }
    Add-Poly $MS ($pts.ToArray()) "A-TITLE" $true 0.03 | Out-Null
}

function Draw-V4ConstructionDetails {
    param($MS, [double]$sx1, [double]$sx2, [double]$yBot, [double]$yTop)
    $sMid = ($sx1 + $sx2) * 0.5
    Add-Rect $MS $sx1 $yBot $sx2 $yTop "A-TITLE" 0.04 | Out-Null
    Add-HatchRect $MS $sx1 ($yTop - 1.35) $sx2 $yTop "SOLID" 1.0 0.0 "A-WALL-PATT" | Out-Null
    Add-Line $MS $sx1 ($yTop - 1.35) $sx2 ($yTop - 1.35) "A-TITLE" | Out-Null
    Add-Label $MS $sMid ($yTop - 0.68) "TYPICAL ARCHITECTURAL CONSTRUCTION DETAILS (NTS / 1:10)" 0.31 23.6 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    # Center vertical separator between Detail 01 (left) and Detail 02 (right)
    Add-Line $MS $sMid $yBot $sMid ($yTop - 1.35) "A-TITLE-SUB" | Out-Null

    # --------------------------------------------------------------------------
    # DETAIL 01 (Left): TYP. INTERIOR DOOR JAMB & 4.5cm LEAF DETAIL (SCALE 1:10)
    # Box: X = [sx1+0.4 .. sMid-0.4], Y = [yBot+0.4 .. yTop-1.6]
    # --------------------------------------------------------------------------
    $d1x = $sx1 + 6.10; $d1y = ($yBot + $yTop - 1.35) * 0.5 + 0.15
    Add-Label $MS $d1x ($yTop - 1.95) "DETAIL 01: INTERIOR DOOR JAMB (15cm WALL)" 0.24 11.4 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    # Scaled 15cm masonry block wall (left side, drawn 10x -> 1.50m visual height = 15cm!)
    $wy1 = $d1y - 0.90; $wy2 = $d1y + 0.90
    Add-HatchRect $MS ($sx1 + 0.80) $wy1 ($sx1 + 4.80) $wy2 "SOLID" 1.0 0.0 "A-WALL-PATT" | Out-Null
    Add-Rect      $MS ($sx1 + 0.80) $wy1 ($sx1 + 4.80) $wy2 "A-WALL" 0.03 | Out-Null
    # 2cm Plaster coats top & bottom
    Add-Rect $MS ($sx1 + 0.80) ($wy2) ($sx1 + 4.80) ($wy2 + 0.22) "A-FURN" | Out-Null
    Add-Rect $MS ($sx1 + 0.80) ($wy1 - 0.22) ($sx1 + 4.80) $wy1 "A-FURN" | Out-Null
    # 5x15cm Solid Wood / Steel Rabbeted Jamb Frame + Architrave Trim (برواز حلق)
    Add-HatchRect $MS ($sx1 + 4.80) ($wy1 - 0.22) ($sx1 + 5.75) ($wy2 + 0.22) "SOLID" 1.0 0.0 "A-GRAPH-ORG" | Out-Null
    Add-Poly $MS @(($sx1+4.80),($wy1-0.22), ($sx1+5.75),($wy1-0.22), ($sx1+5.75),($d1y+0.15), ($sx1+6.15),($d1y+0.15), ($sx1+6.15),($wy2+0.22), ($sx1+4.80),($wy2+0.22)) "A-DOOR" $true 0.04 | Out-Null
    # Casing trim (architrave 7cm)
    Add-Rect $MS ($sx1 + 4.10) ($wy2 + 0.22) ($sx1 + 6.15) ($wy2 + 0.45) "A-DOOR" | Out-Null
    Add-Rect $MS ($sx1 + 4.10) ($wy1 - 0.45) ($sx1 + 6.15) ($wy1 - 0.22) "A-DOOR" | Out-Null
    # 4.5cm Solid-Core Flush Door Leaf seated cleanly in rabbet + Hinge circle
    Add-HatchRect $MS ($sx1 + 5.78) ($wy1 - 0.15) ($sx1 + 10.60) ($d1y + 0.10) "SOLID" 1.0 0.0 "A-GRAPH-BLU" | Out-Null
    Add-Rect      $MS ($sx1 + 5.78) ($wy1 - 0.15) ($sx1 + 10.60) ($d1y + 0.10) "A-DOOR" 0.04 | Out-Null
    Add-Circle    $MS ($sx1 + 5.75) ($wy1 - 0.28) 0.14 "A-SITE-BNDY" | Out-Null # Butt hinge pin
    # Callouts for Detail 01
    Add-Label $MS ($sx1 + 2.80) $d1y "15cm BLOCK\P+2cm PLASTER" 0.20 3.6 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS ($sx1 + 8.30) ($d1y - 0.48) "4.5cm SOLID LEAF" 0.20 4.4 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS $d1x ($yBot + 0.95) "• 5x15cm RABBETED FRAME + 7cm ARCHITRAVE TRIM\P• 4.5cm SOLID-CORE LEAF + ACOUSTIC GASKET & HINGE" 0.19 11.4 "A-ANNO-TEXT" "ARCH_EN" 5 | Out-Null

    # --------------------------------------------------------------------------
    # DETAIL 02 (Right): 25cm INSULATED WALL & LOW-E WINDOW JAMB (SBC 601)
    # Box: X = [sMid+0.4 .. sx2-0.4]
    # --------------------------------------------------------------------------
    $d2x = $sMid + 6.10
    Add-Label $MS $d2x ($yTop - 1.95) "DETAIL 02: 25cm INSULATED WALL & WINDOW (SBC 601)" 0.23 11.6 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    $ey1 = $d1y - 1.15; $ey2 = $d1y + 1.15 # Total 25cm wall (10cm outer + 5cm XPS + 10cm inner)
    # Outer 10cm block + 5cm XPS thermal insulation (green) + Inner 10cm block
    Add-HatchRect $MS ($sMid + 0.70) ($d1y + 0.25) ($sMid + 5.40) $ey2 "SOLID" 1.0 0.0 "A-WALL-PATT" | Out-Null
    Add-Rect      $MS ($sMid + 0.70) ($d1y + 0.25) ($sMid + 5.40) $ey2 "A-WALL" 0.03 | Out-Null
    Add-HatchRect $MS ($sMid + 0.70) ($d1y - 0.25) ($sMid + 5.40) ($d1y + 0.25) "SOLID" 1.0 0.0 "A-GRAPH-GRN" | Out-Null
    Add-Rect      $MS ($sMid + 0.70) ($d1y - 0.25) ($sMid + 5.40) ($d1y + 0.25) "A-STAIR" | Out-Null
    Add-HatchRect $MS ($sMid + 0.70) $ey1 ($sMid + 5.40) ($d1y - 0.25) "SOLID" 1.0 0.0 "A-WALL-PATT" | Out-Null
    Add-Rect      $MS ($sMid + 0.70) $ey1 ($sMid + 5.40) ($d1y - 0.25) "A-WALL" 0.03 | Out-Null
    # Thermal-Break Aluminum Window Jamb (6x10cm) + 24mm Double Low-E Glazing (6+12+6)
    Add-HatchRect $MS ($sMid + 5.45) ($d1y - 0.55) ($sMid + 6.45) ($d1y + 0.55) "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS ($sMid + 5.45) ($d1y - 0.55) ($sMid + 6.45) ($d1y + 0.55) "A-GLAZ" 0.04 | Out-Null
    # Double Low-E Glass Panes (6mm + 12mm argon airgap + 6mm)
    Add-HatchRect $MS ($sMid + 6.45) ($d1y + 0.14) ($sMid + 11.20) ($d1y + 0.28) "SOLID" 1.0 0.0 "A-GRAPH-BLU" | Out-Null
    Add-Rect      $MS ($sMid + 6.45) ($d1y + 0.14) ($sMid + 11.20) ($d1y + 0.28) "A-GLAZ" | Out-Null
    Add-HatchRect $MS ($sMid + 6.45) ($d1y - 0.28) ($sMid + 11.20) ($d1y - 0.14) "SOLID" 1.0 0.0 "A-GRAPH-BLU" | Out-Null
    Add-Rect      $MS ($sMid + 6.45) ($d1y - 0.28) ($sMid + 11.20) ($d1y - 0.14) "A-GLAZ" | Out-Null
    Add-Label $MS ($sMid + 3.05) $d1y "5cm XPS INSUL." 0.18 4.2 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS ($sMid + 8.85) ($d1y + 0.65) "24mm LOW-E DGU" 0.19 4.4 "A-GLAZ" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS $d2x ($yBot + 0.95) "• 25cm INSULATED BLOCK (10+5 XPS+10 | U<=0.34 SBC 601)\P• THERMAL-BREAK ALUM. FRAME + 24mm DOUBLE LOW-E GLASS" 0.19 11.6 "A-ANNO-TEXT" "ARCH_EN" 5 | Out-Null
}

function Draw-V4GraphsAndSidebar {
    param($MS, [string]$Mode = "ARCH")
    $isFurn = ($Mode -eq "FURNISHED")

    # 1. EXPANDED 4-COLUMN ISO A1 ARCHITECTURAL SHEET BORDER
    $bx1 = -7.80; $by1 = -27.20; $bx2 = 119.20; $by2 = 46.80
    Add-Rect $MS $bx1 $by1 $bx2 $by2 "A-TITLE" 0.14 | Out-Null
    Add-Rect $MS ($bx1 + 1.00) ($by1 + 1.00) ($bx2 - 1.00) ($by2 - 1.00) "A-TITLE" 0.06 | Out-Null
    Add-Line $MS 30.20 -7.60 30.20 ($by2 - 1.00) "A-TITLE-SUB" | Out-Null
    Add-Line $MS 65.50 ($by1 + 1.00) 65.50 ($by2 - 1.00) "A-TITLE" | Out-Null
    Add-Line $MS 91.50 ($by1 + 1.00) 91.50 ($by2 - 1.00) "A-TITLE" | Out-Null
    Add-Line $MS ($bx1 + 1.00) -7.60 65.50 -7.60 "A-TITLE-SUB" | Out-Null
    Add-Line $MS 30.20 24.40 65.50 24.40 "A-TITLE-SUB" | Out-Null
    Add-Line $MS 45.80 ($by1 + 1.00) 45.80 -7.60 "A-TITLE-SUB" | Out-Null

    # 2. TRUE NORTH ARROW (146.6 DEG) & BALADY SURVEY COORDINATES
    $nx = 55.65; $ny = -11.50; $nr = 2.00
    Add-Circle $MS $nx $ny $nr "A-TITLE" | Out-Null
    Add-Circle $MS $nx $ny ($nr * 0.86) "A-TITLE-SUB" | Out-Null
    $angRad = 146.6 * [Math]::PI / 180.0; $perpRad = $angRad + [Math]::PI / 2.0
    $tipX = $nx + ($nr*1.15)*[Math]::Cos($angRad); $tipY = $ny + ($nr*1.15)*[Math]::Sin($angRad)
    $tailX = $nx - ($nr*0.90)*[Math]::Cos($angRad); $tailY = $ny - ($nr*0.90)*[Math]::Sin($angRad)
    $sideLX = $nx + ($nr*0.36)*[Math]::Cos($perpRad); $sideLY = $ny + ($nr*0.36)*[Math]::Sin($perpRad)
    $sideRX = $nx - ($nr*0.36)*[Math]::Cos($perpRad); $sideRY = $ny - ($nr*0.36)*[Math]::Sin($perpRad)
    Add-Poly $MS @($tipX, $tipY, $sideLX, $sideLY, $nx, $ny) "A-TITLE" $true 0.05 | Out-Null
    Add-Poly $MS @($tipX, $tipY, $sideRX, $sideRY, $nx, $ny) "A-TITLE" $true 0.02 | Out-Null
    Add-Line $MS $tailX $tailY $tipX $tipY "A-TITLE" | Out-Null
    Add-Line $MS ($nx+($nr*0.9)*[Math]::Cos($perpRad)) ($ny+($nr*0.9)*[Math]::Sin($perpRad)) ($nx-($nr*0.9)*[Math]::Cos($perpRad)) ($ny-($nr*0.9)*[Math]::Sin($perpRad)) "A-TITLE-SUB" | Out-Null
    Add-Label $MS ($nx+($nr*1.48)*[Math]::Cos($angRad)) ($ny+($nr*1.48)*[Math]::Sin($angRad)) "N" 0.65 1.2 "A-SITE-BNDY" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS $nx ($ny - 2.65) "TRUE NORTH (AZIMUTH FROM BALADY WGS84)" 0.24 16.5 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    $cx1 = 46.80; $cx2 = 64.50; $cyTop = -15.00
    Add-Rect $MS $cx1 -25.10 $cx2 $cyTop "A-TITLE" 0.04 | Out-Null
    Add-HatchRect $MS $cx1 ($cyTop - 1.15) $cx2 $cyTop "SOLID" 1.0 0.0 "A-WALL-PATT" | Out-Null
    Add-Line $MS $cx1 ($cyTop - 1.15) $cx2 ($cyTop - 1.15) "A-TITLE" | Out-Null
    Add-Label $MS (($cx1+$cx2)/2.0) ($cyTop - 0.58) "OFFICIAL SITE SURVEY REPORT (REPLACE WITH PROJECT ID)" 0.25 17.0 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    $coordRows = @(
        @("PT ID",   "NORTHING (WGS84)", "EASTING (WGS84)"),
        @("PT-01",   "XX.XXXXXXXX N",    "XX.XXXXXXXX E"),
        @("PT-02",   "XX.XXXXXXXX N",    "XX.XXXXXXXX E"),
        @("PT-03",   "XX.XXXXXXXX N",    "XX.XXXXXXXX E"),
        @("PT-04",   "XX.XXXXXXXX N",    "XX.XXXXXXXX E")
    )
    $ry = $cyTop - 1.15
    for ($i = 0; $i -lt $coordRows.Count; $i++) {
        $yBot = $ry - 1.00
        Add-Line $MS $cx1 $yBot $cx2 $yBot "A-TITLE-SUB" | Out-Null
        $sty = if ($i -eq 0) { "ARCH_BOLD" } else { "ARCH_EN" }
        Add-Label $MS ($cx1+2.30)  (($ry+$yBot)/2.0) $coordRows[$i][0] 0.22 4.2 "A-ANNO-TEXT" $sty 5 | Out-Null
        Add-Label $MS ($cx1+8.30)  (($ry+$yBot)/2.0) $coordRows[$i][1] 0.22 6.8 "A-ANNO-TEXT" $sty 5 | Out-Null
        Add-Label $MS ($cx1+14.60) (($ry+$yBot)/2.0) $coordRows[$i][2] 0.22 6.4 "A-ANNO-TEXT" $sty 5 | Out-Null
        $ry = $yBot
    }
    Add-Line $MS ($cx1+4.70)  ($cyTop-1.15) ($cx1+4.70)  $ry "A-TITLE-SUB" | Out-Null
    Add-Line $MS ($cx1+11.60) ($cyTop-1.15) ($cx1+11.60) $ry "A-TITLE-SUB" | Out-Null
    $bTxt = "BOUNDARIES & SETBACKS (PER OFFICIAL DEED & SURVEY):\P" +
            "• NORTH: Adjacent Plot | L=40.00m | Setback: 0.00m\P" +
            "• SOUTH: Adjacent Plot | L=40.00m | Setback: 0.00m\P" +
            "• EAST:  Adjacent Plot | L=22.79m | Setback: 0.00m\P" +
            "• WEST:  40m Street | L=22.79m | Setback: 6.00m | Proj: 1.25m"
    Add-Label $MS ($cx1+0.40) ($ry-0.35) $bTxt 0.22 16.9 "A-ANNO-TEXT" "ARCH_EN" 1 | Out-Null

    # 3. COLUMN 3: 05. ARCHITECTURAL DESIGN STUDY & ANALYSIS GRAPHS (X = 66.4..90.6)
    $gx1 = 66.40; $gx2 = 90.60; $gMid = ($gx1 + $gx2) / 2.0
    Add-HatchRect $MS $gx1 42.80 $gx2 44.80 "SOLID" 1.0 0.0 "A-WALL-PATT" | Out-Null
    Add-Rect $MS $gx1 42.80 $gx2 44.80 "A-TITLE" 0.05 | Out-Null
    Add-Label $MS $gMid 43.80 "05. ARCHITECTURAL DESIGN STUDY & ANALYSIS GRAPHS" 0.42 23.8 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    # GRAPH A: FUNCTIONAL ZONING & CIRCULATION BUBBLE DIAGRAM
    Add-Rect $MS $gx1 25.00 $gx2 42.10 "A-TITLE" 0.04 | Out-Null
    Add-Line $MS $gx1 40.75 $gx2 40.75 "A-TITLE-SUB" | Out-Null
    Add-Label $MS $gMid 41.42 "A. FUNCTIONAL ZONING, CIRCULATION & WET-STACK DIAGRAM" 0.30 23.6 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-HatchRect $MS ($gx1+0.8) 25.75 ($gx2-0.8) 26.95 "SOLID" 1.0 0.0 "A-GRAPH-GRY" | Out-Null
    Add-Rect $MS ($gx1+0.8) 25.75 ($gx2-0.8) 26.95 "A-TITLE" 0.03 | Out-Null
    Add-Label $MS $gMid 26.35 "40.00m WEST COMMERCIAL STREET (3 SEPARATED ACCESS STREAMS)" 0.23 22.0 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    $lx = 70.60; $mx = 78.50; $rx = 86.40
    Add-HatchRect $MS ($lx-3.3) 28.10 ($lx+3.3) 30.10 "SOLID" 1.0 0.0 "A-GRAPH-BLU" | Out-Null
    Add-Rect $MS ($lx-3.3) 28.10 ($lx+3.3) 30.10 "A-TITLE" 0.03 | Out-Null
    Add-Label $MS $lx 29.10 "FRONT PARKING\P5 STD + 1 ADA (6m)" 0.21 6.2 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Circle $MS $lx 33.40 2.15 "A-GLAZ" | Out-Null
    Add-Label $MS $lx 33.40 "3 RETAIL\PSHOPS (GF)\P172.8 m2" 0.22 3.8 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-ArrowLine $MS $lx 26.95 $lx 28.10 "A-GLAZ" 0.40; Add-ArrowLine $MS $lx 30.10 $lx 31.25 "A-GLAZ" 0.40

    Add-HatchRect $MS ($mx-3.1) 28.10 ($mx+3.1) 30.10 "SOLID" 1.0 0.0 "A-GRAPH-GRN" | Out-Null
    Add-Rect $MS ($mx-3.1) 28.10 ($mx+3.1) 30.10 "A-TITLE" 0.03 | Out-Null
    Add-Label $MS $mx 29.10 "OFFICE LOBBY\PADA RAMP + ELEV" 0.20 6.0 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Circle $MS $mx 33.40 1.85 "A-STAIR" | Out-Null
    Add-Label $MS $mx 33.40 "1-HR STAIR\P& ELEV\PCORE" 0.20 3.3 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-HatchRect $MS ($mx-6.2) 37.30 ($mx+3.6) 40.00 "SOLID" 1.0 0.0 "A-GRAPH-GRN" | Out-Null
    Add-Rect $MS ($mx-6.2) 37.30 ($mx+3.6) 40.00 "A-TITLE" 0.04 | Out-Null
    Add-Label $MS ($mx-1.3) 38.65 "FIRST FLOOR COMPANY OFFICE HQ (238.5 m2)\PCEO | BOARDROOM | ENG | FINANCE | ADA WC" 0.22 9.4 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-ArrowLine $MS $mx 26.95 $mx 28.10 "A-STAIR" 0.40; Add-ArrowLine $MS $mx 30.10 $mx 31.55 "A-STAIR" 0.40; Add-ArrowLine $MS $mx 35.25 $mx 37.30 "A-STAIR" 0.40
    Add-Line $MS $lx 35.55 $lx 37.30 "A-SITE-SETB" 0.7 | Out-Null
    Add-Label $MS ($lx - 0.1) 36.45 "GRID & WET STACK\PALIGNED" 0.17 5.2 "A-SITE-SETB" "ARCH_BOLD" 5 | Out-Null

    Add-HatchRect $MS ($rx-3.3) 28.10 ($rx+3.3) 30.10 "SOLID" 1.0 0.0 "A-GRAPH-ORG" | Out-Null
    Add-Rect $MS ($rx-3.3) 28.10 ($rx+3.3) 30.10 "A-TITLE" 0.03 | Out-Null
    Add-Label $MS $rx 29.10 "SIDE GATE (4.54m)\POPEN TO SKY" 0.20 6.2 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Circle $MS $rx 33.40 2.05 "A-ELEV-SIGN" | Out-Null
    Add-Label $MS $rx 33.40 "REAR YARD\P285.4 m2\P5 STAFF BAYS" 0.20 3.8 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-HatchRect $MS ($rx-3.5) 37.30 ($rx+3.5) 40.00 "SOLID" 1.0 0.0 "A-GRAPH-ORG" | Out-Null
    Add-Rect $MS ($rx-3.5) 37.30 ($rx+3.5) 40.00 "A-TITLE" 0.04 | Out-Null
    Add-Label $MS $rx 38.65 "REAR WAREHOUSE\P273.5 m2 (H=6.0m)\P2 SHUTTERS + 2 EXITS" 0.20 6.8 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-ArrowLine $MS $rx 26.95 $rx 28.10 "A-ELEV-SIGN" 0.40; Add-ArrowLine $MS $rx 30.10 $rx 31.35 "A-ELEV-SIGN" 0.40; Add-ArrowLine $MS $rx 35.45 $rx 37.30 "A-ELEV-SIGN" 0.40
    Add-ArrowLine $MS ($mx+1.85) 33.40 ($rx-2.05) 33.40 "A-SITE-ARROW" 0.35 0.6
    Add-Label $MS (($mx+$rx)/2.0) 32.55 "STAFF\PLINK" 0.17 2.8 "A-SITE-ARROW" "ARCH_BOLD" 5 | Out-Null

    # GRAPH B: ZONING COVERAGE & SAUDI CODE COMPLIANCE BAR CHART
    Add-Rect $MS $gx1 9.50 $gx2 24.20 "A-TITLE" 0.04 | Out-Null
    Add-Line $MS $gx1 22.85 $gx2 22.85 "A-TITLE-SUB" | Out-Null
    Add-Label $MS $gMid 23.52 "B. ZONING COVERAGE & SAUDI CODE COMPLIANCE BENCHMARK" 0.29 23.6 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    $barX0 = 75.40; $barW = 13.80
    foreach ($pct in @(0, 25, 50, 75, 100)) {
        $px = $barX0 + $barW * ($pct / 100.0)
        Add-Line $MS $px 11.10 $px 22.30 "A-GRAPH-GRY" | Out-Null
        Add-Label $MS $px 10.45 "$pct%" 0.20 1.6 "A-TITLE-SUB" "ARCH_EN" 5 | Out-Null
    }
    Add-Line $MS $barX0 11.10 $barX0 22.30 "A-TITLE" | Out-Null
    $bars = @(
        @{ Lbl="GF BUA Coverage";     Val=53.70; Max=60.0;  Txt="53.7% (MAX 60% OK)"; Lay="A-GRAPH-BLU" },
        @{ Lbl="FF BUA Coverage";     Val=26.16; Max=70.0;  Txt="26.2% (MAX 70% OK)"; Lay="A-GRAPH-GRN" },
        @{ Lbl="Open Yard & Drive";   Val=31.31; Max=0.0;   Txt="31.3% (285.4 m2)";   Lay="A-GRAPH-ORG" },
        @{ Lbl="Front 6m Setback";    Val=15.00; Max=0.0;   Txt="15.0% (136.7 m2)";   Lay="A-GRAPH-PUR" },
        @{ Lbl="FF Egress (17.5/23m)";Val=76.10; Max=100.0; Txt="17.5m <= 23m OK";    Lay="A-GRAPH-GRN" }
    )
    $by = 21.15
    foreach ($b in $bars) {
        $bw = $barW * ($b.Val / 100.0)
        Add-Rect $MS $barX0 ($by-0.55) ($barX0+$barW) ($by+0.55) "A-GRAPH-GRY" | Out-Null
        Add-HatchRect $MS $barX0 ($by-0.52) ($barX0+$bw) ($by+0.52) "SOLID" 1.0 0.0 $b.Lay | Out-Null
        Add-Rect $MS $barX0 ($by-0.52) ($barX0+$bw) ($by+0.52) "A-TITLE" 0.02 | Out-Null
        if ($b.Max -gt 0) { $mxLim = $barX0 + $barW * ($b.Max / 100.0); Add-Line $MS $mxLim ($by-0.85) $mxLim ($by+0.85) "A-GRAPH-RED" 0.5 | Out-Null }
        Add-Label $MS ($barX0-0.45) $by $b.Lbl 0.22 8.2 "A-ANNO-TEXT" "ARCH_BOLD" 6 | Out-Null
        $lblX = if ($b.Val -lt 58) { $barX0 + $bw + 0.35 } else { $barX0 + 0.35 }
        Add-Label $MS $lblX $by $b.Txt 0.20 6.5 "A-ANNO-TEXT" "ARCH_BOLD" 4 | Out-Null
        $by -= 2.15
    }
    Add-Label $MS $gMid 9.88 "RED DASHED MARKERS = SAUDI BUILDING CODE / MUNICIPALITY MAX LIMITS" 0.18 23.0 "A-SITE-BNDY" "ARCH_EN" 5 | Out-Null

    # GRAPH C: BUILT-UP AREA DONUT CHART (727.98 m2)
    Add-Rect $MS $gx1 -7.60 $gx2 8.70 "A-TITLE" 0.04 | Out-Null
    Add-Line $MS $gx1 7.35 $gx2 7.35 "A-TITLE-SUB" | Out-Null
    Add-Label $MS $gMid 8.02 "C. BUILT-UP AREA (BUA) PROGRAM DISTRIBUTION (727.98 m2)" 0.29 23.6 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    $dcx = 72.30; $dcy = -0.15; $rOut = 4.95; $rIn = 2.55
    Add-DonutSlice $MS $dcx $dcy $rIn $rOut  -45.2   90.0 "A-GRAPH-ORG"
    Add-DonutSlice $MS $dcx $dcy $rIn $rOut -163.1  -45.2 "A-GRAPH-GRN"
    Add-DonutSlice $MS $dcx $dcy $rIn $rOut -248.6 -163.1 "A-GRAPH-BLU"
    Add-DonutSlice $MS $dcx $dcy $rIn $rOut -270.0 -248.6 "A-GRAPH-PUR"
    Add-Label $MS $dcx ($dcy + 0.45) "727.98 m2" 0.42 4.6 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS $dcx ($dcy - 0.45) "TOTAL BUA\P(FAR 0.80)" 0.22 4.6 "A-AREA-IDEN" "ARCH_EN" 5 | Out-Null
    $legItems = @(
        @{ Lay="A-GRAPH-ORG"; Name="REAR WAREHOUSE (GF)";      Val="273.48 m2  |  37.6%" },
        @{ Lay="A-GRAPH-GRN"; Name="COMPANY OFFICE HQ (FF)";   Val="238.50 m2  |  32.8%" },
        @{ Lay="A-GRAPH-BLU"; Name="3 COMMERCIAL SHOPS (GF)";  Val="172.80 m2  |  23.7%" },
        @{ Lay="A-GRAPH-PUR"; Name="LOBBY, STAIR & ELEV CORE"; Val="43.20 m2   |  5.9%"  }
    )
    $ly = 4.65
    foreach ($li in $legItems) {
        Add-HatchRect $MS 78.80 ($ly-0.55) 79.90 ($ly+0.55) "SOLID" 1.0 0.0 $li.Lay | Out-Null
        Add-Rect      $MS 78.80 ($ly-0.55) 79.90 ($ly+0.55) "A-TITLE" 0.02 | Out-Null
        Add-Label $MS 80.35 ($ly+0.25) $li.Name 0.23 9.6 "A-ANNO-TEXT" "ARCH_BOLD" 4 | Out-Null
        Add-Label $MS 80.35 ($ly-0.35) $li.Val  0.22 9.6 "A-AREA-IDEN" "ARCH_EN"   4 | Out-Null
        $ly -= 3.10
    }

    # GRAPH D: AL-MADINAH PALETTE & PARKING CAPACITY MATRIX
    Add-Rect $MS $gx1 -25.20 $gx2 -8.40 "A-TITLE" 0.04 | Out-Null
    Add-Line $MS $gx1 -9.75 $gx2 -9.75 "A-TITLE-SUB" | Out-Null
    Add-Label $MS $gMid -9.08 "D. AL-MADINAH FACADE PALETTE & PARKING CAPACITY STUDY" 0.29 23.6 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS ($gx1+0.60) -10.55 "AL-MADINAH FACADE COLOR RATIO (GUIDELINE: >=80% PRIMARY LIGHT, <=20% ACCENT):" 0.21 23.0 "A-ANNO-TEXT" "ARCH_BOLD" 4 | Out-Null
    $px0 = 67.20; $pw = 22.60; $py1 = -13.60; $py2 = -11.40; $w1 = $pw*0.82; $w2 = $pw*0.12; $w3 = $pw*0.06
    Add-HatchRect $MS $px0 $py1 ($px0+$w1) $py2 "SOLID" 1.0 0.0 "A-GRAPH-GRY" | Out-Null; Add-Rect $MS $px0 $py1 ($px0+$w1) $py2 "A-TITLE" 0.03 | Out-Null
    Add-HatchRect $MS ($px0+$w1) $py1 ($px0+$w1+$w2) $py2 "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null; Add-Rect $MS ($px0+$w1) $py1 ($px0+$w1+$w2) $py2 "A-TITLE" 0.03 | Out-Null
    Add-HatchRect $MS ($px0+$w1+$w2) $py1 ($px0+$pw) $py2 "SOLID" 1.0 0.0 "A-GRAPH-ORG" | Out-Null; Add-Rect $MS ($px0+$w1+$w2) $py1 ($px0+$pw) $py2 "A-TITLE" 0.03 | Out-Null
    Add-Line $MS ($px0+$pw*0.80) ($py1-0.45) ($px0+$pw*0.80) ($py2+0.35) "A-GRAPH-RED" 0.5 | Out-Null
    Add-Label $MS ($px0+$w1/2.0) (($py1+$py2)/2.0) "82% WARM IVORY / CREAM STUCCO (>=80% PASS)" 0.24 17.0 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS ($px0+$w1+$w2/2.0) ($py1-0.65) "12% BASALT" 0.18 2.8 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS ($px0+$w1+$w2+$w3/2.0) ($py1-0.65) "6% ROSH." 0.17 2.2 "A-ELEV-ROSH" "ARCH_BOLD" 5 | Out-Null

    Add-Line $MS $gx1 -15.40 $gx2 -15.40 "A-TITLE-SUB" | Out-Null
    Add-Label $MS ($gx1+0.60) -16.25 "PARKING SUPPLY VS. MUNICIPALITY DEMAND BENCHMARKS:" 0.22 23.0 "A-ANNO-TEXT" "ARCH_BOLD" 4 | Out-Null
    $pkX0 = 75.40; $pkW = 13.80; $pky = -18.10
    foreach ($pb in @(
        @{ Lbl="Provided (Cars)";         Val=11.0; Txt="11 CARS (6 FRONT + 5 YARD) + 2 TRUCKS"; Lay="A-GRAPH-GRN" },
        @{ Lbl="Std Rate (1/50 m2)";      Val=10.5; Txt="10-11 CARS REQUIRED  ->  MEETS STD";    Lay="A-GRAPH-BLU" },
        @{ Lbl="Strict Office (1/25 m2)"; Val=16.0; Txt="15-16 CARS -> VERIFY ON BALADY";        Lay="A-GRAPH-ORG" }
    )) {
        $bw = $pkW * ($pb.Val / 18.0)
        Add-Rect $MS $pkX0 ($pky-0.55) ($pkX0+$pkW) ($pky+0.55) "A-GRAPH-GRY" | Out-Null
        Add-HatchRect $MS $pkX0 ($pky-0.52) ($pkX0+$bw) ($pky+0.52) "SOLID" 1.0 0.0 $pb.Lay | Out-Null
        Add-Rect $MS $pkX0 ($pky-0.52) ($pkX0+$bw) ($pky+0.52) "A-TITLE" 0.02 | Out-Null
        Add-Label $MS ($pkX0-0.45) $pky $pb.Lbl 0.21 8.2 "A-ANNO-TEXT" "ARCH_BOLD" 6 | Out-Null
        Add-Label $MS ($pkX0+0.30) ($pky-0.92) $pb.Txt 0.18 13.5 "A-ANNO-TEXT" "ARCH_EN" 4 | Out-Null
        $pky -= 2.55
    }

    # ==========================================================================
    # 4. COLUMN 4: ZONING SCHEDULE + FULL RULED DOOR/WINDOW SCHEDULE + 1:10 DETAILS + TITLE BLOCK
    # ==========================================================================
    $sx1 = 92.60; $sx2 = 117.20; $sMid = ($sx1 + $sx2) / 2.0

    # A. ZONING COMPLIANCE & AREA SCHEDULE (COMPACT TOP: Y = 31.40..44.80)
    $tyTop = 44.80; $rowH = 1.18
    $areaRows = @(
        @("USE ZONE / COMPONENT",        "AREA (m2)", "% PLOT",  "CODE STATUS"),
        @("Site Plot (Sample Ref.)",     "911.60",    "100.0%",  "Per Official Deed"),
        @("GF: 3 Shops + Office Core",   "216.00",    "23.70%",  "~48m2/shop + Core"),
        @("GF: Rear Warehouse (H=6.0m)", "273.48",    "30.00%",  "232m2 Clear Span"),
        @("TOTAL GROUND FLOOR BUA",      "489.48",    "53.70%",  "OK (<= 60% MAX)"),
        @("FF: Company Office HQ (+1.25)","238.50",   "26.16%",  "OK (<= 70% + ADA)"),
        @("TOTAL BUILDING BUA (GF+FF)",  "727.98",    "FAR 0.80","Permit Submission"),
        @("Open Yard + Drive / Setback", "422.12",    "46.30%",  "4.54m Gate | 6m Stbk"),
        @("Parking & Loading Provided",  "11 Cars",   "1 ADA",   "+ 2 Truck Bays")
    )
    $tH = 1.40 + ($areaRows.Count * $rowH); $tyBot = $tyTop - $tH
    Add-Rect $MS $sx1 $tyBot $sx2 $tyTop "A-TITLE" 0.05 | Out-Null
    Add-HatchRect $MS $sx1 ($tyTop - 1.40) $sx2 $tyTop "SOLID" 1.0 0.0 "A-WALL-PATT" | Out-Null
    Add-Line $MS $sx1 ($tyTop - 1.40) $sx2 ($tyTop - 1.40) "A-TITLE" | Out-Null
    Add-Label $MS $sMid ($tyTop - 0.70) "ZONING COMPLIANCE & AREA SCHEDULE" 0.36 23.6 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    $c1 = $sx1 + 11.20; $c2 = $sx1 + 15.00; $c3 = $sx1 + 18.60
    Add-Line $MS $c1 ($tyTop-1.40) $c1 $tyBot "A-TITLE-SUB" | Out-Null
    Add-Line $MS $c2 ($tyTop-1.40) $c2 $tyBot "A-TITLE-SUB" | Out-Null
    Add-Line $MS $c3 ($tyTop-1.40) $c3 $tyBot "A-TITLE-SUB" | Out-Null
    $curY = $tyTop - 1.40
    for ($i = 0; $i -lt $areaRows.Count; $i++) {
        $nextY = $curY - $rowH
        $isBold = ($i -eq 0 -or $i -eq 4 -or $i -eq 6)
        if ($i -eq 4 -or $i -eq 6) { Add-HatchRect $MS $sx1 $nextY $sx2 $curY "SOLID" 1.0 0.0 "A-WALL-PATT" | Out-Null }
        Add-Line $MS $sx1 $nextY $sx2 $nextY "A-TITLE-SUB" | Out-Null
        $sty = if ($isBold) { "ARCH_BOLD" } else { "ARCH_EN" }
        $ym = ($curY + $nextY) * 0.5
        Add-Label $MS ($sx1+0.30)      $ym $areaRows[$i][0] 0.24 10.6 "A-ANNO-TEXT" $sty 4 | Out-Null
        Add-Label $MS (($c1+$c2)/2.0)  $ym $areaRows[$i][1] 0.24 3.6  "A-ANNO-TEXT" $sty 5 | Out-Null
        Add-Label $MS (($c2+$c3)/2.0)  $ym $areaRows[$i][2] 0.24 3.4  "A-AREA-IDEN" $sty 5 | Out-Null
        Add-Label $MS (($c3+$sx2)/2.0) $ym $areaRows[$i][3] 0.22 5.8  "A-ANNO-TEXT" $sty 5 | Out-Null
        $curY = $nextY
    }

    # B. FULL RULED ENGINEERING DOOR & WINDOW SCHEDULE TABLE (Y = 8.40..32.00 -> 17 EXACT ROWS!)
    $dwTop = 32.00; $dwRowH = 1.18
    $dwRows = @(
        @("TAG", "QTY", "W x H (m)",   "LEAF / GLAZING & FRAME SPEC",            "LOCATION / CODE"),
        @("D1",  "3",   "1.60 x 2.30", "Dbl 12mm Temp. Glass + Therm. Alum",     "Shop 01-03 Front"),
        @("D2",  "1",   "1.80 x 2.40", "Dbl Temp. Glass Outward + Closer",       "Office HQ Entry"),
        @("D3",  "1",   "1.10 x 2.20", "Insulated Steel + 5x25cm Frame",         "Staff Yard Exit"),
        @("D4",  "2",   "1.00 x 2.20", "Solid-Core Wood 4.5cm + 5x15 Frame",     "CEO / Finance"),
        @("D5",  "6",   "0.80 x 2.10", "Moisture-Proof WPC 4.5cm + Louver",      "Shops/WH/Staff WC"),
        @("D6",  "2",   "1.60 x 2.20", "Dbl Wood-Framed Acoustic Glass",         "Boardrm / Eng."),
        @("D7",  "2",   "0.95 x 2.15", "ADA Clear 0.95m + Lever & Kickplate",    "ADA WC & Vest."),
        @("D8",  "3",   "0.90 x 2.20", "Solid-Core Wood 4.5cm + 5x15 Frame",     "Pantry/Admin/Sup."),
        @("FD1", "1",   "1.00 x 2.20", "1-Hr Fire Steel + Closer (Outward)",     "Fire Pump / LV"),
        @("FD2", "1",   "0.95 x 2.20", "1-Hr Fire Steel + Panic + Closer",       "FF Fire Stair"),
        @("FE1-2","2",  "1.10 x 2.20", "1-Hr Fire Steel + Panic Bar (Out)",      "Warehouse Exits"),
        @("RS1-2","2",  "4.00 x 4.50", "Motorized Insul. Steel Roll Shutter",    "Warehouse Loading"),
        @("G1",  "1",   "4.50 x 4.20", "Heavy Bi-Fold Steel + Madinah Screen",   "Side Yard Gate"),
        @("W1",  "3",   "2.80 x 2.60", "24mm Low-E DGU + Laser Roshan Bay",      "FF Street Facade"),
        @("W2",  "1",   "1.80 x 2.70", "24mm Low-E DGU Therm-Break Alum.",       "FF Admin Front"),
        @("W3-4","6",   "2.0-4.2x1.8", "24mm Low-E DGU Sliding / Fixed Alum",    "Yard & Side Elev.")
    )
    $dwH = 1.40 + ($dwRows.Count * $dwRowH); $dwBot = $dwTop - $dwH
    Add-Rect $MS $sx1 $dwBot $sx2 $dwTop "A-TITLE" 0.05 | Out-Null
    Add-HatchRect $MS $sx1 ($dwTop - 1.40) $sx2 $dwTop "SOLID" 1.0 0.0 "A-WALL-PATT" | Out-Null
    Add-Line $MS $sx1 ($dwTop - 1.40) $sx2 ($dwTop - 1.40) "A-TITLE" | Out-Null
    Add-Label $MS $sMid ($dwTop - 0.70) "DOOR & WINDOW SCHEDULE (EXACT STRUCTURAL OPENINGS)" 0.34 23.8 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    $d1 = $sx1 + 2.40; $d2 = $sx1 + 4.10; $d3 = $sx1 + 8.10; $d4 = $sx1 + 18.20
    foreach ($xc in @($d1, $d2, $d3, $d4)) { Add-Line $MS $xc ($dwTop - 1.40) $xc $dwBot "A-TITLE-SUB" | Out-Null }

    $cy = $dwTop - 1.40
    for ($i = 0; $i -lt $dwRows.Count; $i++) {
        $ny = $cy - $dwRowH
        if ($i -eq 0) { Add-HatchRect $MS $sx1 $ny $sx2 $cy "SOLID" 1.0 0.0 "A-GRAPH-GRY" | Out-Null }
        Add-Line $MS $sx1 $ny $sx2 $ny "A-TITLE-SUB" | Out-Null
        $sty = if ($i -eq 0) { "ARCH_BOLD" } else { "ARCH_EN" }
        $ym = ($cy + $ny) * 0.5
        $tagLay = if ($i -eq 0) { "A-ANNO-TEXT" } else { "A-TAG" }
        Add-Label $MS (($sx1+$d1)/2.0) $ym $dwRows[$i][0] 0.21 2.2  $tagLay "ARCH_BOLD" 5 | Out-Null
        Add-Label $MS (($d1+$d2)/2.0)  $ym $dwRows[$i][1] 0.21 1.5  "A-ANNO-TEXT" $sty 5 | Out-Null
        Add-Label $MS (($d2+$d3)/2.0)  $ym $dwRows[$i][2] 0.21 3.8  "A-AREA-IDEN" "ARCH_BOLD" 5 | Out-Null
        Add-Label $MS ($d3 + 0.25)     $ym $dwRows[$i][3] 0.20 9.7  "A-ANNO-TEXT" $sty 4 | Out-Null
        Add-Label $MS ($d4 + 0.25)     $ym $dwRows[$i][4] 0.20 6.0  "A-ANNO-TEXT" $sty 4 | Out-Null
        $cy = $ny
    }

    # C. TWO SCALED ARCHITECTURAL CONSTRUCTION DETAILS (Y = -4.80..9.80 -> sits right below Door/Window Schedule!)
    Draw-V4ConstructionDetails $MS $sx1 $sx2 -4.80 ($dwBot - 0.60)

    # D. ARCHITECTURAL TITLE BLOCK (Y = -25.20..-5.60)
    $tbTop = -5.60; $tbBot = -25.20
    Add-Rect $MS $sx1 $tbBot $sx2 $tbTop "A-TITLE" 0.08 | Out-Null
    Add-HatchRect $MS $sx1 -8.20 $sx2 $tbTop "SOLID" 1.0 0.0 "A-WALL-PATT" | Out-Null
    Add-Line $MS $sx1 -8.20 $sx2 -8.20 "A-TITLE" | Out-Null
    $verHead = if ($isFurn) { "FURNISHED ARCHITECTURAL PROPOSAL" } else { "ARCHITECTURAL DESIGN PROPOSAL" }
    Add-Label $MS $sMid -6.55 $verHead 0.48 23.6 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS $sMid -7.55 "MERGED WALLS + DOOR/WINDOW SCHEDULE + ARCHITECTURAL DETAILS" 0.25 23.6 "A-AREA-IDEN" "ARCH_BOLD" 5 | Out-Null

    Add-Line $MS $sx1 -11.60 $sx2 -11.60 "A-TITLE" | Out-Null
    Add-Label $MS ($sx1+0.45) -8.55  "PROJECT:" 0.23 10.0 "A-TITLE-SUB" "ARCH_BOLD" 1 | Out-Null
    Add-Label $MS ($sx1+0.45) -9.35  "COMMERCIAL SHOPS, WAREHOUSE, COURTYARD\P& COMPANY OFFICE HEADQUARTERS" 0.35 23.5 "A-ANNO-TEXT" "ARCH_BOLD" 1 | Out-Null

    Add-Line $MS $sx1 -15.20 $sx2 -15.20 "A-TITLE" | Out-Null
    Add-Label $MS ($sx1+0.45) -11.95 "OWNER / CLIENT:  [PROJECT OWNER NAME]" 0.29 23.5 "A-ANNO-TEXT" "ARCH_BOLD" 1 | Out-Null
    Add-Label $MS ($sx1+0.45) -12.95 "LOCATION:  [CITY | MUNICIPALITY | DISTRICT]" 0.26 23.5 "A-ANNO-TEXT" "ARCH_EN" 1 | Out-Null
    Add-Label $MS ($sx1+0.45) -13.95 "LOCAL PERMIT OFFICE:  [LICENSED ENGINEERING OFFICE]" 0.26 23.5 "A-ANNO-TEXT" "ARCH_EN" 1 | Out-Null

    Add-Line $MS $sx1 -18.80 $sx2 -18.80 "A-TITLE" | Out-Null
    Add-Label $MS ($sx1+0.45) -15.60 "DEED NO: [DEED NUMBER]   |   PLAN: [PLAN NUMBER]" 0.26 23.5 "A-ANNO-TEXT" "ARCH_EN" 1 | Out-Null
    Add-Label $MS ($sx1+0.45) -16.60 "PLOT NO: [PLOT NUMBER]   |   SURVEY REPORT: [SURVEY ID]" 0.26 23.5 "A-ANNO-TEXT" "ARCH_EN" 1 | Out-Null
    Add-Label $MS ($sx1+0.45) -17.60 "PLOT AREA: [AREA m2]   |   FRONT STREET: [STREET WIDTH m]" 0.26 23.5 "A-AREA-IDEN" "ARCH_BOLD" 1 | Out-Null

    Add-Line $MS $sx1 -21.60 $sx2 -21.60 "A-TITLE" | Out-Null
    Add-Label $MS ($sx1+0.45) -19.15 "DRAWING CONTENTS:" 0.23 12.0 "A-TITLE-SUB" "ARCH_BOLD" 1 | Out-Null
    $dwgSub = if ($isFurn) { "FURNISHED PLANS, ELEVATION, SECTION A-A, DOOR/WINDOW\PSCHEDULE, DETAILS & DESIGN STUDY GRAPHS" } else { "DIMENSIONED ARCHITECTURAL PLANS, ELEVATION, SECTION A-A,\PDOOR/WINDOW SCHEDULE, DETAILS & DESIGN GRAPHS" }
    Add-Label $MS ($sx1+0.45) -19.95 $dwgSub 0.28 23.5 "A-ANNO-TEXT" "ARCH_BOLD" 1 | Out-Null

    $m1 = $sx1 + 6.20; $m2 = $sx1 + 12.40; $m3 = $sx1 + 18.40
    Add-Line $MS $m1 -21.60 $m1 $tbBot "A-TITLE" | Out-Null
    Add-Line $MS $m2 -21.60 $m2 $tbBot "A-TITLE" | Out-Null
    Add-Line $MS $m3 -21.60 $m3 $tbBot "A-TITLE" | Out-Null

    Add-Label $MS (($sx1+$m1)/2.0) -22.25 "SCALE" 0.22 5.5 "A-TITLE-SUB" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS (($sx1+$m1)/2.0) -23.75 "1:100 @ A1\P(DETAILS 1:10)" 0.26 5.8 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS (($m1+$m2)/2.0)  -22.25 "STAGE" 0.22 5.5 "A-TITLE-SUB" "ARCH_BOLD" 5 | Out-Null
    $revStr = if ($isFurn) { "PROPOSAL\PFURNISHED" } else { "PROPOSAL\PARCH. PLAN" }
    Add-Label $MS (($m1+$m2)/2.0)  -23.75 $revStr 0.27 5.8 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS (($m2+$m3)/2.0)  -22.25 "DATE" 0.22 5.5 "A-TITLE-SUB" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS (($m2+$m3)/2.0)  -23.75 "2026-12-18" 0.29 5.8 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS (($m3+$sx2)/2.0) -22.25 "SHEET NO." 0.22 5.5 "A-TITLE-SUB" "ARCH_BOLD" 5 | Out-Null
    $shNo = if ($isFurn) { "A-01F" } else { "A-01A" }
    Add-Label $MS (($m3+$sx2)/2.0) -23.85 $shNo 0.64 5.8 "A-SITE-BNDY" "ARCH_BOLD" 5 | Out-Null
}

# ==============================================================================
# V1.3 GENERIC DATA-DRIVEN 4-PANEL ARCHITECTURAL DESIGN STUDY GRAPHS
# Computes exact areas, coverages, FAR & compliance directly from plan_spec.json
# Every label & bar is strictly clamped inside its panel border (zero overflow!)
# ==============================================================================

function Draw-SpecStudyGraphs {
    param(
        $MS,
        $Spec,
        [double]$OriginX = 0.0,
        [double]$OriginY = 0.0,
        [double]$Width = 54.0,
        [double]$Height = 36.0,
        [double]$MaxGfCoveragePct = 60.0,
        [double]$MaxFfCoveragePct = 70.0,
        [string]$OptCode = "A"
    )
    # V6-Grade 4 Color-Filled Architectural Design Study & Code Compliance Sheet (100% Data-Driven!)
    $m = Get-SpecBuiltAreaMetrics -Spec $Spec
    $plotArea = $m.PlotArea
    $gfArea   = $m.GfBuiltArea
    $prof     = Get-SpecProfile -Spec $Spec
    $MaxGfCoveragePct = $prof.MaxGfCoveragePct
    $MaxFfCoveragePct = $prof.MaxFfCoveragePct
    $ffArea   = $m.UpperTotalArea
    $whArea   = $m.WarehouseArea
    $gfRetail = $m.GfRetailArea
    $gfCore   = $m.GfCoreArea
    $openSite = $m.OpenSiteArea
    $totBua   = $m.TotalBua
    $far      = $m.Far
    $gfPct    = $m.GfCoveragePct
    $ffPct    = $m.FfCoveragePct
    $floors   = @($Spec.floors | Sort-Object { if ($null -ne $_.ffl_m) { [double]$_.ffl_m } else { 0.0 } })
    $siteObj  = if ($null -ne $Spec.PSObject.Properties['site'] -and $null -ne $Spec.site) { $Spec.site } elseif ($null -ne $Spec.PSObject.Properties['_site'] -and $null -ne $Spec._site) { $Spec._site } else { $null }
    $pb       = $Spec.project.plot_bounds
    $plotW    = if ($null -ne $pb) { [double]$pb.x2 - [double]$pb.x1 } else { 24.0 }
    $sbDepth  = [Math]::Max($prof.Setbacks.S, $prof.Setbacks.W)
    $sbArea   = [Math]::Min($openSite, [Math]::Round($plotW * $sbDepth, 1))
    $sbPct    = [Math]::Round((100.0 * $sbArea / $plotArea), 1)
    $yardArea = [Math]::Max(0.0, [Math]::Round(($openSite - $sbArea), 1))
    $yardPct  = [Math]::Round((100.0 * $yardArea / $plotArea), 1)

    $nPk = if ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['parking']) { @($siteObj.parking).Count } else { 0 }
    $nAdaPk = if ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['parking']) { @($siteObj.parking | Where-Object { ($null -ne $_.PSObject.Properties['ada'] -and $_.ada) -or ($null -ne $_.PSObject.Properties['is_ada'] -and $_.is_ada) }).Count } else { 0 }
    $stW = if ($prof.Streets.Count -gt 0) { [double]$prof.Streets[0].Width } elseif ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['street_width_m']) { [double]$siteObj.street_width_m } else { 20.0 }
    $stTitle = if ($prof.Streets.Count -gt 0) { ([string]$prof.Streets[0].Name).ToUpper() } elseif ($prof.Typology -eq "villa" -or $prof.Typology -eq "residential") { "RESIDENTIAL STREET" } else { "COMMERCIAL STREET" }
    $nShafts = if ($null -ne $floors[0].PSObject.Properties['shafts'] -and $null -ne $floors[0].shafts) { @($floors[0].shafts).Count } else { 0 }

    $maxEg = 0.0; $maxEgLim = $prof.MaxEgressM
    foreach ($fl in $floors) {
        foreach ($ep in @($fl.egress_paths)) {
            $el = 0.0
            for ($k = 0; $k -lt ($ep.points.Count - 1); $k++) {
                $el += [Math]::Sqrt([Math]::Pow([double]$ep.points[$k+1][0] - [double]$ep.points[$k][0], 2) + [Math]::Pow([double]$ep.points[$k+1][1] - [double]$ep.points[$k][1], 2))
            }
            if ($el -gt $maxEg) { $maxEg = $el; if ($null -ne $ep.PSObject.Properties['max_length_m'] -and $null -ne $ep.max_length_m) { $maxEgLim = [double]$ep.max_length_m } }
        }
    }
    $egPct = if ($maxEgLim -gt 0.1) { [Math]::Min(100.0, [Math]::Round((100.0 * $maxEg / $maxEgLim), 1)) } else { 0.0 }

    # Outer Double Sheet Frame + Solid Gray Header Band
    Add-Rect      $MS $OriginX $OriginY ($OriginX + $Width) ($OriginY + $Height) "A-TITLE" 0.14 | Out-Null
    Add-Rect      $MS ($OriginX + 0.55) ($OriginY + 0.55) ($OriginX + $Width - 0.55) ($OriginY + $Height - 0.55) "A-TITLE" 0.04 | Out-Null
    Add-HatchRect $MS ($OriginX + 0.55) ($OriginY + $Height - 2.95) ($OriginX + $Width - 0.55) ($OriginY + $Height - 0.55) "SOLID" 1.0 0.0 "A-WALL-PATT" | Out-Null
    Add-Line      $MS ($OriginX + 0.55) ($OriginY + $Height - 2.95) ($OriginX + $Width - 0.55) ($OriginY + $Height - 2.95) "A-TITLE" | Out-Null
    Add-Label     $MS ($OriginX + $Width * 0.5) ($OriginY + $Height - 1.75) ("05. ARCHITECTURAL DESIGN STUDY & CODE COMPLIANCE (PROPOSAL $OptCode - SHEET A-301)") 0.42 ($Width - 2.0) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    # 2x2 Quadrant Grid strictly inside double frame
    $padIn = 1.25; $gap = 1.20
    $innerX1 = $OriginX + $padIn; $innerX2 = $OriginX + $Width - $padIn
    $innerY1 = $OriginY + $padIn; $innerY2 = $OriginY + $Height - 3.65
    $pw = (($innerX2 - $innerX1) - $gap) * 0.5
    $ph = (($innerY2 - $innerY1) - $gap) * 0.5
    $xL1 = $innerX1; $xL2 = $xL1 + $pw
    $xR1 = $xL2 + $gap; $xR2 = $innerX2
    $yB1 = $innerY1; $yB2 = $yB1 + $ph
    $yT1 = $yB2 + $gap; $yT2 = $innerY2

    function Draw-V6Panel([double]$x1, [double]$y1, [double]$x2, [double]$y2, [string]$Hdr) {
        Add-Rect $MS $x1 $y1 $x2 $y2 "A-TITLE" 0.04 | Out-Null
        Add-Line $MS $x1 ($y2 - 1.25) $x2 ($y2 - 1.25) "A-TITLE-SUB" | Out-Null
        Add-Label $MS (($x1 + $x2) * 0.5) ($y2 - 0.62) $Hdr 0.25 (($x2 - $x1) - 0.8) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    }

    # --- PANEL A (Top-Left): TYPOLOGY-AWARE COLOR-FILLED FUNCTIONAL ZONING & ACCESS FLOW ---
    $isMixed = ($prof.Typology -eq "mixed_use" -or $prof.HasWarehouse)
    $isRes   = ($prof.Typology -eq "villa" -or $prof.Typology -eq "residential")
    $panAHdr = if ($isRes) { "A. RESIDENTIAL FUNCTIONAL ZONING & PRIVACY HIERARCHY" } else { "A. FUNCTIONAL ZONING, CIRCULATION & ALIGNED ACCESS STREAMS" }
    Draw-V6Panel $xL1 $yT1 $xL2 $yT2 $panAHdr
    $qMid = ($xL1 + $xL2) * 0.5
    Add-HatchRect $MS ($xL1 + 0.8) ($yT1 + 0.6) ($xL2 - 0.8) ($yT1 + 1.7) "SOLID" 1.0 0.0 "A-GRAPH-GRY" | Out-Null
    Add-Rect      $MS ($xL1 + 0.8) ($yT1 + 0.6) ($xL2 - 0.8) ($yT1 + 1.7) "A-TITLE" 0.03 | Out-Null
    $stStreams = if ($prof.IsCornerPlot) { "CORNER SITE - DUAL STREET ACCESS" } elseif ($isRes) { "SEPARATED GUEST, FAMILY & CAR ACCESS" } else { "3 SEPARATED ACCESS STREAMS" }
    $stBarTxt = if ($stTitle -match '^\d+(\.\d+)?\s*M\b') { "$stTitle ($stStreams)" } else { ("{0:N1}m $stTitle ($stStreams)" -f $stW) }
    Add-Label     $MS $qMid ($yT1 + 1.15) $stBarTxt 0.20 ($pw - 2.2) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    $lx = $xL1 + $pw * 0.19; $mx = $qMid; $rx = $xL1 + $pw * 0.81
    $t1Bot = $yT1 + 2.6; $t1Top = $yT1 + 4.4
    $cY = $yT1 + ($ph - 1.25) * 0.54; $cR = 1.75
    $t3Bot = $yT2 - 3.9; $t3Top = $yT2 - 1.65

    if ($isMixed) {
        $t1L = "FRONT PARKING\P$nPk BAYS ($nAdaPk ADA)"; $t1M = "1:12 ADA RAMP\P+ OFFICE LOBBY"; $t1R = "SLIDING GATE\POPEN TO SKY"
        $c2L = ("RETAIL SHOPS\P(GF FRONT)\P{0:N0} m2" -f $gfRetail); $c2M = "CLOSED STAIR\P+ ADA LIFT\PCORE"; $c2R = ("SERVICE YARD\P{0:N0} m2 OPEN\PK-TURN APRON" -f $yardArea)
        $t3L = ("UPPER FLOOR OFFICE HQ ({0:N1} m2)\PMAX EGRESS {1:N1}m <= {2:N0}m | OUTWARD ADA WC" -f $ffArea, $maxEg, $maxEgLim)
        $t3R = ("REAR WAREHOUSE\P{0:N1} m2 | H=6.0m\PALIGNED SHUTTER" -f $whArea)
        $lnkR = "REAR STAFF"
    } elseif ($isRes) {
        $t1L = if ($nPk -gt 0) { "CAR GARAGE / BAY\P$nPk ON-SITE STALLS" } elseif ($prof.HasBasement) { "BASEMENT PARKING\PLEVEL B1 ACCESS" } else { "CAR ACCESS\P& DROP-OFF" }
        $t1M = "MAIN ENTRY PORCH\P+ FORMAL FOYER"; $t1R = "FRONT YARD GATE\P+ GUARD / SERVICE"
        $c2L = "GUEST RECEPTION\P& DINING\P(PUBLIC ZONE)"; $c2M = $(if ($prof.HasElevator) { "CENTRAL STAIR\P+ ELEVATOR\PCORE" } else { "CENTRAL\PSTAIRCASE\PCORE" }); $c2R = "FAMILY LIVING\P& KITCHEN\P(SEMI-PRIVATE)"
        $nFlrs = $floors.Count
        $t3L = ("PRIVATE BEDROOM SUITES ({0:N1} m2 UPPER)\P{1} STOREYS | EGRESS {2:N1}m <= {3:N0}m" -f $ffArea, $nFlrs, $maxEg, $maxEgLim)
        $t3R = ("ROOF TERRACES\P& OPEN YARD\P{0:N0} m2 ({1:N0}%)" -f $openSite, $m.OpenSitePct)
        $lnkR = "FAMILY LINK"
    } else {
        $t1L = "VISITOR PARKING\P$nPk BAYS ($nAdaPk ADA)"; $t1M = "MAIN LOBBY\P+ ADA ACCESS"; $t1R = "SERVICE & MEP\PACCESS GATE"
        $c2L = ("GROUND FLOOR\PPRIMARY ZONE\P{0:N0} m2" -f $m.GfBuiltArea); $c2M = "VERTICAL\PSTAIR / LIFT\PCORE"; $c2R = ("OPEN SITE\P& LANDSCAPE\P{0:N0} m2" -f $openSite)
        $t3L = ("UPPER FLOOR SUITE ({0:N1} m2)\PMAX EGRESS {1:N1}m <= {2:N0}m" -f $ffArea, $maxEg, $maxEgLim)
        $t3R = ("ROOF & MEP\PPLANT ZONE\PTOTAL {0:N0} m2" -f $totBua)
        $lnkR = "SERVICE LINK"
    }

    Add-HatchRect $MS ($lx - 3.2) $t1Bot ($lx + 3.2) $t1Top "SOLID" 1.0 0.0 "A-GRAPH-BLU" | Out-Null; Add-Rect $MS ($lx - 3.2) $t1Bot ($lx + 3.2) $t1Top "A-TITLE" 0.03 | Out-Null
    Add-Label     $MS $lx (($t1Bot + $t1Top) * 0.5) $t1L 0.18 6.0 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-HatchRect $MS ($mx - 3.1) $t1Bot ($mx + 3.1) $t1Top "SOLID" 1.0 0.0 "A-GRAPH-GRN" | Out-Null; Add-Rect $MS ($mx - 3.1) $t1Bot ($mx + 3.1) $t1Top "A-TITLE" 0.03 | Out-Null
    Add-Label     $MS $mx (($t1Bot + $t1Top) * 0.5) $t1M 0.18 5.8 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-HatchRect $MS ($rx - 3.2) $t1Bot ($rx + 3.2) $t1Top "SOLID" 1.0 0.0 "A-GRAPH-ORG" | Out-Null; Add-Rect $MS ($rx - 3.2) $t1Bot ($rx + 3.2) $t1Top "A-TITLE" 0.03 | Out-Null
    Add-Label     $MS $rx (($t1Bot + $t1Top) * 0.5) $t1R 0.18 6.0 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    Add-Circle $MS $lx $cY $cR "A-GLAZ" | Out-Null;      Add-Label $MS $lx $cY $c2L 0.17 3.2 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Circle $MS $mx $cY ($cR - 0.12) "A-STAIR" | Out-Null; Add-Label $MS $mx $cY $c2M 0.17 3.0 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Circle $MS $rx $cY $cR "A-ELEV-SIGN" | Out-Null; Add-Label $MS $rx $cY $c2R 0.17 3.2 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    Add-HatchRect $MS ($xL1 + 1.0) $t3Bot ($mx + 3.3) $t3Top "SOLID" 1.0 0.0 "A-GRAPH-GRN" | Out-Null; Add-Rect $MS ($xL1 + 1.0) $t3Bot ($mx + 3.3) $t3Top "A-TITLE" 0.04 | Out-Null
    Add-Label     $MS (($xL1 + 1.0 + $mx + 3.3) * 0.5) (($t3Bot + $t3Top) * 0.5) $t3L 0.18 11.2 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-HatchRect $MS ($rx - 3.6) $t3Bot ($xL2 - 1.0) $t3Top "SOLID" 1.0 0.0 "A-GRAPH-ORG" | Out-Null; Add-Rect $MS ($rx - 3.6) $t3Bot ($xL2 - 1.0) $t3Top "A-TITLE" 0.04 | Out-Null
    Add-Label     $MS (($rx - 3.6 + $xL2 - 1.0) * 0.5) (($t3Bot + $t3Top) * 0.5) $t3R 0.17 6.8 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    Add-ArrowLine $MS $lx ($yT1 + 1.7) $lx $t1Bot "A-GLAZ" 0.34; Add-ArrowLine $MS $lx $t1Top $lx ($cY - $cR) "A-GLAZ" 0.34
    Add-ArrowLine $MS $mx ($yT1 + 1.7) $mx $t1Bot "A-STAIR" 0.34; Add-ArrowLine $MS $mx $t1Top $mx ($cY - $cR + 0.12) "A-STAIR" 0.34; Add-ArrowLine $MS $mx ($cY + $cR - 0.12) $mx $t3Bot "A-STAIR" 0.34
    Add-ArrowLine $MS $rx ($yT1 + 1.7) $rx $t1Bot "A-ELEV-SIGN" 0.34; Add-ArrowLine $MS $rx $t1Top $rx ($cY - $cR) "A-ELEV-SIGN" 0.34; Add-ArrowLine $MS $rx ($cY + $cR) $rx $t3Bot "A-ELEV-SIGN" 0.34
    Add-Line      $MS $lx ($cY + $cR) $lx $t3Bot "A-SITE-SETB" 0.7 | Out-Null
    Add-Label     $MS $lx (($cY + $cR + $t3Bot) * 0.5) ("$nShafts STACKED MEP\PSHAFTS (0.00m)") 0.15 4.8 "A-SITE-SETB" "ARCH_BOLD" 5 | Out-Null
    Add-ArrowLine $MS ($rx - $cR) $cY ($mx + $cR - 0.12) $cY "A-SITE-ARROW" 0.30 0.6
    Add-Label     $MS (($mx + $rx) * 0.5) ($cY - 0.72) $lnkR 0.15 2.8 "A-SITE-ARROW" "ARCH_BOLD" 5 | Out-Null

    # --- PANEL B (Top-Right): CODE COMPLIANCE BENCHMARK (DYNAMIC CODE PROFILE!) ---
    Draw-V6Panel $xR1 $yT1 $xR2 $yT2 ("B. ZONING COVERAGE & CODE COMPLIANCE (" + $prof.CodeName.ToUpper() + ")")
    $barX0 = $xR1 + 7.2
    $barMaxW = $pw - 14.2
    $gridY1 = $yT1 + 1.65; $gridY2 = $yT2 - 1.75
    foreach ($pct in @(0, 25, 50, 75, 100)) {
        $px = $barX0 + $barMaxW * ($pct / 100.0)
        Add-Line  $MS $px $gridY1 $px $gridY2 "A-GRAPH-GRY" | Out-Null
        Add-Label $MS $px ($gridY1 - 0.45) "$pct%" 0.18 1.5 "A-TITLE-SUB" "ARCH_EN" 5 | Out-Null
    }
    Add-Line $MS $barX0 $gridY1 $barX0 $gridY2 "A-TITLE" | Out-Null

    $gfStB = if ($gfPct -le $MaxGfCoveragePct) { "PASS" } else { "CHECK" }
    $ffStB = if ($ffPct -le $MaxFfCoveragePct) { "PASS" } else { "CHECK" }
    $egStB = if ($maxEg -le $maxEgLim)         { "PASS" } else { "CHECK" }
    $openRowLbl = if ($isRes) { "Garden & Courtyard" } else { "Open Yard & Drive" }
    $barRows = @(
        @{ Label = "GF BUA Coverage";  Pct = $gfPct;   Lim = $MaxGfCoveragePct; Lay = "A-GRAPH-BLU"; Txt = ("{0:N1}% (MAX {1:N0}% $gfStB)" -f $gfPct, $MaxGfCoveragePct) },
        @{ Label = "Upper Coverage";   Pct = $ffPct;   Lim = $MaxFfCoveragePct; Lay = "A-GRAPH-GRN"; Txt = ("{0:N1}% (MAX {1:N0}% $ffStB)" -f $ffPct, $MaxFfCoveragePct) },
        @{ Label = $openRowLbl;        Pct = $yardPct; Lim = 0.0;               Lay = "A-GRAPH-ORG"; Txt = ("{0:N1}% ({1:N0} m2)" -f $yardPct, $yardArea) },
        @{ Label = "Front Setback";    Pct = $sbPct;   Lim = 0.0;               Lay = "A-GRAPH-PUR"; Txt = ("{0:N1}% ({1:N0} m2)" -f $sbPct, $sbArea) },
        @{ Label = "Max Egress Travel";Pct = $egPct;   Lim = 100.0;             Lay = "A-GRAPH-GRN"; Txt = ("{0:N1}m <= {1:N0}m ($egStB)" -f $maxEg, $maxEgLim) }
    )
    $rowStep = ($gridY2 - $gridY1 - 0.8) / [Math]::Max(1, $barRows.Count)
    for ($i = 0; $i -lt $barRows.Count; $i++) {
        $br = $barRows[$i]
        $by = $gridY2 - 0.9 - $i * $rowStep
        $bw = [Math]::Max(0.2, [Math]::Min(1.0, ([double]$br.Pct / 100.0)) * $barMaxW)
        Add-Label     $MS ($barX0 - 0.35) $by $br.Label 0.20 6.5 "A-ANNO-TEXT" "ARCH_BOLD" 6 | Out-Null
        Add-Rect      $MS $barX0 ($by - 0.44) ($barX0 + $barMaxW) ($by + 0.44) "A-GRAPH-GRY" | Out-Null
        Add-HatchRect $MS $barX0 ($by - 0.41) ($barX0 + $bw) ($by + 0.41) "SOLID" 1.0 0.0 $br.Lay | Out-Null
        Add-Rect      $MS $barX0 ($by - 0.41) ($barX0 + $bw) ($by + 0.41) "A-TITLE" 0.02 | Out-Null
        if ([double]$br.Lim -gt 0.0) {
            $lxLim = $barX0 + ([double]$br.Lim / 100.0) * $barMaxW
            Add-Line $MS $lxLim ($by - 0.68) $lxLim ($by + 0.68) "A-GRAPH-RED" 0.5 | Out-Null
        }
        Add-Label $MS ($barX0 + $barMaxW + 0.30) $by $br.Txt 0.18 6.4 "A-ANNO-TEXT" "ARCH_BOLD" 4 | Out-Null
    }
    Add-Label $MS (($xR1 + $xR2) * 0.5) ($yT1 + 0.55) "RED DASHED MARKERS = ACTIVE BUILDING CODE / MUNICIPALITY MAX LIMITS" 0.17 ($pw - 1.2) "A-SITE-BNDY" "ARCH_EN" 5 | Out-Null

    # --- PANEL C (Bottom-Left): TYPOLOGY-AWARE 4-SLICE BUA DONUT CHART ---
    Draw-V6Panel $xL1 $yB1 $xL2 $yB2 ("C. BUILT-UP AREA (BUA) PROGRAM DISTRIBUTION ({0:N2} m2)" -f $totBua)
    $dcx = $xL1 + $pw * 0.28; $dcy = $yB1 + ($ph - 1.25) * 0.50
    $rOut = [Math]::Min(4.7, ($ph - 2.8) * 0.44); $rIn = $rOut * 0.52
    $angCur = 90.0
    $legY = $yB2 - 2.65
    foreach ($sl in @($m.ProgramSlices)) {
        if ([double]$sl.Val -le 0.01 -or $totBua -le 0.01) { continue }
        $pct = 100.0 * [double]$sl.Val / $totBua
        $angEnd = $angCur - ($pct * 3.6)
        Add-DonutSlice $MS $dcx $dcy $rIn $rOut $angEnd $angCur $sl.Lay
        $angCur = $angEnd
        $lx1 = $xL1 + $pw * 0.55
        Add-HatchRect $MS $lx1 ($legY - 0.44) ($lx1 + 0.90) ($legY + 0.44) "SOLID" 1.0 0.0 $sl.Lay | Out-Null
        Add-Rect      $MS $lx1 ($legY - 0.44) ($lx1 + 0.90) ($legY + 0.44) "A-TITLE" 0.02 | Out-Null
        Add-Label     $MS ($lx1 + 1.20) ($legY + 0.22) $sl.Name 0.19 ($pw * 0.39) "A-ANNO-TEXT" "ARCH_BOLD" 4 | Out-Null
        Add-Label     $MS ($lx1 + 1.20) ($legY - 0.30) ("{0:N2} m2  |  {1:N1}%" -f $sl.Val, $pct) 0.18 ($pw * 0.39) "A-AREA-IDEN" "ARCH_EN" 4 | Out-Null
        $legY -= 2.75
    }
    Add-Label $MS $dcx ($dcy + 0.38) ("{0:N2} m2" -f $totBua) 0.36 ($rIn * 1.9) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS $dcx ($dcy - 0.42) ("TOTAL BUA\P(FAR {0:N2})" -f $far) 0.20 ($rIn * 1.9) "A-AREA-IDEN" "ARCH_EN" 5 | Out-Null

    # --- PANEL D (Bottom-Right): DYNAMIC FACADE PALETTE & SITE / PARKING CAPACITY STUDY ---
    $fp = $prof.FacadePalette
    $panDHdr = if ($prof.HasTruck) { "D. FACADE PALETTE & PARKING / TRUCK CAPACITY STUDY" } else { "D. ARCHITECTURAL PALETTE & SITE PARKING CAPACITY" }
    Draw-V6Panel $xR1 $yB1 $xR2 $yB2 $panDHdr
    $px1 = $xR1 + 0.9; $px2 = $xR2 - 0.9; $pTrackW = $px2 - $px1
    $pyTopBar = $yB2 - 2.35; $pyBotBar = $pyTopBar - 1.95
    Add-Label $MS $px1 ($pyTopBar + 0.55) ($fp.StyleTitle.ToUpper() + " (MATERIAL RATIO):") 0.18 $pTrackW "A-ANNO-TEXT" "ARCH_BOLD" 4 | Out-Null
    $p1f = [Math]::Max(0.40, [Math]::Min(0.88, $fp.PrimaryPct / 100.0))
    $a1f = [Math]::Max(0.06, [Math]::Min(0.35, $fp.Accent1Pct / 100.0))
    $a2f = [Math]::Max(0.04, 1.0 - $p1f - $a1f)
    $w1 = $pTrackW * $p1f; $w2 = $pTrackW * $a1f; $w3 = $pTrackW * $a2f
    Add-HatchRect $MS $px1 $pyBotBar ($px1 + $w1) $pyTopBar "SOLID" 1.0 0.0 "A-GRAPH-GRY" | Out-Null; Add-Rect $MS $px1 $pyBotBar ($px1 + $w1) $pyTopBar "A-TITLE" 0.03 | Out-Null
    Add-HatchRect $MS ($px1 + $w1) $pyBotBar ($px1 + $w1 + $w2) $pyTopBar "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null; Add-Rect $MS ($px1 + $w1) $pyBotBar ($px1 + $w1 + $w2) $pyTopBar "A-TITLE" 0.03 | Out-Null
    Add-HatchRect $MS ($px1 + $w1 + $w2) $pyBotBar $px2 $pyTopBar "SOLID" 1.0 0.0 "A-GRAPH-ORG" | Out-Null; Add-Rect $MS ($px1 + $w1 + $w2) $pyBotBar $px2 $pyTopBar "A-TITLE" 0.03 | Out-Null
    Add-Label     $MS ($px1 + $w1 * 0.5) (($pyBotBar + $pyTopBar) * 0.5) ("{0:N0}% $($fp.PrimaryLbl)" -f $fp.PrimaryPct) 0.19 ($w1 - 0.5) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label     $MS ($px1 + $w1 + $w2 * 0.5) ($pyBotBar - 0.45) ("{0:N0}% $($fp.Accent1Lbl)" -f $fp.Accent1Pct) 0.15 3.2 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label     $MS ($px1 + $w1 + $w2 + $w3 * 0.5) ($pyBotBar - 0.45) ("{0:N0}% $($fp.Accent2Lbl)" -f $fp.Accent2Pct) 0.14 2.6 "A-ELEV-ROSH" "ARCH_BOLD" 5 | Out-Null

    $divMidY = $pyBotBar - 1.15
    Add-Line  $MS $xR1 $divMidY $xR2 $divMidY "A-TITLE-SUB" | Out-Null
    $capHdr = if ($prof.HasTruck) { "PARKING SUPPLY ($nPk CARS) & TRUCK LOADING APRON:" } elseif ($prof.HasBasement -and $nPk -eq 0) { "BASEMENT PARKING (LEVEL B1) & OPEN SITE PROVISION:" } else { "PARKING SUPPLY ($nPk ON-SITE STALLS) & OPEN SITE PROVISION:" }
    Add-Label $MS $px1 ($divMidY - 0.58) $capHdr 0.18 $pTrackW "A-ANNO-TEXT" "ARCH_BOLD" 4 | Out-Null

    $reqCars = if ($prof.ParkingDemand -gt 0) { $prof.ParkingDemand } elseif ($prof.Typology -eq "villa") { 2 } else { [Math]::Max(2, [int][Math]::Ceiling(($gfRetail + $ffArea) / 50.0)) }
    $provVal = if ($nPk -gt 0) { [double]$nPk } elseif ($prof.HasBasement) { [double]$reqCars } else { 0.5 }
    $maxScale = [Math]::Max(4.0, [Math]::Max($provVal, $reqCars) * 1.35)
    $pkX0 = $xR1 + 7.2; $pkW = $pw - 8.4; $pky = $divMidY - 1.65
    if ($prof.HasTruck) {
        $trkName = ("DESIGN TRUCK {0:N1}x{1:N1}m (R={2:N1}m) + 3-PT K-TURN" -f [double]$siteObj.truck.L, [double]$siteObj.truck.W, [double]$siteObj.truck.R_outer)
        $bar3 = @{ Lbl = "Truck Loading"; Val = ($maxScale * 0.85); Txt = $trkName; Lay = "A-GRAPH-ORG" }
    } else {
        $bar3 = @{ Lbl = "Open Yard & Garden"; Val = ($maxScale * [Math]::Min(0.95, [Math]::Max(0.20, $m.OpenSitePct / 60.0))); Txt = ("{0:N1} m2 OPEN SITE ({1:N1}% OF PLOT)" -f $openSite, $m.OpenSitePct); Lay = "A-GRAPH-ORG" }
    }
    $pkSub1 = if ($prof.HasBasement -and $nPk -eq 0) { ("DEDICATED BASEMENT LEVEL B1 PARKING ({0:N0} m2)" -f $m.BasementArea) } elseif ($isRes) { "$nPk ON-SITE GARAGE / YARD STALLS" } else { "$nPk CARS ($nAdaPk ADA) + OPEN YARD APRON" }
    $pkSub2 = ("$reqCars CARS CODE REQUIREMENT (" + $prof.ParkingRatioDesc.ToUpper() + ")")
    $pkBars = @(
        @{ Lbl = "Provided (Design)";     Val = $provVal;        Txt = $pkSub1; Lay = "A-GRAPH-GRN" },
        @{ Lbl = $prof.ParkingRatioDesc;  Val = [double]$reqCars;Txt = $pkSub2; Lay = "A-GRAPH-BLU" },
        $bar3
    )
    foreach ($pbItem in $pkBars) {
        $bw = [Math]::Min($pkW, $pkW * ($pbItem.Val / $maxScale))
        Add-Rect      $MS $pkX0 ($pky - 0.42) ($pkX0 + $pkW) ($pky + 0.42) "A-GRAPH-GRY" | Out-Null
        Add-HatchRect $MS $pkX0 ($pky - 0.39) ($pkX0 + $bw) ($pky + 0.39) "SOLID" 1.0 0.0 $pbItem.Lay | Out-Null
        Add-Rect      $MS $pkX0 ($pky - 0.39) ($pkX0 + $bw) ($pky + 0.39) "A-TITLE" 0.02 | Out-Null
        Add-Label     $MS ($pkX0 - 0.35) $pky $pbItem.Lbl 0.17 6.4 "A-ANNO-TEXT" "ARCH_BOLD" 6 | Out-Null
        Add-Label     $MS ($pkX0 + 0.25) ($pky - 0.72) $pbItem.Txt 0.15 ($pkW - 0.3) "A-ANNO-TEXT" "ARCH_EN" 4 | Out-Null
        $pky -= 2.15
    }

    return [PSCustomObject]@{
        x1 = $OriginX; y1 = $OriginY
        x2 = $OriginX + $Width; y2 = $OriginY + $Height
    }
}

