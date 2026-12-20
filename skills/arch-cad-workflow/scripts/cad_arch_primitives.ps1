# Architectural Primitives Library:
# - True Architectural Door Assemblies (5cm Jamb Frames on both wall ends + 4.5cm Closed Double-Line Leaf + Exact 90° Swing Arc + Threshold!)
# - True Architectural Window Assemblies (6cm Aluminum Jambs + Double Low-E Glazing + Center Mullions + Exterior Sill!)
# - Calibrated Bathroom Fixture Assemblies (Flush Marble Vanity Counter + Wall-Side Faucet pointing INTO basin + Ergonomic Toilet!)

function Add-ArchDoorH {
    # Horizontal Wall spanning yBot..yTop, exact wall opening x1..x2 (Opening Width = x2 - x1)
    # Hinge = "LEFT" or "RIGHT", Swing = "UP" (+Y) or "DOWN" (-Y)
    param(
        $MS, [double]$x1, [double]$x2, [double]$yBot, [double]$yTop,
        [string]$Hinge = "LEFT", [string]$Swing = "UP",
        [bool]$ShowThreshold = $false, [string]$Tag = ""
    )
    $j = 0.05   # 5cm solid door jamb frame width
    $lt = 0.045 # 4.5cm architectural door leaf thickness
    $L = ($x2 - $x1) - 2.0 * $j
    if ($L -lt 0.30) { return }

    # 1. Two flush jamb frames mounted cleanly on BOTH wall opening ends!
    Add-HatchRect $MS $x1 $yBot ($x1 + $j) $yTop "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS $x1 $yBot ($x1 + $j) $yTop "A-DOOR" | Out-Null
    Add-HatchRect $MS ($x2 - $j) $yBot $x2 $yTop "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS ($x2 - $j) $yBot $x2 $yTop "A-DOOR" | Out-Null

    # Optional crisp threshold lines (for WCs, Fire Doors & Exterior Doors)
    if ($ShowThreshold) {
        Add-Line $MS ($x1 + $j) $yBot ($x2 - $j) $yBot "A-FURN" | Out-Null
        Add-Line $MS ($x1 + $j) $yTop ($x2 - $j) $yTop "A-FURN" | Out-Null
    }

    # 2. Closed 4.5cm Door Leaf Rectangle + Exact 90° Swing Arc!
    if ($Swing -eq "UP") {
        $hy = $yTop
        if ($Hinge -eq "LEFT") {
            $hx = $x1 + $j
            Add-Rect $MS $hx $hy ($hx + $lt) ($hy + $L) "A-DOOR" | Out-Null
            Add-Arc  $MS $hx $hy $L 0 90 "A-GLAZ" | Out-Null
        } else {
            $hx = $x2 - $j
            Add-Rect $MS ($hx - $lt) $hy $hx ($hy + $L) "A-DOOR" | Out-Null
            Add-Arc  $MS $hx $hy $L 90 180 "A-GLAZ" | Out-Null
        }
    } else {
        $hy = $yBot
        if ($Hinge -eq "LEFT") {
            $hx = $x1 + $j
            Add-Rect $MS $hx ($hy - $L) ($hx + $lt) $hy "A-DOOR" | Out-Null
            Add-Arc  $MS $hx $hy $L 270 360 "A-GLAZ" | Out-Null
        } else {
            $hx = $x2 - $j
            Add-Rect $MS ($hx - $lt) ($hy - $L) $hx $hy "A-DOOR" | Out-Null
            Add-Arc  $MS $hx $hy $L 180 270 "A-GLAZ" | Out-Null
        }
    }

    if ($Tag -ne "") {
        $tx = ($x1 + $x2) * 0.5
        $ty = if ($Swing -eq "UP") { $yBot - 0.36 } else { $yTop + 0.36 }
        Add-TagBadge $MS $tx $ty $Tag 0.24
    }
}

function Add-ArchDoorV {
    # Vertical Wall spanning xLeft..xRight, exact wall opening y1..y2
    # Hinge = "BOT" or "TOP", Swing = "LEFT" (-X) or "RIGHT" (+X)
    param(
        $MS, [double]$xLeft, [double]$xRight, [double]$y1, [double]$y2,
        [string]$Hinge = "BOT", [string]$Swing = "LEFT",
        [bool]$ShowThreshold = $false, [string]$Tag = ""
    )
    $j = 0.05; $lt = 0.045
    $L = ($y2 - $y1) - 2.0 * $j
    if ($L -lt 0.30) { return }

    Add-HatchRect $MS $xLeft $y1 $xRight ($y1 + $j) "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS $xLeft $y1 $xRight ($y1 + $j) "A-DOOR" | Out-Null
    Add-HatchRect $MS $xLeft ($y2 - $j) $xRight $y2 "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS $xLeft ($y2 - $j) $xRight $y2 "A-DOOR" | Out-Null

    if ($ShowThreshold) {
        Add-Line $MS $xLeft  ($y1 + $j) $xLeft  ($y2 - $j) "A-FURN" | Out-Null
        Add-Line $MS $xRight ($y1 + $j) $xRight ($y2 - $j) "A-FURN" | Out-Null
    }

    if ($Swing -eq "LEFT") {
        $hx = $xLeft
        if ($Hinge -eq "BOT") {
            $hy = $y1 + $j
            Add-Rect $MS ($hx - $L) $hy $hx ($hy + $lt) "A-DOOR" | Out-Null
            Add-Arc  $MS $hx $hy $L 90 180 "A-GLAZ" | Out-Null
        } else {
            $hy = $y2 - $j
            Add-Rect $MS ($hx - $L) ($hy - $lt) $hx $hy "A-DOOR" | Out-Null
            Add-Arc  $MS $hx $hy $L 180 270 "A-GLAZ" | Out-Null
        }
    } else {
        $hx = $xRight
        if ($Hinge -eq "BOT") {
            $hy = $y1 + $j
            Add-Rect $MS $hx $hy ($hx + $L) ($hy + $lt) "A-DOOR" | Out-Null
            Add-Arc  $MS $hx $hy $L 0 90 "A-GLAZ" | Out-Null
        } else {
            $hy = $y2 - $j
            Add-Rect $MS $hx ($hy - $lt) ($hx + $L) $hy "A-DOOR" | Out-Null
            Add-Arc  $MS $hx $hy $L 270 360 "A-GLAZ" | Out-Null
        }
    }

    if ($Tag -ne "") {
        $tx = if ($Swing -eq "LEFT") { $xRight + 0.36 } else { $xLeft - 0.36 }
        $ty = ($y1 + $y2) * 0.5
        Add-TagBadge $MS $tx $ty $Tag 0.24
    }
}

function Add-ArchDoubleDoorH {
    param(
        $MS, [double]$x1, [double]$x2, [double]$yBot, [double]$yTop,
        [string]$Swing = "UP", [bool]$ShowThreshold = $true, [string]$Tag = ""
    )
    $j = 0.05; $lt = 0.045
    $L = (($x2 - $x1) - 2.0 * $j) * 0.5
    if ($L -lt 0.30) { return }

    Add-HatchRect $MS $x1 $yBot ($x1 + $j) $yTop "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS $x1 $yBot ($x1 + $j) $yTop "A-DOOR" | Out-Null
    Add-HatchRect $MS ($x2 - $j) $yBot $x2 $yTop "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS ($x2 - $j) $yBot $x2 $yTop "A-DOOR" | Out-Null

    if ($ShowThreshold) {
        Add-Line $MS ($x1 + $j) $yBot ($x2 - $j) $yBot "A-FURN" | Out-Null
        Add-Line $MS ($x1 + $j) $yTop ($x2 - $j) $yTop "A-FURN" | Out-Null
    }

    $hxL = $x1 + $j; $hxR = $x2 - $j
    if ($Swing -eq "UP") {
        $hy = $yTop
        Add-Rect $MS $hxL $hy ($hxL + $lt) ($hy + $L) "A-DOOR" | Out-Null
        Add-Arc  $MS $hxL $hy $L 0 90 "A-GLAZ" | Out-Null
        Add-Rect $MS ($hxR - $lt) $hy $hxR ($hy + $L) "A-DOOR" | Out-Null
        Add-Arc  $MS $hxR $hy $L 90 180 "A-GLAZ" | Out-Null
    } else {
        $hy = $yBot
        Add-Rect $MS $hxL ($hy - $L) ($hxL + $lt) $hy "A-DOOR" | Out-Null
        Add-Arc  $MS $hxL $hy $L 270 360 "A-GLAZ" | Out-Null
        Add-Rect $MS ($hxR - $lt) ($hy - $L) $hxR $hy "A-DOOR" | Out-Null
        Add-Arc  $MS $hxR $hy $L 180 270 "A-GLAZ" | Out-Null
    }

    if ($Tag -ne "") {
        $tx = ($x1 + $x2) * 0.5
        $ty = if ($Swing -eq "UP") { $yBot - 0.38 } else { $yTop + 0.38 }
        Add-TagBadge $MS $tx $ty $Tag 0.25
    }
}

function Add-ArchDoubleDoorV {
    # Vertical Wall spanning xLeft..xRight, exact wall opening y1..y2
    # Swing = "LEFT" (-X) or "RIGHT" (+X)
    param(
        $MS, [double]$xLeft, [double]$xRight, [double]$y1, [double]$y2,
        [string]$Swing = "LEFT", [bool]$ShowThreshold = $true, [string]$Tag = ""
    )
    $j = 0.05; $lt = 0.045
    $L = (($y2 - $y1) - 2.0 * $j) * 0.5
    if ($L -lt 0.30) { return }

    Add-HatchRect $MS $xLeft $y1 $xRight ($y1 + $j) "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS $xLeft $y1 $xRight ($y1 + $j) "A-DOOR" | Out-Null
    Add-HatchRect $MS $xLeft ($y2 - $j) $xRight $y2 "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS $xLeft ($y2 - $j) $xRight $y2 "A-DOOR" | Out-Null

    if ($ShowThreshold) {
        Add-Line $MS $xLeft  ($y1 + $j) $xLeft  ($y2 - $j) "A-FURN" | Out-Null
        Add-Line $MS $xRight ($y1 + $j) $xRight ($y2 - $j) "A-FURN" | Out-Null
    }

    $hyB = $y1 + $j; $hyT = $y2 - $j
    if ($Swing -eq "LEFT") {
        $hx = $xLeft
        Add-Rect $MS ($hx - $L) $hyB $hx ($hyB + $lt) "A-DOOR" | Out-Null
        Add-Arc  $MS $hx $hyB $L 90 180 "A-GLAZ" | Out-Null
        Add-Rect $MS ($hx - $L) ($hyT - $lt) $hx $hyT "A-DOOR" | Out-Null
        Add-Arc  $MS $hx $hyT $L 180 270 "A-GLAZ" | Out-Null
    } else {
        $hx = $xRight
        Add-Rect $MS $hx $hyB ($hx + $L) ($hyB + $lt) "A-DOOR" | Out-Null
        Add-Arc  $MS $hx $hyB $L 0 90 "A-GLAZ" | Out-Null
        Add-Rect $MS $hx ($hyT - $lt) ($hx + $L) $hyT "A-DOOR" | Out-Null
        Add-Arc  $MS $hx $hyT $L 270 360 "A-GLAZ" | Out-Null
    }

    if ($Tag -ne "") {
        $tx = if ($Swing -eq "LEFT") { $xRight + 0.38 } else { $xLeft - 0.38 }
        $ty = ($y1 + $y2) * 0.5
        Add-TagBadge $MS $tx $ty $Tag 0.25
    }
}

function Add-ArchWindowH {
    # Architectural Aluminum Thermal-Break Window with Jambs, Mullions & Double Low-E Glazing
    param($MS, [double]$x1, [double]$x2, [double]$yBot, [double]$yTop, [string]$Layer = "A-GLAZ")
    $j = 0.06; $ym = ($yBot + $yTop) * 0.5
    # Outer wall sill & interior sill lines
    Add-Line $MS $x1 $yBot $x2 $yBot "A-WALL" | Out-Null
    Add-Line $MS $x1 $yTop $x2 $yTop "A-WALL" | Out-Null
    # Left & Right 6cm aluminum jamb profiles
    Add-Rect $MS $x1 ($ym - 0.045) ($x1 + $j) ($ym + 0.045) $Layer | Out-Null
    Add-Rect $MS ($x2 - $j) ($ym - 0.045) $x2 ($ym + 0.045) $Layer | Out-Null
    # Double glass pane lines
    Add-Line $MS ($x1 + $j) ($ym - 0.025) ($x2 - $j) ($ym - 0.025) $Layer | Out-Null
    Add-Line $MS ($x1 + $j) ($ym + 0.025) ($x2 - $j) ($ym + 0.025) $Layer | Out-Null
    # Intermediate vertical mullions if width > 1.8m
    $span = $x2 - $x1
    if ($span -gt 1.80) {
        $divs = [int][Math]::Ceiling($span / 1.25)
        for ($k = 1; $k -lt $divs; $k++) {
            $mx = $x1 + $span * ($k / $divs)
            Add-Rect $MS ($mx - 0.025) ($ym - 0.04) ($mx + 0.025) ($ym + 0.04) $Layer | Out-Null
        }
    }
}

function Add-ArchWindowV {
    param($MS, [double]$xLeft, [double]$xRight, [double]$y1, [double]$y2, [string]$Layer = "A-GLAZ")
    $j = 0.06; $xm = ($xLeft + $xRight) * 0.5
    Add-Line $MS $xLeft  $y1 $xLeft  $y2 "A-WALL" | Out-Null
    Add-Line $MS $xRight $y1 $xRight $y2 "A-WALL" | Out-Null
    Add-Rect $MS ($xm - 0.045) $y1 ($xm + 0.045) ($y1 + $j) $Layer | Out-Null
    Add-Rect $MS ($xm - 0.045) ($y2 - $j) ($xm + 0.045) $y2 $Layer | Out-Null
    Add-Line $MS ($xm - 0.025) ($y1 + $j) ($xm - 0.025) ($y2 - $j) $Layer | Out-Null
    Add-Line $MS ($xm + 0.025) ($y1 + $j) ($xm + 0.025) ($y2 - $j) $Layer | Out-Null
    $span = $y2 - $y1
    if ($span -gt 1.80) {
        $divs = [int][Math]::Ceiling($span / 1.25)
        for ($k = 1; $k -lt $divs; $k++) {
            $my = $y1 + $span * ($k / $divs)
            Add-Rect $MS ($xm - 0.04) ($my - 0.025) ($xm + 0.04) ($my + 0.025) $Layer | Out-Null
        }
    }
}

function Add-RollingShutterH {
    # Detailed Heavy-Duty Rolling Shutter Door with Steel Guide Channels & Slat Profile
    param($MS, [double]$x1, [double]$x2, [double]$yBot, [double]$yTop)
    $g = 0.08; $ym = ($yBot + $yTop) * 0.5
    Add-HatchRect $MS $x1 $yBot ($x1 + $g) $yTop "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS $x1 $yBot ($x1 + $g) $yTop "A-DOOR" | Out-Null
    Add-HatchRect $MS ($x2 - $g) $yBot $x2 $yTop "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS ($x2 - $g) $yBot $x2 $yTop "A-DOOR" | Out-Null
    # Double dashed/solid shutter track + rolling drum box on interior face
    Add-Rect $MS ($x1 + $g) ($ym - 0.04) ($x2 - $g) ($ym + 0.04) "A-DOOR" | Out-Null
    Add-Line $MS ($x1 + $g) $ym ($x2 - $g) $ym "A-DOOR" | Out-Null
    Add-Rect $MS ($x1 + $g) $yTop ($x2 - $g) ($yTop + 0.22) "A-SITE-SETB" 0 0.5 | Out-Null # Overhead shutter drum dashed
}

function Add-RollingShutterV {
    # Vertical Heavy-Duty Rolling Shutter Door with Steel Guide Channels & Slat Profile
    param($MS, [double]$xLeft, [double]$xRight, [double]$y1, [double]$y2)
    $g = 0.08; $xm = ($xLeft + $xRight) * 0.5
    Add-HatchRect $MS $xLeft $y1 $xRight ($y1 + $g) "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS $xLeft $y1 $xRight ($y1 + $g) "A-DOOR" | Out-Null
    Add-HatchRect $MS $xLeft ($y2 - $g) $xRight $y2 "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS $xLeft ($y2 - $g) $xRight $y2 "A-DOOR" | Out-Null
    Add-Rect $MS ($xm - 0.04) ($y1 + $g) ($xm + 0.04) ($y2 - $g) "A-DOOR" | Out-Null
    Add-Line $MS $xm ($y1 + $g) $xm ($y2 - $g) "A-DOOR" | Out-Null
    Add-Rect $MS $xRight ($y1 + $g) ($xRight + 0.22) ($y2 - $g) "A-SITE-SETB" 0 0.5 | Out-Null
}

# ==============================================================================
# V1.4 V6-GRADE ARCHITECTURAL ASSEMBLIES (GATES, TELESCOPIC ELEVATOR,
# 3D-CONSISTENT CLOSED-SPINE STAIRCASE & ADA RAMP WITH LANDINGS + HANDRAILS)
# ==============================================================================

function Draw-SlidingGlassDoorH {
    # Architectural Multi-Track Sliding Glass Terrace/Balcony Door (2 or 3 staggered low-E glass leaves + slide arrows!)
    param($MS, [double]$x1, [double]$x2, [double]$y1, [double]$y2)
    $j = 0.06; $ym = ($y1 + $y2) * 0.5; $span = ($x2 - $x1) - 2.0 * $j
    if ($span -lt 0.60) { return }
    # Aluminum thermal-break jambs & sill track lines
    Add-HatchRect $MS $x1 $y1 ($x1 + $j) $y2 "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS $x1 $y1 ($x1 + $j) $y2 "A-GLAZ" | Out-Null
    Add-HatchRect $MS ($x2 - $j) $y1 $x2 $y2 "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS ($x2 - $j) $y1 $x2 $y2 "A-GLAZ" | Out-Null
    Add-Line $MS ($x1 + $j) $y1 ($x2 - $j) $y1 "A-WALL" | Out-Null
    Add-Line $MS ($x1 + $j) $y2 ($x2 - $j) $y2 "A-WALL" | Out-Null
    # Overlapping staggered glass panels (3-track if >= 2.8m, else 2-track)
    $nP = if ($span -ge 2.80) { 3 } else { 2 }
    $pW = ($span / [double]$nP) + 0.04
    for ($p = 0; $p -lt $nP; $p++) {
        $px1 = ($x1 + $j) + $p * ($span / [double]$nP) - $(if ($p -gt 0) { 0.02 } else { 0.0 })
        $px2 = [Math]::Min($x2 - $j, $px1 + $pW)
        $offY = if (($p % 2) -eq 0) { -0.032 } else { 0.032 }
        Add-Rect $MS $px1 ($ym + $offY - 0.022) $px2 ($ym + $offY + 0.022) "A-GLAZ" 0.015 | Out-Null
        Add-Line $MS ($px1 + 0.04) ($ym + $offY) ($px2 - 0.04) ($ym + $offY) "A-GLAZ" | Out-Null
    }
    # Subtle slide-direction arrow on operable leaf
    $ax1 = $x1 + $j + $span * 0.14; $ax2 = $x1 + $j + $span * 0.42; $ay = $ym - 0.14
    Add-Line $MS $ax1 $ay $ax2 $ay "A-GLAZ" | Out-Null
    Add-Line $MS $ax2 $ay ($ax2 - 0.10) ($ay + 0.05) "A-GLAZ" | Out-Null
    Add-Line $MS $ax2 $ay ($ax2 - 0.10) ($ay - 0.05) "A-GLAZ" | Out-Null
}

function Draw-SlidingGlassDoorV {
    param($MS, [double]$x1, [double]$x2, [double]$y1, [double]$y2)
    $j = 0.06; $xm = ($x1 + $x2) * 0.5; $span = ($y2 - $y1) - 2.0 * $j
    if ($span -lt 0.60) { return }
    Add-HatchRect $MS $x1 $y1 $x2 ($y1 + $j) "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS $x1 $y1 $x2 ($y1 + $j) "A-GLAZ" | Out-Null
    Add-HatchRect $MS $x1 ($y2 - $j) $x2 $y2 "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS $x1 ($y2 - $j) $x2 $y2 "A-GLAZ" | Out-Null
    Add-Line $MS $x1 ($y1 + $j) $x1 ($y2 - $j) "A-WALL" | Out-Null
    Add-Line $MS $x2 ($y1 + $j) $x2 ($y2 - $j) "A-WALL" | Out-Null
    $nP = if ($span -ge 2.80) { 3 } else { 2 }
    $pH = ($span / [double]$nP) + 0.04
    for ($p = 0; $p -lt $nP; $p++) {
        $py1 = ($y1 + $j) + $p * ($span / [double]$nP) - $(if ($p -gt 0) { 0.02 } else { 0.0 })
        $py2 = [Math]::Min($y2 - $j, $py1 + $pH)
        $offX = if (($p % 2) -eq 0) { -0.032 } else { 0.032 }
        Add-Rect $MS ($xm + $offX - 0.022) $py1 ($xm + $offX + 0.022) $py2 "A-GLAZ" 0.015 | Out-Null
        Add-Line $MS ($xm + $offX) ($py1 + 0.04) ($xm + $offX) ($py2 - 0.04) "A-GLAZ" | Out-Null
    }
    $ay1 = $y1 + $j + $span * 0.14; $ay2 = $y1 + $j + $span * 0.42; $ax = $xm - 0.14
    Add-Line $MS $ax $ay1 $ax $ay2 "A-GLAZ" | Out-Null
    Add-Line $MS $ax $ay2 ($ax + 0.05) ($ay2 - 0.10) "A-GLAZ" | Out-Null
    Add-Line $MS $ax $ay2 ($ax - 0.05) ($ay2 - 0.10) "A-GLAZ" | Out-Null
}

function Draw-EntryStepsH {
    # Exterior Entrance Porch Steps (3 risers + landing + UP arrow) on a horizontal facade wall
    # Side = "DOWN" (-Y exterior, South street) or "UP" (+Y exterior, North street)
    param($MS, [double]$x1, [double]$x2, [double]$yWall, [string]$Side = "DOWN", [int]$Steps = 3)
    $sx1 = $x1 - 0.35; $sx2 = $x2 + 0.35; $tread = 0.32; $land = 0.65
    $totD = $land + ($Steps * $tread)
    $xm = ($sx1 + $sx2) * 0.5
    if ($Side -eq "DOWN") {
        $yOut = $yWall - $totD
        Add-Rect $MS $sx1 $yOut $sx2 $yWall "A-STAIR" 0.02 | Out-Null
        for ($i = 1; $i -le $Steps; $i++) {
            $ty = $yOut + $i * $tread
            Add-Line $MS $sx1 $ty $sx2 $ty "A-STAIR" | Out-Null
        }
        Add-ArrowLine $MS $xm ($yOut + 0.08) $xm ($yOut + $Steps * $tread + 0.28) "A-STAIR" 0.16
        Add-Label $MS ($xm + 0.42) ($yOut + $Steps * $tread * 0.5) "UP" 0.11 0.5 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    } else {
        $yOut = $yWall + $totD
        Add-Rect $MS $sx1 $yWall $sx2 $yOut "A-STAIR" 0.02 | Out-Null
        for ($i = 1; $i -le $Steps; $i++) {
            $ty = $yOut - $i * $tread
            Add-Line $MS $sx1 $ty $sx2 $ty "A-STAIR" | Out-Null
        }
        Add-ArrowLine $MS $xm ($yOut - 0.08) $xm ($yOut - $Steps * $tread - 0.28) "A-STAIR" 0.16
        Add-Label $MS ($xm + 0.42) ($yOut - $Steps * $tread * 0.5) "UP" 0.11 0.5 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    }
}

function Draw-EntryStepsV {
    # Exterior Entrance Porch Steps on a vertical facade wall (Side = "LEFT" or "RIGHT")
    param($MS, [double]$xWall, [double]$y1, [double]$y2, [string]$Side = "LEFT", [int]$Steps = 3)
    $sy1 = $y1 - 0.35; $sy2 = $y2 + 0.35; $tread = 0.32; $land = 0.65
    $totD = $land + ($Steps * $tread)
    $ym = ($sy1 + $sy2) * 0.5
    if ($Side -eq "LEFT") {
        $xOut = $xWall - $totD
        Add-Rect $MS $xOut $sy1 $xWall $sy2 "A-STAIR" 0.02 | Out-Null
        for ($i = 1; $i -le $Steps; $i++) {
            $tx = $xOut + $i * $tread
            Add-Line $MS $tx $sy1 $tx $sy2 "A-STAIR" | Out-Null
        }
        Add-ArrowLine $MS ($xOut + 0.08) $ym ($xOut + $Steps * $tread + 0.28) $ym "A-STAIR" 0.16
        Add-Label $MS ($xOut + $Steps * $tread * 0.5) ($ym + 0.38) "UP" 0.11 0.5 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    } else {
        $xOut = $xWall + $totD
        Add-Rect $MS $xWall $sy1 $xOut $sy2 "A-STAIR" 0.02 | Out-Null
        for ($i = 1; $i -le $Steps; $i++) {
            $tx = $xOut - $i * $tread
            Add-Line $MS $tx $sy1 $tx $sy2 "A-STAIR" | Out-Null
        }
        Add-ArrowLine $MS ($xOut - 0.08) $ym ($xOut - $Steps * $tread - 0.28) $ym "A-STAIR" 0.16
        Add-Label $MS ($xOut - $Steps * $tread * 0.5) ($ym + 0.38) "UP" 0.11 0.5 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    }
}

function Draw-SlidingGateH {
    param($MS, [double]$x1, [double]$x2, [double]$y1, [double]$y2)
    $ym = ($y1 + $y2) * 0.5; $j = 0.06
    Add-HatchRect $MS $x1 $y1 ($x1 + $j) $y2 "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS $x1 $y1 ($x1 + $j) $y2 "A-DOOR" | Out-Null
    Add-HatchRect $MS ($x2 - $j) $y1 $x2 $y2 "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS ($x2 - $j) $y1 $x2 $y2 "A-DOOR" | Out-Null
    Add-Line $MS ($x1 + $j) $y1 ($x2 - $j) $y1 "A-FURN" | Out-Null
    Add-Line $MS ($x1 + $j) $y2 ($x2 - $j) $y2 "A-FURN" | Out-Null
    Add-Rect $MS ($x1 + $j) ($ym - 0.04) ($x2 - $j) ($ym + 0.04) "A-DOOR" 0.02 | Out-Null
    $span = $x2 - $x1
    $ax1 = $x1 + $span * 0.24; $ax2 = $x2 - $span * 0.24; $ay = $y2 + 0.25
    Add-Line $MS $ax1 $ay $ax2 $ay "A-DOOR" | Out-Null
    Add-Line $MS $ax2 $ay ($ax2 - 0.24) ($ay + 0.13) "A-DOOR" | Out-Null
    Add-Line $MS $ax2 $ay ($ax2 - 0.24) ($ay - 0.13) "A-DOOR" | Out-Null
}

function Draw-SlidingGateV {
    param($MS, [double]$x1, [double]$x2, [double]$y1, [double]$y2)
    $xm = ($x1 + $x2) * 0.5; $j = 0.06
    Add-HatchRect $MS $x1 $y1 $x2 ($y1 + $j) "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS $x1 $y1 $x2 ($y1 + $j) "A-DOOR" | Out-Null
    Add-HatchRect $MS $x1 ($y2 - $j) $x2 $y2 "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
    Add-Rect      $MS $x1 ($y2 - $j) $x2 $y2 "A-DOOR" | Out-Null
    Add-Line $MS $x1 ($y1 + $j) $x1 ($y2 - $j) "A-FURN" | Out-Null
    Add-Line $MS $x2 ($y1 + $j) $x2 ($y2 - $j) "A-FURN" | Out-Null
    Add-Rect $MS ($xm - 0.04) ($y1 + $j) ($xm + 0.04) ($y2 - $j) "A-DOOR" 0.02 | Out-Null
    $span = $y2 - $y1
    $ay1 = $y1 + $span * 0.24; $ay2 = $y2 - $span * 0.24; $ax = $x2 + 0.25
    Add-Line $MS $ax $ay1 $ax $ay2 "A-DOOR" | Out-Null
    Add-Line $MS $ax $ay2 ($ax + 0.13) ($ay2 - 0.24) "A-DOOR" | Out-Null
    Add-Line $MS $ax $ay2 ($ax - 0.13) ($ay2 - 0.24) "A-DOOR" | Out-Null
}

function Draw-SpecElevator {
    param($MS, $El, [double]$ox, [double]$oy)
    if ($null -eq $El) { return }
    # 1. Telescopic double-panel sliding doors if door_opening is defined
    if ($null -ne $El.PSObject.Properties['door_opening'] -and $null -ne $El.door_opening) {
        $eo = $El.door_opening
        $dxL = $ox + [double]$eo.x1; $dxR = $ox + [double]$eo.x2
        $dy1 = $oy + [double]$eo.y1; $dy2 = $oy + [double]$eo.y2
        if ([string]$eo.orientation -eq "H") {
            Add-HatchRect $MS ($dxL - 0.05) $dy1 $dxL $dy2 "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
            Add-HatchRect $MS $dxR $dy1 ($dxR + 0.05) $dy2 "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
            Add-Line $MS $dxL $dy1 $dxR $dy1 "A-FURN" | Out-Null
            Add-Line $MS $dxL $dy2 $dxR $dy2 "A-FURN" | Out-Null
            $xm = ($dxL + $dxR) * 0.5
            Add-Rect $MS $dxL ($dy1 + 0.03) ($xm + 0.03) ($dy1 + 0.08) "A-DOOR" | Out-Null
            Add-Rect $MS ($xm - 0.03) ($dy1 + 0.11) $dxR ($dy1 + 0.16) "A-DOOR" | Out-Null
        } else {
            Add-HatchRect $MS $dxL ($dy1 - 0.05) $dxR $dy1 "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
            Add-HatchRect $MS $dxL $dy2 $dxR ($dy2 + 0.05) "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
            Add-Line $MS $dxL $dy1 $dxL $dy2 "A-FURN" | Out-Null
            Add-Line $MS $dxR $dy1 $dxR $dy2 "A-FURN" | Out-Null
            $ym = ($dy1 + $dy2) * 0.5
            Add-Rect $MS ($dxL + 0.03) $dy1 ($dxL + 0.08) ($ym + 0.03) "A-DOOR" | Out-Null
            Add-Rect $MS ($dxL + 0.10) ($ym - 0.03) ($dxL + 0.15) $dy2 "A-DOOR" | Out-Null
        }
    }
    # 2. Elevator Cab, X-brace, Counterweight & Label
    if ($null -ne $El.PSObject.Properties['cab'] -and $null -ne $El.cab) {
        $c = $El.cab
        $cx1 = $ox + [double]$c.x1; $cy1 = $oy + [double]$c.y1
        $cx2 = $ox + [double]$c.x2; $cy2 = $oy + [double]$c.y2
        Add-Rect $MS $cx1 $cy1 $cx2 $cy2 "A-STAIR" | Out-Null
        Add-Rect $MS ($cx1 + 0.05) ($cy1 + 0.05) ($cx2 - 0.05) ($cy2 - 0.05) "A-FURN" | Out-Null
        Add-Line $MS ($cx1 + 0.05) ($cy1 + 0.05) ($cx2 - 0.05) ($cy2 - 0.05) "A-FURN" | Out-Null
        Add-Line $MS ($cx1 + 0.05) ($cy2 - 0.05) ($cx2 - 0.05) ($cy1 + 0.05) "A-FURN" | Out-Null
        if ($null -ne $El.PSObject.Properties['counterweight'] -and $null -ne $El.counterweight) {
            $cw = $El.counterweight
            Add-HatchRect $MS ($ox + [double]$cw.x1) ($oy + [double]$cw.y1) ($ox + [double]$cw.x2) ($oy + [double]$cw.y2) "SOLID" 1.0 0.0 "A-COLS-PATT" | Out-Null
            Add-Rect      $MS ($ox + [double]$cw.x1) ($oy + [double]$cw.y1) ($ox + [double]$cw.x2) ($oy + [double]$cw.y2) "A-STAIR" | Out-Null
        }
        $wCab = [Math]::Max($cx2 - $cx1, $cy2 - $cy1); $dCab = [Math]::Min($cx2 - $cx1, $cy2 - $cy1)
        Add-Label $MS (($cx1 + $cx2) * 0.5) (($cy1 + $cy2) * 0.5) ("ADA ELEV\P{0:N2}x{1:N2}" -f $wCab, $dCab) 0.14 ([Math]::Max(0.95, ($cx2 - $cx1) - 0.10)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    }
}

function Draw-SpecStair {
    param($MS, $St, [double]$ox, [double]$oy, [bool]$IsGround = $true, [string]$LabelText = "1-HR CLOSED STAIR")
    # V6 3D-CONSISTENT CLOSED-SPINE STAIRCASE (solid lower treads -> 45-deg cut -> dashed upper treads + handrails!)
    if ($null -eq $St -or $null -eq $St.flights -or @($St.flights).Count -eq 0) { return }
    $flts = @($St.flights)
    $totR = if ($null -ne $St.PSObject.Properties['total_risers'] -and $null -ne $St.total_risers) { [int]$St.total_risers } else { 24 }
    $ec   = $St.enclosure_clear

    if ($flts.Count -ge 2) {
        $f0 = $flts[0]; $f1 = $flts[1]
        $isHoriz = (([double]$f0.x2 - [double]$f0.x1) -gt ([double]$f0.y2 - [double]$f0.y1))
        $tread = if ($null -ne $f0.PSObject.Properties['tread_m'] -and [double]$f0.tread_m -gt 0.1) { [double]$f0.tread_m } else { 0.28 }

        if (-not $isHoriz) {
            # Standard Y-running U-shaped closed-spine staircase (order left/right by X)
            $sortedF = @($flts | Sort-Object { [double]$_.x1 })
            $fL = $sortedF[0]; $fR = $sortedF[1]
            $sx1 = $ox + [double]$fL.x1; $sm1 = $ox + [double]$fL.x2
            $sm2 = $ox + [double]$fR.x1; $sx2 = $ox + [double]$fR.x2
            $sy1 = $oy + [double]$fL.y1; $sy2 = $oy + [double]$fL.y2
            $ecTop = if ($null -ne $ec) { $oy + [double]$ec.y2 } else { $sy2 + 1.25 }
            $ecBot = if ($null -ne $ec) { $oy + [double]$ec.y1 } else { $sy1 - 1.25 }
            $nT = [Math]::Max(6, [int][Math]::Round(($sy2 - $sy1) / $tread))
            $stepY = ($sy2 - $sy1) / [double]$nT
            $cutIdx = [int][Math]::Min($nT - 2, [Math]::Max(4, [Math]::Floor($nT * 0.62)))
            $lx = ($sx1 + $sm1) * 0.5; $rx = ($sm2 + $sx2) * 0.5
            $my = ($sy2 + $ecTop) * 0.5
            $turnY = $my - 0.18
            $cutY1 = $sy1 + ($cutIdx - 0.5) * $stepY
            $cutY2 = $sy1 + ($cutIdx + 1.0) * $stepY
            $cutMid = ($cutY1 + $cutY2) * 0.5

            if ($IsGround) {
                for ($i = 0; $i -le $nT; $i++) {
                    $ty = $sy1 + $i * $stepY
                    if ($i -le $cutIdx) { Add-Line $MS $sm2 $ty $sx2 $ty "A-STAIR" | Out-Null }
                    else                { Add-Line $MS $sm2 $ty $sx2 $ty "A-SECT-BEYD" 0.6 | Out-Null }
                    Add-Line $MS $sx1 $ty $sm1 $ty "A-SECT-BEYD" 0.6 | Out-Null
                }
                # 45-deg double cut break line on RIGHT UP flight
                Add-Line $MS ($sm2 - 0.04) $cutY1 ($sx2 + 0.04) $cutY2 "A-ANNO-TEXT" | Out-Null
                Add-Line $MS ($sm2 - 0.04) ($cutY1 + 0.12) ($sx2 + 0.04) ($cutY2 + 0.12) "A-ANNO-TEXT" | Out-Null
                Add-Circle $MS $rx $sy1 0.07 "A-STAIR" | Out-Null
                Add-Line $MS $rx $sy1 $rx $cutMid "A-STAIR" | Out-Null
                Add-Line $MS $rx $cutMid ($rx - 0.13) ($cutMid - 0.22) "A-STAIR" | Out-Null
                Add-Line $MS $rx $cutMid ($rx + 0.13) ($cutMid - 0.22) "A-STAIR" | Out-Null
                Add-Line $MS $rx ($cutMid + 0.12) $rx $turnY "A-SECT-BEYD" 0.6 | Out-Null
                Add-Line $MS $rx $turnY $lx $turnY "A-SECT-BEYD" 0.6 | Out-Null
                Add-Line $MS $lx $turnY $lx $sy1 "A-SECT-BEYD" 0.6 | Out-Null
                $lblBotY = if (($sy1 - $ecBot) -ge 0.55) { $sy1 - 0.28 } else { $sy1 + 0.35 }
                Add-Label $MS $rx $lblBotY "UP ($($totR)R)" 0.15 1.15 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
                Add-Label $MS $lx (($sy1 + $sy2) * 0.5) "ABOVE" 0.13 1.05 "A-SECT-BEYD" "ARCH_EN" 5 | Out-Null
            } else {
                for ($i = 0; $i -le $nT; $i++) {
                    $ty = $sy1 + $i * $stepY
                    Add-Line $MS $sx1 $ty $sm1 $ty "A-STAIR" | Out-Null
                    if ($i -le $cutIdx) { Add-Line $MS $sm2 $ty $sx2 $ty "A-STAIR" | Out-Null }
                    else                { Add-Line $MS $sm2 $ty $sx2 $ty "A-SECT-BEYD" 0.6 | Out-Null }
                }
                Add-Line $MS ($sm2 - 0.04) $cutY1 ($sx2 + 0.04) $cutY2 "A-ANNO-TEXT" | Out-Null
                Add-Line $MS ($sm2 - 0.04) ($cutY1 + 0.12) ($sx2 + 0.04) ($cutY2 + 0.12) "A-ANNO-TEXT" | Out-Null
                Add-Line $MS $lx $sy1 $lx $turnY "A-STAIR" | Out-Null
                Add-Line $MS $lx $turnY $rx $turnY "A-STAIR" | Out-Null
                $dnArrY = $sy1 + ($sy2 - $sy1) * 0.58
                Add-Line $MS $lx $dnArrY ($lx - 0.13) ($dnArrY - 0.22) "A-STAIR" | Out-Null
                Add-Line $MS $lx $dnArrY ($lx + 0.13) ($dnArrY - 0.22) "A-STAIR" | Out-Null
                Add-Circle $MS $rx $sy1 0.07 "A-STAIR" | Out-Null
                Add-Line $MS $rx $sy1 $rx $cutMid "A-STAIR" | Out-Null
                Add-Line $MS $rx $cutMid ($rx - 0.13) ($cutMid - 0.22) "A-STAIR" | Out-Null
                Add-Line $MS $rx $cutMid ($rx + 0.13) ($cutMid - 0.22) "A-STAIR" | Out-Null
                $lblBotY = if (($sy1 - $ecBot) -ge 0.55) { $sy1 - 0.28 } else { $sy1 + 0.35 }
                Add-Label $MS $lx $lblBotY "DN" 0.16 0.8 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
                Add-Label $MS $rx $lblBotY "UP" 0.16 0.8 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
            }
            # Crisp inner stair handrail lines along stair well
            Add-Line $MS ($sm1 - 0.05) $sy1 ($sm1 - 0.05) $sy2 "A-DOOR" | Out-Null
            Add-Line $MS ($sm2 + 0.05) $sy1 ($sm2 + 0.05) $sy2 "A-DOOR" | Out-Null
            Add-Label $MS (($sx1 + $sx2) * 0.5) ($my + 0.22) $LabelText 0.15 ([Math]::Max(1.6, ($sx2 - $sx1) - 0.1)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
            return
        }
    }

    # Generic fallback (X-running or 1-flight stair)
    $tread = if ($null -ne $flts[0].PSObject.Properties['tread_m'] -and [double]$flts[0].tread_m -gt 0.1) { [double]$flts[0].tread_m } else { 0.28 }
    $fIdx = 0
    foreach ($flt in $flts) {
        $fx1 = $ox + [double]$flt.x1; $fy1 = $oy + [double]$flt.y1
        $fx2 = $ox + [double]$flt.x2; $fy2 = $oy + [double]$flt.y2
        $isH = (($fx2 - $fx1) -gt ($fy2 - $fy1))
        if ($isH) {
            $nT = [Math]::Max(1, [int][Math]::Round(($fx2 - $fx1) / $tread))
            for ($ti = 0; $ti -le $nT; $ti++) {
                $tx = $fx1 + $ti * (($fx2 - $fx1) / [double]$nT)
                $lay = if ($IsGround -and ($fIdx -gt 0 -or $ti -gt [int]($nT * 0.62))) { "A-SECT-BEYD" } else { "A-STAIR" }
                Add-Line $MS $tx $fy1 $tx $fy2 $lay | Out-Null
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
            Add-ArrowLine $MS $mx $fy1 $mx $fy2 "A-STAIR" 0.22
        }
        $fIdx++
    }
    if ($null -ne $ec) {
        Add-Label $MS ($ox + ([double]$ec.x1 + [double]$ec.x2) * 0.5) ($oy + [double]$ec.y2 - 0.45) ("$LabelText ($($totR)R)") 0.15 ([Math]::Max(1.6, [double]$ec.x2 - [double]$ec.x1 - 0.1)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    }
}

function Draw-SpecRamp {
    param($MS, $Rmp, [double]$ox, [double]$oy)
    # V6 ADA 1:12 Ramp with bottom landing, top landing, dual handrails & elevation callouts!
    if ($null -eq $Rmp) { return }
    $rx1 = $ox + [double]$Rmp.x1; $ry1 = $oy + [double]$Rmp.y1
    $rx2 = $ox + [double]$Rmp.x2; $ry2 = $oy + [double]$Rmp.y2
    $rise = if ($null -ne $Rmp.PSObject.Properties['rise_m'] -and $null -ne $Rmp.rise_m) { [double]$Rmp.rise_m } else { 0.30 }
    $isX  = ([string]$Rmp.run_axis -eq "X")

    if ($null -ne $Rmp.PSObject.Properties['bot_landing'] -and $null -ne $Rmp.bot_landing) {
        $bl = $Rmp.bot_landing
        Add-Rect  $MS ($ox + [double]$bl.x1) ($oy + [double]$bl.y1) ($ox + [double]$bl.x2) ($oy + [double]$bl.y2) "A-STAIR" | Out-Null
        Add-Label $MS ($ox + ([double]$bl.x1 + [double]$bl.x2) * 0.5) ($oy + [double]$bl.y1 + 0.34) "LAND.\P+0.00" 0.11 ([Math]::Max(0.95, ([double]$bl.x2 - [double]$bl.x1) - 0.1)) "A-ANNO-TEXT" "ARCH_EN" 5 | Out-Null
    }
    if ($null -ne $Rmp.PSObject.Properties['top_landing'] -and $null -ne $Rmp.top_landing) {
        $tl = $Rmp.top_landing
        Add-Rect  $MS ($ox + [double]$tl.x1) ($oy + [double]$tl.y1) ($ox + [double]$tl.x2) ($oy + [double]$tl.y2) "A-STAIR" | Out-Null
        Add-Label $MS ($ox + ([double]$tl.x1 + [double]$tl.x2) * 0.5) ($oy + [double]$tl.y1 + 0.34) ("LAND.\P+{0:N2}" -f $rise) 0.11 ([Math]::Max(0.95, ([double]$tl.x2 - [double]$tl.x1) - 0.1)) "A-ANNO-TEXT" "ARCH_EN" 5 | Out-Null
    }
    Add-Rect $MS $rx1 $ry1 $rx2 $ry2 "A-STAIR" | Out-Null
    if ($isX) {
        # Dual handrails along top/bottom edges
        Add-Line $MS $rx1 ($ry1 + 0.06) $rx2 ($ry1 + 0.06) "A-DOOR" | Out-Null
        Add-Line $MS $rx1 ($ry2 - 0.06) $rx2 ($ry2 - 0.06) "A-DOOR" | Out-Null
        $rmy = ($ry1 + $ry2) * 0.5
        Add-ArrowLine $MS ($rx1 + 0.20) $rmy ($rx2 - 0.20) $rmy "A-STAIR" 0.22
        Add-Label $MS (($rx1 + $rx2) * 0.5) ($ry1 - 0.24) ("ADA RAMP 1:12 ({0:N2}m)" -f ($rx2 - $rx1)) 0.12 ([Math]::Max(1.6, $rx2 - $rx1 + 0.4)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    } else {
        Add-Line $MS ($rx1 + 0.06) $ry1 ($rx1 + 0.06) $ry2 "A-DOOR" | Out-Null
        Add-Line $MS ($rx2 - 0.06) $ry1 ($rx2 - 0.06) $ry2 "A-DOOR" | Out-Null
        $rmx = ($rx1 + $rx2) * 0.5
        Add-ArrowLine $MS $rmx ($ry1 + 0.25) $rmx ($ry2 - 0.25) "A-STAIR" 0.22
        Add-Label $MS $rmx (($ry1 + $ry2) * 0.5) ("ADA RAMP 1:12\P({0:N2}m UP)" -f ($ry2 - $ry1)) 0.14 ([Math]::Max(1.8, $ry2 - $ry1 - 0.3)) "A-ANNO-TEXT" "ARCH_BOLD" 5 90.0 | Out-Null
    }
}

# ==============================================================================
# CALIBRATED BATHROOM FIXTURES (100% VERIFIED AT 1:20 IN cal_fixtures.pdf!)
# ==============================================================================
function Place-WallMountedToilet {
    # WallFace = "TOP" (tank against yWall, bowl points DOWN -Y, Rot=0)
    #            "LEFT" (tank against xWall, bowl points RIGHT +X, Rot=90)
    #            "BOT" (tank against yWall, bowl points UP +Y, Rot=180)
    #            "RIGHT" (tank against xWall, bowl points LEFT -X, Rot=270)
    param($MS, [double]$xOrWall, [double]$yOrWall, [string]$WallFace = "TOP", [bool]$WithADAGrabs = $false)
    $sc = 0.0215 # 0.45m wide x 0.71m deep standard metric WC
    $halfD = 16.5 * $sc + 0.02 # 0.375m from wall face to WC center (2cm realistic gap off plaster)
    switch ($WallFace) {
        "TOP"   {
            $cx = $xOrWall; $cy = $yOrWall - $halfD
            Insert-ProBlock $MS "Toilet - top" $cx $cy $sc $sc 0.0 0.0 -16.5 "A-SANR" | Out-Null
            if ($WithADAGrabs) {
                Add-Rect $MS ($cx - 0.42) ($yOrWall - 0.85) ($cx - 0.38) ($yOrWall - 0.04) "A-GLAZ" | Out-Null
                Add-Rect $MS ($cx - 0.36) ($yOrWall - 0.06) ($cx + 0.42) ($yOrWall - 0.02) "A-GLAZ" | Out-Null
            }
        }
        "LEFT"  {
            $cx = $xOrWall + $halfD; $cy = $yOrWall
            Insert-ProBlock $MS "Toilet - top" $cx $cy $sc $sc 90.0 0.0 -16.5 "A-SANR" | Out-Null
        }
        "BOT"   {
            $cx = $xOrWall; $cy = $yOrWall + $halfD
            Insert-ProBlock $MS "Toilet - top" $cx $cy $sc $sc 180.0 0.0 -16.5 "A-SANR" | Out-Null
        }
        "RIGHT" {
            $cx = $xOrWall - $halfD; $cy = $yOrWall
            Insert-ProBlock $MS "Toilet - top" $cx $cy $sc $sc 270.0 0.0 -16.5 "A-SANR" | Out-Null
        }
    }
}

function Place-VanityWithBasin {
    # Draws a CRISP HOLLOW FLUSH MARBLE VANITY COUNTER SLAB (so high-contrast oval basin + drain + faucet read 100% sharp!)
    param($MS, [double]$x1, [double]$y1, [double]$x2, [double]$y2, [string]$WallFace = "TOP", [int]$BasinCount = 1)
    Add-Rect $MS $x1 $y1 $x2 $y2 "A-SANR" 0.02 | Out-Null
    $scB = 0.0195; $scF = 0.0175

    if ($WallFace -eq "TOP") {
        Add-Line $MS $x1 ($y2 - 0.04) $x2 ($y2 - 0.04) "A-FURN" | Out-Null # Backsplash ledge
        Add-Line $MS ($x1 + 0.06) ($y2 - 0.02) ($x2 - 0.06) ($y2 - 0.02) "A-GLAZ" | Out-Null # Mirror line
        $cy = ($y1 + $y2) * 0.5 - 0.03
        for ($k = 0; $k -lt $BasinCount; $k++) {
            $cx = $x1 + ($x2 - $x1) * (($k + 0.5) / $BasinCount)
            Insert-ProBlock $MS "Sink - Oval top"       $cx $cy          $scB $scB 0.0 0.0  0.0  "A-SANR" | Out-Null
            Insert-ProBlock $MS "Faucet - Bathroom top" $cx ($cy + 0.19) $scF $scF 0.0 0.0 -1.75 "A-DOOR" | Out-Null
        }
    } elseif ($WallFace -eq "LEFT") {
        Add-Line $MS ($x1 + 0.04) $y1 ($x1 + 0.04) $y2 "A-FURN" | Out-Null
        Add-Line $MS ($x1 + 0.02) ($y1 + 0.06) ($x1 + 0.02) ($y2 - 0.06) "A-GLAZ" | Out-Null
        $cx = ($x1 + $x2) * 0.5 + 0.03
        for ($k = 0; $k -lt $BasinCount; $k++) {
            $cy = $y1 + ($y2 - $y1) * (($k + 0.5) / $BasinCount)
            Insert-ProBlock $MS "Sink - Oval top"       $cx          $cy $scB $scB 90.0 0.0  0.0  "A-SANR" | Out-Null
            Insert-ProBlock $MS "Faucet - Bathroom top" ($cx - 0.19) $cy $scF $scF 90.0 0.0 -1.75 "A-DOOR" | Out-Null
        }
    } elseif ($WallFace -eq "BOT") {
        Add-Line $MS $x1 ($y1 + 0.04) $x2 ($y1 + 0.04) "A-FURN" | Out-Null
        Add-Line $MS ($x1 + 0.06) ($y1 + 0.02) ($x2 - 0.06) ($y1 + 0.02) "A-GLAZ" | Out-Null
        $cy = ($y1 + $y2) * 0.5 + 0.03
        for ($k = 0; $k -lt $BasinCount; $k++) {
            $cx = $x1 + ($x2 - $x1) * (($k + 0.5) / $BasinCount)
            Insert-ProBlock $MS "Sink - Oval top"       $cx $cy          $scB $scB 180.0 0.0  0.0  "A-SANR" | Out-Null
            Insert-ProBlock $MS "Faucet - Bathroom top" $cx ($cy - 0.19) $scF $scF 180.0 0.0 -1.75 "A-DOOR" | Out-Null
        }
    } elseif ($WallFace -eq "RIGHT") {
        Add-Line $MS ($x2 - 0.04) $y1 ($x2 - 0.04) $y2 "A-FURN" | Out-Null
        Add-Line $MS ($x2 - 0.02) ($y1 + 0.06) ($x2 - 0.02) ($y2 - 0.06) "A-GLAZ" | Out-Null
        $cx = ($x1 + $x2) * 0.5 - 0.03
        for ($k = 0; $k -lt $BasinCount; $k++) {
            $cy = $y1 + ($y2 - $y1) * (($k + 0.5) / $BasinCount)
            Insert-ProBlock $MS "Sink - Oval top"       $cx          $cy $scB $scB 270.0 0.0  0.0  "A-SANR" | Out-Null
            Insert-ProBlock $MS "Faucet - Bathroom top" ($cx + 0.19) $cy $scF $scF 270.0 0.0 -1.75 "A-DOOR" | Out-Null
        }
    }
}

# ==============================================================================
# V2.0 BUILT-IN ARCHITECTURAL WET-ZONE & KITCHEN FIXTURE ASSEMBLIES (PURE ARCH)
# ==============================================================================
function Draw-ShowerTray {
    # Architectural Walk-In Shower Enclosure: tiled tray + glass screen + floor drain + diagonal fall lines
    param($MS, [double]$x1, [double]$y1, [double]$x2, [double]$y2, [string]$WallFace = "TOP")
    $xm = ($x1 + $x2) * 0.5; $ym = ($y1 + $y2) * 0.5
    $dx = if ($WallFace -eq "LEFT") { $x1 + ($x2 - $x1) * 0.30 } elseif ($WallFace -eq "RIGHT") { $x2 - ($x2 - $x1) * 0.30 } else { $xm }
    $dy = if ($WallFace -eq "TOP")  { $y2 - ($y2 - $y1) * 0.30 } elseif ($WallFace -eq "BOT")   { $y1 + ($y2 - $y1) * 0.30 } else { $ym }
    Add-Rect   $MS $x1 $y1 $x2 $y2 "A-SANR" 0.02 | Out-Null
    Add-Rect   $MS ($x1 + 0.05) ($y1 + 0.05) ($x2 - 0.05) ($y2 - 0.05) "A-FURN" | Out-Null
    # Diagonal tile drainage slopes to stainless drain
    Add-Line   $MS ($x1 + 0.05) ($y1 + 0.05) $dx $dy "A-FURN" | Out-Null
    Add-Line   $MS ($x2 - 0.05) ($y1 + 0.05) $dx $dy "A-FURN" | Out-Null
    Add-Line   $MS ($x1 + 0.05) ($y2 - 0.05) $dx $dy "A-FURN" | Out-Null
    Add-Line   $MS ($x2 - 0.05) ($y2 - 0.05) $dx $dy "A-FURN" | Out-Null
    Add-Circle $MS $dx $dy 0.055 "A-SANR" | Out-Null
    Add-Circle $MS $dx $dy 0.022 "A-SANR" | Out-Null
    # Frameless glass shower screen highlight on exposed side opposite wall face
    if ($WallFace -eq "TOP") {
        Add-Line $MS $x1 ($y1 + 0.015) ($x1 + ($x2 - $x1) * 0.65) ($y1 + 0.015) "A-GLAZ" | Out-Null
    } elseif ($WallFace -eq "BOT") {
        Add-Line $MS $x1 ($y2 - 0.015) ($x1 + ($x2 - $x1) * 0.65) ($y2 - 0.015) "A-GLAZ" | Out-Null
    } elseif ($WallFace -eq "LEFT") {
        Add-Line $MS ($x2 - 0.015) $y1 ($x2 - 0.015) ($y1 + ($y2 - $y1) * 0.65) "A-GLAZ" | Out-Null
    } else {
        Add-Line $MS ($x1 + 0.015) $y1 ($x1 + 0.015) ($y1 + ($y2 - $y1) * 0.65) "A-GLAZ" | Out-Null
    }
}

function Draw-Bathtub {
    # Built-in Architectural Alcove Bathtub (outer surround + beveled inner basin + drain + wall faucet)
    param($MS, [double]$x1, [double]$y1, [double]$x2, [double]$y2)
    $w = $x2 - $x1; $h = $y2 - $y1
    Add-Rect $MS $x1 $y1 $x2 $y2 "A-SANR" 0.02 | Out-Null
    $pad = 0.08
    $ix1 = $x1 + $pad; $iy1 = $y1 + $pad; $ix2 = $x2 - $pad; $iy2 = $y2 - $pad
    $ch  = [Math]::Min(0.14, [Math]::Min($w, $h) * 0.18)
    # Chamfered oval-like inner basin polyline
    Add-Poly $MS @(
        ($ix1 + $ch), $iy1, ($ix2 - $ch), $iy1, $ix2, ($iy1 + $ch), $ix2, ($iy2 - $ch),
        ($ix2 - $ch), $iy2, ($ix1 + $ch), $iy2, $ix1, ($iy2 - $ch), $ix1, ($iy1 + $ch)
    ) "A-SANR" $true 0.012 | Out-Null
    if ($w -ge $h) {
        $ym = ($y1 + $y2) * 0.5
        Add-Circle $MS ($ix1 + 0.18) $ym 0.04 "A-SANR" | Out-Null
        Add-Line   $MS $x1 $ym ($ix1 + 0.06) $ym "A-DOOR" | Out-Null
    } else {
        $xm = ($x1 + $x2) * 0.5
        Add-Circle $MS $xm ($iy1 + 0.18) 0.04 "A-SANR" | Out-Null
        Add-Line   $MS $xm $y1 $xm ($iy1 + 0.06) "A-DOOR" | Out-Null
    }
}

function Draw-JacuzziSpa {
    # Recessed Luxury Jacuzzi Spa Tub (outer marble deck + octagonal inner basin + 4 corner jets + drain!)
    param($MS, [double]$x1, [double]$y1, [double]$x2, [double]$y2)
    $w = $x2 - $x1; $h = $y2 - $y1; $xm = ($x1 + $x2) * 0.5; $ym = ($y1 + $y2) * 0.5
    Add-Rect $MS $x1 $y1 $x2 $y2 "A-SANR" 0.025 | Out-Null
    $p = 0.12; $c = [Math]::Min(0.28, [Math]::Min($w, $h) * 0.20)
    $ix1 = $x1 + $p; $iy1 = $y1 + $p; $ix2 = $x2 - $p; $iy2 = $y2 - $p
    Add-Poly $MS @(
        ($ix1 + $c), $iy1, ($ix2 - $c), $iy1, $ix2, ($iy1 + $c), $ix2, ($iy2 - $c),
        ($ix2 - $c), $iy2, ($ix1 + $c), $iy2, $ix1, ($iy2 - $c), $ix1, ($iy1 + $c)
    ) "A-SANR" $true 0.015 | Out-Null
    # Inner seating bench + center drain + 4 hydro-jets
    $p2 = 0.28
    if ($w -gt 1.0 -and $h -gt 1.0) {
        Add-Rect $MS ($x1 + $p2) ($y1 + $p2) ($x2 - $p2) ($y2 - $p2) "A-FURN" | Out-Null
    }
    Add-Circle $MS $xm $ym 0.06 "A-SANR" | Out-Null
    $jets = @(
        @(([double]($ix1 + 0.18)), ([double]($iy1 + 0.18))),
        @(([double]($ix2 - 0.18)), ([double]($iy1 + 0.18))),
        @(([double]($ix1 + 0.18)), ([double]($iy2 - 0.18))),
        @(([double]($ix2 - 0.18)), ([double]($iy2 - 0.18)))
    )
    foreach ($jp in $jets) {
        Add-Circle $MS ([double]$jp[0]) ([double]$jp[1]) 0.035 "A-GLAZ" | Out-Null
    }
}

function Draw-KitchenCounter {
    # Built-in Architectural Kitchen Counter Slab (60cm depth) with Double Stainless Sink + 4-Burner Cooktop!
    param($MS, [double]$x1, [double]$y1, [double]$x2, [double]$y2, [string]$WallFace = "TOP", [bool]$WithSink = $true, [bool]$WithCooktop = $true)
    $w = $x2 - $x1; $h = $y2 - $y1
    Add-Rect $MS $x1 $y1 $x2 $y2 "A-SANR" 0.02 | Out-Null
    $isHoriz = ($w -ge $h)
    # Backsplash ledge against host wall
    switch ($WallFace) {
        "TOP"   { Add-Line $MS $x1 ($y2 - 0.04) $x2 ($y2 - 0.04) "A-FURN" | Out-Null }
        "BOT"   { Add-Line $MS $x1 ($y1 + 0.04) $x2 ($y1 + 0.04) "A-FURN" | Out-Null }
        "LEFT"  { Add-Line $MS ($x1 + 0.04) $y1 ($x1 + 0.04) $y2 "A-FURN" | Out-Null }
        "RIGHT" { Add-Line $MS ($x2 - 0.04) $y1 ($x2 - 0.04) $y2 "A-FURN" | Out-Null }
    }
    if ($isHoriz) {
        $ym = ($y1 + $y2) * 0.5
        if ($WithSink -and $w -ge 1.10) {
            $sx = $x1 + [Math]::Min(0.85, $w * 0.28)
            Add-Rect $MS ($sx - 0.42) ($ym - 0.21) ($sx + 0.42) ($ym + 0.21) "A-SANR" | Out-Null
            Add-Rect $MS ($sx - 0.37) ($ym - 0.17) ($sx - 0.03) ($ym + 0.17) "A-FURN" | Out-Null
            Add-Rect $MS ($sx + 0.03) ($ym - 0.17) ($sx + 0.37) ($ym + 0.17) "A-FURN" | Out-Null
            Add-Circle $MS ($sx - 0.20) $ym 0.03 "A-SANR" | Out-Null
            Add-Circle $MS ($sx + 0.20) $ym 0.03 "A-SANR" | Out-Null
        }
        if ($WithCooktop -and $w -ge 1.90) {
            $cx = $x2 - [Math]::Min(0.85, $w * 0.28)
            Add-Rect $MS ($cx - 0.32) ($ym - 0.23) ($cx + 0.32) ($ym + 0.23) "A-DOOR" | Out-Null
            Add-Circle $MS ($cx - 0.15) ($ym - 0.10) 0.075 "A-DOOR" | Out-Null
            Add-Circle $MS ($cx + 0.15) ($ym - 0.10) 0.090 "A-DOOR" | Out-Null
            Add-Circle $MS ($cx - 0.15) ($ym + 0.10) 0.085 "A-DOOR" | Out-Null
            Add-Circle $MS ($cx + 0.15) ($ym + 0.10) 0.065 "A-DOOR" | Out-Null
        }
    } else {
        $xm = ($x1 + $x2) * 0.5
        if ($WithSink -and $h -ge 1.10) {
            $sy = $y1 + [Math]::Min(0.85, $h * 0.28)
            Add-Rect $MS ($xm - 0.21) ($sy - 0.42) ($xm + 0.21) ($sy + 0.42) "A-SANR" | Out-Null
            Add-Rect $MS ($xm - 0.17) ($sy - 0.37) ($xm + 0.17) ($sy - 0.03) "A-FURN" | Out-Null
            Add-Rect $MS ($xm - 0.17) ($sy + 0.03) ($xm + 0.17) ($sy + 0.37) "A-FURN" | Out-Null
            Add-Circle $MS $xm ($sy - 0.20) 0.03 "A-SANR" | Out-Null
            Add-Circle $MS $xm ($sy + 0.20) 0.03 "A-SANR" | Out-Null
        }
        if ($WithCooktop -and $h -ge 1.90) {
            $cy = $y2 - [Math]::Min(0.85, $h * 0.28)
            Add-Rect $MS ($xm - 0.23) ($cy - 0.32) ($xm + 0.23) ($cy + 0.32) "A-DOOR" | Out-Null
            Add-Circle $MS ($xm - 0.10) ($cy - 0.15) 0.075 "A-DOOR" | Out-Null
            Add-Circle $MS ($xm + 0.10) ($cy - 0.15) 0.090 "A-DOOR" | Out-Null
            Add-Circle $MS ($xm - 0.10) ($cy + 0.15) 0.085 "A-DOOR" | Out-Null
            Add-Circle $MS ($xm + 0.10) ($cy + 0.15) 0.065 "A-DOOR" | Out-Null
        }
    }
}

function Draw-LaundryWasher {
    # Built-in Washer / Dryer Laundry Appliance Unit (60x60cm or side-by-side 120x60cm)
    param($MS, [double]$x1, [double]$y1, [double]$x2, [double]$y2)
    $w = $x2 - $x1; $h = $y2 - $y1
    $cnt = if ($w -ge 1.15 -and $w -ge $h) { 2 } else { 1 }
    for ($k = 0; $k -lt $cnt; $k++) {
        $ux1 = $x1 + $k * ($w / $cnt) + 0.02
        $ux2 = $x1 + ($k + 1) * ($w / $cnt) - 0.02
        Add-Rect   $MS $ux1 $y1 $ux2 $y2 "A-SANR" 0.015 | Out-Null
        Add-Circle $MS (($ux1 + $ux2) * 0.5) (($y1 + $y2) * 0.5) ([Math]::Min(0.19, [Math]::Min($ux2 - $ux1, $h) * 0.32)) "A-FURN" | Out-Null
        Add-Label  $MS (($ux1 + $ux2) * 0.5) (($y1 + $y2) * 0.5) $(if ($k -eq 0) { "W" } else { "D" }) 0.11 0.4 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    }
}
