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
