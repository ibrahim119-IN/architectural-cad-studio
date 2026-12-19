# Reusable AutoCAD COM Architectural Library (Supports Mode = "ARCH" or "FURNISHED")
$ErrorActionPreference = "Stop"

function Invoke-Retry {
    param([scriptblock]$Action, [int]$Max = 35, [int]$WaitMs = 500)
    for ($i = 1; $i -le $Max; $i++) {
        try { return (& $Action) }
        catch { if ($i -eq $Max) { throw }; Start-Sleep -Milliseconds $WaitMs }
    }
}

function Open-OrCreateDraftDoc {
    param([string]$DocName, [string]$OutDir)
    $acad = $null
    if ($null -ne $global:DedicatedAcad) {
        try { if ($global:DedicatedAcad.GetAcadState().IsQuiescent) { $acad = $global:DedicatedAcad } } catch {}
    }
    if ($null -eq $acad) {
        try {
            $existing = [Runtime.InteropServices.Marshal]::GetActiveObject("AutoCAD.Application")
            $isQuiet = $false
            for ($q = 0; $q -lt 4; $q++) {
                try { if ($existing.GetAcadState().IsQuiescent) { $isQuiet = $true; break } } catch {}
                Start-Sleep -Milliseconds 350
            }
            if ($isQuiet) { $acad = $existing }
        } catch {}
    }
    if ($null -eq $acad) {
        Write-Output "[ACAD] Existing AutoCAD absent or busy — launching dedicated AutoCAD 2027 COM instance..."
        $acad = New-Object -ComObject "AutoCAD.Application"
        $acad.Visible = $true
        $global:DedicatedAcad = $acad
        for ($w = 0; $w -lt 60; $w++) {
            try { if ($acad.GetAcadState().IsQuiescent) { break } } catch {}
            Start-Sleep -Milliseconds 1000
        }
        Start-Sleep -Milliseconds 2500
    }
    $savePath = Join-Path $OutDir $DocName
    $doc = $null
    $docs = Invoke-Retry { $acad.Documents }
    foreach ($d in $docs) {
        if ($d.Name -eq $DocName) {
            # Only reuse an open drawing if it is OUR output file. A same-named drawing the user
            # has open from another folder must never be edited.
            $openPath = ""
            try { $openPath = [string]$d.FullName } catch {}
            $samePath = $false
            if ($openPath -ne "") {
                try { $samePath = ([IO.Path]::GetFullPath($openPath) -eq [IO.Path]::GetFullPath($savePath)) } catch {}
            }
            if (-not $samePath) {
                throw ("A different drawing named '{0}' is open in AutoCAD ({1}). Close it or choose another output name; the user's drawings are never modified." -f $DocName, $openPath)
            }
            $doc = $d; break
        }
    }
    if ($null -eq $doc) {
        if (Test-Path $savePath) {
            $doc = Invoke-Retry { $acad.Documents.Open($savePath) }
            Start-Sleep -Milliseconds 900
        } else {
            $doc = Invoke-Retry { $acad.Documents.Add("acadiso.dwt") }
            Start-Sleep -Milliseconds 1200
            Invoke-Retry { $doc.SaveAs($savePath) } | Out-Null
            Start-Sleep -Milliseconds 1200
        }
    }
    try {
        if ($acad.ActiveDocument.Name -ne $doc.Name) {
            Invoke-Retry { $doc.Activate() } | Out-Null
            Start-Sleep -Milliseconds 600
        }
    } catch {
        Invoke-Retry { $doc.Activate() } | Out-Null
        Start-Sleep -Milliseconds 600
    }
    return @{ Acad = $acad; Doc = $doc; MS = $doc.ModelSpace; Path = $savePath }
}

function Load-LinetypeSafe {
    param($Doc, [string]$Name)
    try { $null = $Doc.Linetypes.Item($Name); return $Name } catch {}
    try { $Doc.Linetypes.Load($Name, "acadiso.lin"); return $Name } catch {}
    try { $Doc.Linetypes.Load($Name, "acad.lin"); return $Name } catch {}
    return "Continuous"
}

function Ensure-Layer {
    param($Doc, [string]$Name, [int]$Color = 7, [string]$Linetype = "Continuous", [int]$Lineweight = -3)
    $lay = $null
    try { $lay = $Doc.Layers.Item($Name) } catch { $lay = Invoke-Retry { $Doc.Layers.Add($Name) } }
    Invoke-Retry { $lay.Color = $Color } | Out-Null
    $lt = Load-LinetypeSafe -Doc $Doc -Name $Linetype
    Invoke-Retry { $lay.Linetype = $lt } | Out-Null
    if ($Lineweight -ge 0) { Invoke-Retry { $lay.Lineweight = $Lineweight } | Out-Null }
    return $lay
}

function Init-CadStandards {
    param($Doc)
    $Doc.SetVariable("INSUNITS", 6)
    $Doc.SetVariable("LUNITS", 2)
    $Doc.SetVariable("LUPREC", 2)
    $Doc.SetVariable("MEASUREMENT", 1)
    $Doc.SetVariable("LTSCALE", 0.02)
    $Doc.SetVariable("LWDISPLAY", 1)

    $tsEn = $null
    try { $tsEn = $Doc.TextStyles.Item("ARCH_EN") } catch { $tsEn = $Doc.TextStyles.Add("ARCH_EN") }
    $tsEn.SetFont("Arial", $false, $false, 0, 34)

    $tsBold = $null
    try { $tsBold = $Doc.TextStyles.Item("ARCH_BOLD") } catch { $tsBold = $Doc.TextStyles.Add("ARCH_BOLD") }
    $tsBold.SetFont("Arial", $true, $false, 0, 34)

    $Doc.ActiveTextStyle = $tsEn

    $Doc.SetVariable("DIMTXT", 0.26)
    $Doc.SetVariable("DIMASZ", 0.16)
    $Doc.SetVariable("DIMEXO", 0.14)
    $Doc.SetVariable("DIMEXE", 0.14)
    $Doc.SetVariable("DIMGAP", 0.10)
    $Doc.SetVariable("DIMDEC", 2)
    $Doc.SetVariable("DIMTAD", 1)
    $Doc.SetVariable("DIMTXSTY", "ARCH_EN")
    $Doc.SetVariable("DIMZIN", 0)

    # AIA / Saudi Consultancy Layer System
    Ensure-Layer $Doc "A-SITE-BNDY"   1   "DASHED"     50 | Out-Null
    Ensure-Layer $Doc "A-SITE-SETB"   6   "DASHED"     25 | Out-Null
    Ensure-Layer $Doc "A-SITE-ROAD"   8   "Continuous" 18 | Out-Null
    Ensure-Layer $Doc "A-SITE-PARK"   9   "Continuous" 18 | Out-Null
    Ensure-Layer $Doc "A-SITE-ARROW"  30  "DASHED"     18 | Out-Null
    Ensure-Layer $Doc "A-GRID"        8   "CENTER"     13 | Out-Null
    Ensure-Layer $Doc "A-COLS"        7   "Continuous" 40 | Out-Null
    Ensure-Layer $Doc "A-COLS-PATT"   251 "Continuous" 9  | Out-Null
    Ensure-Layer $Doc "A-WALL"        7   "Continuous" 40 | Out-Null
    Ensure-Layer $Doc "A-WALL-INT"    7   "Continuous" 30 | Out-Null
    Ensure-Layer $Doc "A-WALL-PATT"   254 "Continuous" 9  | Out-Null
    Ensure-Layer $Doc "A-WALL-FENC"   30  "Continuous" 35 | Out-Null
    Ensure-Layer $Doc "A-DOOR"        140 "Continuous" 25 | Out-Null
    Ensure-Layer $Doc "A-GLAZ"        150 "Continuous" 25 | Out-Null
    Ensure-Layer $Doc "A-STAIR"       92  "Continuous" 25 | Out-Null
    Ensure-Layer $Doc "A-ADA"         150 "DASHED"     18 | Out-Null
    Ensure-Layer $Doc "A-EGRESS"      1   "DASHED"     25 | Out-Null
    Ensure-Layer $Doc "A-FURN"        9   "Continuous" 15 | Out-Null
    Ensure-Layer $Doc "A-FURN-ACC"    34  "Continuous" 15 | Out-Null
    Ensure-Layer $Doc "A-SANR"        8   "Continuous" 20 | Out-Null
    Ensure-Layer $Doc "A-ELEV-BASE"   251 "Continuous" 35 | Out-Null
    Ensure-Layer $Doc "A-ELEV-BODY"   7   "Continuous" 30 | Out-Null
    Ensure-Layer $Doc "A-ELEV-ROSH"   34  "Continuous" 18 | Out-Null
    Ensure-Layer $Doc "A-ELEV-SIGN"   30  "Continuous" 25 | Out-Null
    Ensure-Layer $Doc "A-SECT-CUT"    7   "Continuous" 50 | Out-Null
    Ensure-Layer $Doc "A-SECT-FILL"   253 "Continuous" 9  | Out-Null
    Ensure-Layer $Doc "A-SECT-BEYD"   8   "Continuous" 18 | Out-Null
    Ensure-Layer $Doc "A-ANNO-DIMS"   14  "Continuous" 15 | Out-Null
    Ensure-Layer $Doc "A-ANNO-IDIM"   92  "Continuous" 13 | Out-Null
    Ensure-Layer $Doc "A-ANNO-TEXT"   7   "Continuous" 18 | Out-Null
    Ensure-Layer $Doc "A-AREA-IDEN"   150 "Continuous" 18 | Out-Null
    Ensure-Layer $Doc "A-TAG"         30  "Continuous" 18 | Out-Null
    Ensure-Layer $Doc "A-GRAPH-BLU"   141 "Continuous" 20 | Out-Null
    Ensure-Layer $Doc "A-GRAPH-GRN"   83  "Continuous" 20 | Out-Null
    Ensure-Layer $Doc "A-GRAPH-ORG"   41  "Continuous" 20 | Out-Null
    Ensure-Layer $Doc "A-GRAPH-PUR"   211 "Continuous" 20 | Out-Null
    Ensure-Layer $Doc "A-GRAPH-RED"   1   "DASHED"     25 | Out-Null
    Ensure-Layer $Doc "A-GRAPH-GRY"   254 "Continuous" 9  | Out-Null
    Ensure-Layer $Doc "A-TITLE"       7   "Continuous" 40 | Out-Null
    Ensure-Layer $Doc "A-TITLE-SUB"   8   "Continuous" 18 | Out-Null
}

function Add-Line {
    param($MS, [double]$x1, [double]$y1, [double]$x2, [double]$y2, [string]$Layer = "0", [double]$LtScale = 0)
    [double[]]$p1 = @($x1, $y1, 0.0); [double[]]$p2 = @($x2, $y2, 0.0)
    $l = $MS.AddLine($p1, $p2); $l.Layer = $Layer
    if ($LtScale -gt 0) { $l.LinetypeScale = $LtScale }
    return $l
}

function Add-Rect {
    param($MS, [double]$x1, [double]$y1, [double]$x2, [double]$y2, [string]$Layer = "0", [double]$Width = 0, [double]$LtScale = 0)
    [double[]]$pts = @($x1,$y1, $x2,$y1, $x2,$y2, $x1,$y2)
    $pl = $MS.AddLightWeightPolyline($pts); $pl.Closed = $true; $pl.Layer = $Layer
    if ($Width -gt 0) { $pl.ConstantWidth = $Width }
    if ($LtScale -gt 0) { $pl.LinetypeScale = $LtScale }
    return $pl
}

function Add-Poly {
    param($MS, [double[]]$Pts, [string]$Layer = "0", [bool]$Closed = $false, [double]$Width = 0, [double]$LtScale = 0)
    $pl = $MS.AddLightWeightPolyline($Pts); $pl.Closed = $Closed; $pl.Layer = $Layer
    if ($Width -gt 0) { $pl.ConstantWidth = $Width }
    if ($LtScale -gt 0) { $pl.LinetypeScale = $LtScale }
    return $pl
}

function Add-Circle {
    param($MS, [double]$cx, [double]$cy, [double]$r, [string]$Layer = "0", [double]$LtScale = 0)
    [double[]]$c = @($cx, $cy, 0.0)
    $ci = $MS.AddCircle($c, $r); $ci.Layer = $Layer
    if ($LtScale -gt 0) { $ci.LinetypeScale = $LtScale }
    return $ci
}

function Add-Arc {
    param($MS, [double]$cx, [double]$cy, [double]$r, [double]$StartDeg, [double]$EndDeg, [string]$Layer = "0")
    [double[]]$c = @($cx, $cy, 0.0)
    $a = $MS.AddArc($c, $r, ($StartDeg * [Math]::PI / 180.0), ($EndDeg * [Math]::PI / 180.0))
    $a.Layer = $Layer
    return $a
}

function Add-HatchRect {
    param($MS, [double]$x1, [double]$y1, [double]$x2, [double]$y2, [string]$Pattern = "SOLID", [double]$Scale = 1.0, [double]$AngleDeg = 0.0, [string]$Layer = "A-WALL-PATT")
    # Native AutoCAD 2D Solid Fill (AcDbSolid: vertex order BL, BR, TL, TR -> 100% reliable, instant vibrant fill!)
    if ($Pattern -eq "SOLID") {
        [double[]]$p1 = @($x1, $y1, 0.0)
        [double[]]$p2 = @($x2, $y1, 0.0)
        [double[]]$p3 = @($x1, $y2, 0.0)
        [double[]]$p4 = @($x2, $y2, 0.0)
        $s = $MS.AddSolid($p1, $p2, $p3, $p4)
        $s.Layer = $Layer
        return $s
    } else {
        # Crisp architectural diagonal hatching lines (ANSI31 style) - 100% reliable!
        $step = [Math]::Max(0.35, $Scale * 8.0)
        $w = $x2 - $x1; $h = $y2 - $y1
        for ($d = -$h; $d -le $w; $d += $step) {
            $lx1 = [Math]::Max($x1, $x1 + $d)
            $ly1 = $y1 + ($lx1 - ($x1 + $d))
            $lx2 = [Math]::Min($x2, $x1 + $d + $h)
            $ly2 = $y1 + ($lx2 - ($x1 + $d))
            if ($lx2 -gt $lx1 + 0.02) { Add-Line $MS $lx1 $ly1 $lx2 $ly2 $Layer | Out-Null }
        }
        return $null
    }
}

function Add-SolidQuad {
    param($MS, [double]$ax, [double]$ay, [double]$bx, [double]$by, [double]$cx, [double]$cy, [double]$dx, [double]$dy, [string]$Layer = "A-GRAPH-BLU")
    # AutoCAD 2D Solid: p1=A, p2=B, p3=D, p4=C (for quad A-B-C-D where A-B is inner chord and D-C is outer chord)
    [double[]]$p1 = @($ax, $ay, 0.0)
    [double[]]$p2 = @($bx, $by, 0.0)
    [double[]]$p3 = @($dx, $dy, 0.0)
    [double[]]$p4 = @($cx, $cy, 0.0)
    $s = $MS.AddSolid($p1, $p2, $p3, $p4)
    $s.Layer = $Layer
    return $s
}

function Add-WallRect {
    param($MS, [double]$x1, [double]$y1, [double]$x2, [double]$y2, [string]$Layer = "A-WALL", [bool]$Fill = $true)
    $null = Add-Rect $MS $x1 $y1 $x2 $y2 $Layer
    if ($Fill) { $null = Add-HatchRect $MS $x1 $y1 $x2 $y2 "SOLID" 1.0 0.0 "A-WALL-PATT" }
}

function Add-Column {
    param($MS, [double]$cx, [double]$cy, [double]$w = 0.35, [double]$h = 0.50)
    $x1 = $cx - $w/2.0; $x2 = $cx + $w/2.0; $y1 = $cy - $h/2.0; $y2 = $cy + $h/2.0
    $null = Add-HatchRect $MS $x1 $y1 $x2 $y2 "SOLID" 1.0 0.0 "A-COLS-PATT"
    $null = Add-Rect $MS $x1 $y1 $x2 $y2 "A-COLS"
}

function Add-Label {
    param($MS, [double]$x, [double]$y, [string]$Text, [double]$Height = 0.35, [double]$Width = 4.0, [string]$Layer = "A-ANNO-TEXT", [string]$Style = "ARCH_EN", [int]$Attach = 5, [double]$RotDeg = 0.0)
    [double[]]$pt = @($x, $y, 0.0)
    $mt = $MS.AddMText($pt, $Width, $Text)
    $mt.Layer = $Layer; $mt.StyleName = $Style; $mt.Height = $Height
    $mt.AttachmentPoint = $Attach; $mt.InsertionPoint = $pt
    if ($RotDeg -ne 0.0) { $mt.Rotation = $RotDeg * [Math]::PI / 180.0 }
    return $mt
}

function Add-RoomTag {
    param($MS, [double]$x, [double]$y, [string]$Name, [string]$AreaStr, [double]$Width = 4.2, [double]$NameH = 0.34, [double]$AreaH = 0.25)
    $null = Add-Label $MS $x ($y + 0.09) $Name $NameH $Width "A-ANNO-TEXT" "ARCH_BOLD" 8
    $null = Add-Label $MS $x ($y - 0.09) $AreaStr $AreaH $Width "A-AREA-IDEN" "ARCH_EN" 2
}

function Add-TagBadge {
    param($MS, [double]$cx, [double]$cy, [string]$Code, [double]$r = 0.30, [string]$Layer = "A-TAG")
    Add-Circle $MS $cx $cy $r $Layer | Out-Null
    Add-Label  $MS $cx $cy $Code 0.19 0.9 $Layer "ARCH_BOLD" 5 | Out-Null
}

function Add-Door {
    param($MS, [double]$hx, [double]$hy, [double]$w = 0.90, [string]$Orient = "H_UP_R", [string]$Layer = "A-DOOR")
    switch ($Orient) {
        "H_UP_R" { Add-Line $MS $hx $hy $hx ($hy + $w) $Layer | Out-Null; Add-Arc $MS $hx $hy $w 0 90 $Layer | Out-Null }
        "H_UP_L" { Add-Line $MS $hx $hy $hx ($hy + $w) $Layer | Out-Null; Add-Arc $MS $hx $hy $w 90 180 $Layer | Out-Null }
        "H_DN_R" { Add-Line $MS $hx $hy $hx ($hy - $w) $Layer | Out-Null; Add-Arc $MS $hx $hy $w 270 360 $Layer | Out-Null }
        "H_DN_L" { Add-Line $MS $hx $hy $hx ($hy - $w) $Layer | Out-Null; Add-Arc $MS $hx $hy $w 180 270 $Layer | Out-Null }
        "V_R_UP" { Add-Line $MS $hx $hy ($hx + $w) $hy $Layer | Out-Null; Add-Arc $MS $hx $hy $w 0 90 $Layer | Out-Null }
        "V_R_DN" { Add-Line $MS $hx $hy ($hx + $w) $hy $Layer | Out-Null; Add-Arc $MS $hx $hy $w 270 360 $Layer | Out-Null }
        "V_L_UP" { Add-Line $MS $hx $hy ($hx - $w) $hy $Layer | Out-Null; Add-Arc $MS $hx $hy $w 90 180 $Layer | Out-Null }
        "V_L_DN" { Add-Line $MS $hx $hy ($hx - $w) $hy $Layer | Out-Null; Add-Arc $MS $hx $hy $w 180 270 $Layer | Out-Null }
    }
}

function Add-DoubleDoorH {
    param($MS, [double]$x1, [double]$x2, [double]$y, [bool]$SwingUp = $true, [string]$Layer = "A-DOOR")
    $half = ($x2 - $x1) / 2.0
    if ($SwingUp) { Add-Door $MS $x1 $y $half "H_UP_R" $Layer; Add-Door $MS $x2 $y $half "H_UP_L" $Layer }
    else          { Add-Door $MS $x1 $y $half "H_DN_R" $Layer; Add-Door $MS $x2 $y $half "H_DN_L" $Layer }
}

function Add-WindowH {
    param($MS, [double]$x1, [double]$x2, [double]$yBot, [double]$thick = 0.25, [string]$Layer = "A-GLAZ")
    $yTop = $yBot + $thick; $ym = $yBot + $thick / 2.0
    Add-Rect $MS $x1 $yBot $x2 $yTop $Layer | Out-Null
    Add-Line $MS $x1 ($ym - 0.03) $x2 ($ym - 0.03) $Layer | Out-Null
    Add-Line $MS $x1 ($ym + 0.03) $x2 ($ym + 0.03) $Layer | Out-Null
}

function Add-WindowV {
    param($MS, [double]$xLeft, [double]$y1, [double]$y2, [double]$thick = 0.25, [string]$Layer = "A-GLAZ")
    $xRight = $xLeft + $thick; $xm = $xLeft + $thick / 2.0
    Add-Rect $MS $xLeft $y1 $xRight $y2 $Layer | Out-Null
    Add-Line $MS ($xm - 0.03) $y1 ($xm - 0.03) $y2 $Layer | Out-Null
    Add-Line $MS ($xm + 0.03) $y1 ($xm + 0.03) $y2 $Layer | Out-Null
}

function Add-GridLineV {
    param($MS, [double]$x, [double]$y1, [double]$y2, [string]$Tag, [bool]$TopBubble = $true, [bool]$BotBubble = $true, [double]$R = 0.50)
    Add-Line $MS $x $y1 $x $y2 "A-GRID" 1.0 | Out-Null
    if ($TopBubble) { Add-Circle $MS $x ($y2 + $R) $R "A-GRID" | Out-Null; Add-Label $MS $x ($y2 + $R) $Tag 0.40 1.2 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null }
    if ($BotBubble) { Add-Circle $MS $x ($y1 - $R) $R "A-GRID" | Out-Null; Add-Label $MS $x ($y1 - $R) $Tag 0.40 1.2 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null }
}

function Add-GridLineH {
    param($MS, [double]$y, [double]$x1, [double]$x2, [string]$Tag, [bool]$LeftBubble = $true, [bool]$RightBubble = $true, [double]$R = 0.50)
    Add-Line $MS $x1 $y $x2 $y "A-GRID" 1.0 | Out-Null
    if ($LeftBubble)  { Add-Circle $MS ($x1 - $R) $y $R "A-GRID" | Out-Null; Add-Label $MS ($x1 - $R) $y $Tag 0.40 1.2 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null }
    if ($RightBubble) { Add-Circle $MS ($x2 + $R) $y $R "A-GRID" | Out-Null; Add-Label $MS ($x2 + $R) $y $Tag 0.40 1.2 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null }
}

function Add-DimAligned {
    param($MS, [double]$x1, [double]$y1, [double]$x2, [double]$y2, [double]$tx, [double]$ty, [string]$Layer = "A-ANNO-DIMS", [double]$TxtH = 0.27)
    [double[]]$p1 = @($x1, $y1, 0.0); [double[]]$p2 = @($x2, $y2, 0.0); [double[]]$tp = @($tx, $ty, 0.0)
    $d = $MS.AddDimAligned($p1, $p2, $tp)
    $d.Layer = $Layer; $d.TextStyle = "ARCH_EN"; $d.TextHeight = $TxtH; $d.TextGap = 0.10
    $d.DecimalSeparator = "."; $d.SuppressTrailingZeros = $false
    $d.Arrowhead1Type = 10; $d.Arrowhead2Type = 10; $d.ArrowheadSize = 0.14
    $d.ExtensionLineOffset = 0.12; $d.ExtensionLineExtend = 0.12; $d.PrimaryUnitsPrecision = 2
    $d.TextColor = 7; $d.DimensionLineColor = 256; $d.ExtensionLineColor = 256
    return $d
}

function Add-ParkingBay {
    param($MS, [double]$x, [double]$y, [double]$w = 2.50, [double]$d = 5.00, [string]$Label = "P1", [bool]$IsADA = $false, [bool]$WheelStopTop = $true, [bool]$DrawCar = $true)
    Add-Rect $MS $x $y ($x + $w) ($y + $d) "A-SITE-PARK" | Out-Null
    $wy = if ($WheelStopTop) { $y + $d - 0.65 } else { $y + 0.65 }
    Add-Rect $MS ($x + 0.35) ($wy - 0.07) ($x + $w - 0.35) ($wy + 0.07) "A-SITE-PARK" | Out-Null
    if ($IsADA) {
        $ax1 = $x + 2.40; $ax2 = $x + $w
        Add-Line $MS $ax1 $y $ax1 ($y + $d) "A-SITE-PARK" | Out-Null
        Add-HatchRect $MS $ax1 $y $ax2 ($y + $d) "ANSI31" 0.04 0.0 "A-SITE-PARK" | Out-Null
        Add-Circle $MS ($x + 1.20) ($y + $d * 0.48) 0.52 "A-GLAZ" | Out-Null
        Add-Label  $MS ($x + 1.20) ($y + $d * 0.48) "ADA" 0.25 1.2 "A-GLAZ" "ARCH_BOLD" 5 | Out-Null
        Add-Label  $MS ($x + 1.20) ($y + 0.55) $Label 0.23 1.8 "A-SITE-PARK" "ARCH_BOLD" 5 | Out-Null
    } else {
        if ($DrawCar) {
            # Detailed car silhouette (body + cabin + windshield + hood)
            $cx1 = $x + 0.34; $cx2 = $x + $w - 0.34; $cy1 = $y + 0.55; $cy2 = $y + $d - 0.85
            Add-Rect $MS $cx1 $cy1 $cx2 $cy2 "A-FURN" | Out-Null
            Add-Rect $MS ($cx1 + 0.14) ($cy1 + 0.75) ($cx2 - 0.14) ($cy2 - 0.95) "A-FURN" | Out-Null
            Add-Line $MS $cx1 ($cy1 + 0.65) ($cx1 + 0.14) ($cy1 + 0.75) "A-FURN" | Out-Null
            Add-Line $MS $cx2 ($cy1 + 0.65) ($cx2 - 0.14) ($cy1 + 0.75) "A-FURN" | Out-Null
            Add-Line $MS $cx1 ($cy2 - 0.80) ($cx1 + 0.14) ($cy2 - 0.95) "A-FURN" | Out-Null
            Add-Line $MS $cx2 ($cy2 - 0.80) ($cx2 - 0.14) ($cy2 - 0.95) "A-FURN" | Out-Null
        }
        Add-Label $MS ($x + $w/2.0) ($y + $d/2.0) $Label 0.26 1.8 "A-SITE-PARK" "ARCH_EN" 5 | Out-Null
    }
}

function Add-SanitaryWC {
    param($MS, [double]$cx, [double]$cy, [string]$Face = "DOWN", [bool]$WithGrabBars = $false)
    switch ($Face) {
        "DOWN"  { Add-Rect $MS ($cx-0.22) ($cy+0.12) ($cx+0.22) ($cy+0.30) "A-FURN" | Out-Null; Add-Circle $MS $cx ($cy-0.06) 0.19 "A-FURN" | Out-Null }
        "UP"    { Add-Rect $MS ($cx-0.22) ($cy-0.30) ($cx+0.22) ($cy-0.12) "A-FURN" | Out-Null; Add-Circle $MS $cx ($cy+0.06) 0.19 "A-FURN" | Out-Null }
        "RIGHT" { Add-Rect $MS ($cx-0.30) ($cy-0.22) ($cx-0.12) ($cy+0.22) "A-FURN" | Out-Null; Add-Circle $MS ($cx+0.06) $cy 0.19 "A-FURN" | Out-Null }
        "LEFT"  { Add-Rect $MS ($cx+0.12) ($cy-0.22) ($cx+0.30) ($cy+0.22) "A-FURN" | Out-Null; Add-Circle $MS ($cx-0.06) $cy 0.19 "A-FURN" | Out-Null }
    }
    if ($WithGrabBars) {
        Add-Line $MS ($cx - 0.35) ($cy + 0.32) ($cx - 0.35) ($cy - 0.45) "A-GLAZ" | Out-Null
        Add-Line $MS ($cx - 0.35) ($cy + 0.32) ($cx + 0.45) ($cy + 0.32) "A-GLAZ" | Out-Null
    }
}

function Add-Basin {
    param($MS, [double]$cx, [double]$cy)
    Add-Rect   $MS ($cx - 0.24) ($cy - 0.19) ($cx + 0.24) ($cy + 0.19) "A-FURN" | Out-Null
    Add-Circle $MS $cx $cy 0.13 "A-FURN" | Out-Null
}

function Add-Chair {
    param($MS, [double]$cx, [double]$cy, [double]$r = 0.22)
    Add-Circle $MS $cx $cy $r "A-FURN" | Out-Null
    Add-Arc    $MS $cx $cy ($r + 0.07) 210 330 "A-FURN" | Out-Null
}

function Add-DeskUnit {
    param($MS, [double]$x, [double]$y, [double]$w = 1.40, [double]$d = 0.75, [string]$ChairSide = "BOTTOM")
    Add-Rect $MS $x $y ($x + $w) ($y + $d) "A-FURN" | Out-Null
    # Monitor/laptop line
    $mx = $x + $w / 2.0
    if ($ChairSide -eq "BOTTOM") {
        Add-Rect  $MS ($mx - 0.25) ($y + $d - 0.22) ($mx + 0.25) ($y + $d - 0.10) "A-FURN-ACC" | Out-Null
        Add-Chair $MS $mx ($y - 0.28) 0.20
    } else {
        Add-Rect  $MS ($mx - 0.25) ($y + 0.10) ($mx + 0.25) ($y + 0.22) "A-FURN-ACC" | Out-Null
        Add-Chair $MS $mx ($y + $d + 0.28) 0.20
    }
}

function Add-StairCore {
    param($MS, [double]$ox, [double]$oy, [bool]$IsFirstFloor = $false)
    # Elevator shaft (SBC 201 ADA wheelchair elevator): local X = [14.50..16.40], Y = [9.60..11.80]
    $ex1 = $ox + 14.50; $ex2 = $ox + 16.40; $ey1 = $oy + 9.60; $ey2 = $oy + 11.80
    Add-WallRect $MS $ex1 $ey1 ($ex1 + 0.20) $ey2 "A-WALL-INT" $true
    Add-WallRect $MS $ex1 ($ey2 - 0.20) $ex2 $ey2 "A-WALL-INT" $true
    Add-WallRect $MS $ex1 $ey1 $ex2 ($ey1 + 0.20) "A-WALL-INT" $true
    Add-WallRect $MS ($ex2 - 0.20) $ey1 $ex2 ($ey1 + 0.50) "A-WALL-INT" $true
    Add-WallRect $MS ($ex2 - 0.20) ($ey2 - 0.50) $ex2 $ey2 "A-WALL-INT" $true
    Add-Rect $MS ($ex1 + 0.25) ($ey1 + 0.25) ($ex2 - 0.25) ($ey2 - 0.25) "A-STAIR" | Out-Null
    Add-Line $MS ($ex1 + 0.25) ($ey1 + 0.25) ($ex2 - 0.25) ($ey2 - 0.25) "A-STAIR" | Out-Null
    Add-Line $MS ($ex1 + 0.25) ($ey2 - 0.25) ($ex2 - 0.25) ($ey1 + 0.25) "A-STAIR" | Out-Null
    Add-Label $MS (($ex1 + $ex2)/2.0) (($ey1 + $ey2)/2.0) "ADA ELEV" 0.21 1.4 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    # U-Shaped Fire-Rated Commercial Staircase (26R @ 17.3cm x 28cm = Exact 4.50m GF-FF!)
    $sx1 = $ox + 14.55; $sx2 = $ox + 17.75
    $sm1 = $ox + 16.00; $sm2 = $ox + 16.30
    $sy1 = $oy + 13.25; $sy2 = $oy + 16.61; $sy3 = $oy + 17.75

    # Fire-rated Stair Enclosure Separation Wall at Y = 12.00 on First Floor with 0.95m 1-hr Fire Door!
    if ($IsFirstFloor) {
        Add-WallRect $MS ($ox + 14.475) ($oy + 12.00) ($ox + 15.10) ($oy + 12.15) "A-WALL-INT" $true
        Add-Door     $MS ($ox + 15.10)  ($oy + 12.08) 0.95 "H_UP_R" "A-DOOR"
        Add-WallRect $MS ($ox + 16.05)  ($oy + 12.00) ($ox + 17.75) ($oy + 12.15) "A-WALL-INT" $true
    }

    Add-Rect $MS $sm1 $sy1 $sm2 $sy2 "A-STAIR" | Out-Null
    for ($i = 0; $i -le 12; $i++) {
        $ty = $sy1 + $i * 0.28
        Add-Line $MS $sx1 $ty $sm1 $ty "A-STAIR" | Out-Null
        Add-Line $MS $sm2 $ty $sx2 $ty "A-STAIR" | Out-Null
    }
    $lx = ($sx1 + $sm1)/2.0; $rx = ($sm2 + $sx2)/2.0; $my = ($sy2 + $sy3)/2.0
    Add-Line $MS $lx $sy1 $lx $my "A-STAIR" | Out-Null
    Add-Line $MS $lx $my  $rx $my "A-STAIR" | Out-Null
    Add-Line $MS $rx $my  $rx $sy1 "A-STAIR" | Out-Null
    Add-Line $MS $lx ($sy1+2.2) ($lx-0.18) ($sy1+1.9) "A-STAIR" | Out-Null
    Add-Line $MS $lx ($sy1+2.2) ($lx+0.18) ($sy1+1.9) "A-STAIR" | Out-Null
    Add-Line $MS $rx ($sy1+0.5) ($rx-0.18) ($sy1+0.8) "A-STAIR" | Out-Null
    Add-Line $MS $rx ($sy1+0.5) ($rx+0.18) ($sy1+0.8) "A-STAIR" | Out-Null

    if ($IsFirstFloor) {
        Add-Label $MS $lx ($sy1 - 0.35) "DN" 0.24 1.0 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
        Add-Label $MS $rx ($sy1 - 0.35) "UP" 0.24 1.0 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
        Add-Label $MS (($sx1+$sx2)/2.0) $my "1-HR FIRE STAIR (26R)" 0.21 3.0 "A-ANNO-TEXT" "ARCH_EN" 5 | Out-Null
    } else {
        Add-Label $MS $lx ($sy1 - 0.40) "UP (26R)" 0.23 1.6 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
        Add-Label $MS (($sx1+$sx2)/2.0) $my "STAIRCASE (H=4.50m)" 0.21 3.0 "A-ANNO-TEXT" "ARCH_EN" 5 | Out-Null
    }
}

# ==============================================================================
# PLUGIN EXTENSION LOADER: Auto-load custom CAD primitive packs from extensions/blocks/
# Usage in caller script: Get-ArchBlockExtensionPaths | ForEach-Object { . $_ }
# ==============================================================================
function Get-ArchBlockExtensionPaths {
    param([string]$BlocksDir = "")
    $dir = $BlocksDir
    if ([string]::IsNullOrWhiteSpace($dir) -and $PSScriptRoot) {
        $cand = Join-Path $PSScriptRoot "..\..\..\extensions\blocks"
        if (Test-Path $cand) { $dir = (Resolve-Path $cand).Path }
    }
    if ([string]::IsNullOrWhiteSpace($dir) -or -not (Test-Path $dir)) { return @() }
    return @(Get-ChildItem -Path $dir -Filter "*.ps1" -File |
             Where-Object { $_.Name -notlike "_*" } |
             Sort-Object Name |
             ForEach-Object { $_.FullName })
}

