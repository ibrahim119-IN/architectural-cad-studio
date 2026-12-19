# Seamless Wall Merger & DesignCenter Block Importer Engine:
# 1. Exact 2D Axis-Aligned Wall Union Engine (merges all L-corners, T-junctions & cross-junctions into clean CLOSED Polylines!)
# 2. Official Autodesk AutoCAD 2027 DesignCenter & Dynamic Block Importer & Precision Placement Library

# ==============================================================================
# PART 1: MATHEMATICAL WALL MERGER (COORDINATE COMPRESSION + CLOSED POLYLINE TRACER)
# ==============================================================================
function New-WallCollector {
    return , (New-Object System.Collections.ArrayList)
}

function Add-WallSeg {
    param($Collector, [double]$x1, [double]$y1, [double]$x2, [double]$y2)
    $ax1 = [Math]::Min($x1, $x2); $ax2 = [Math]::Max($x1, $x2)
    $ay1 = [Math]::Min($y1, $y2); $ay2 = [Math]::Max($y1, $y2)
    if (($ax2 - $ax1) -lt 0.005 -or ($ay2 - $ay1) -lt 0.005) { return }
    $null = $Collector.Add([PSCustomObject]@{ x1 = $ax1; y1 = $ay1; x2 = $ax2; y2 = $ay2 })
}

function Emit-MergedWalls {
    param($MS, $Collector, [string]$OutlineLayer = "A-WALL", [string]$FillLayer = "A-WALL-PATT", [bool]$DrawFill = $true, [double]$OutlineWidth = 0.0)
    if ($Collector.Count -eq 0) { return }

    # 1. Collect & deduplicate sorted X and Y coordinates (tolerance 0.002m)
    $rawX = New-Object System.Collections.Generic.List[double]
    $rawY = New-Object System.Collections.Generic.List[double]
    foreach ($r in $Collector) {
        $rawX.Add($r.x1); $rawX.Add($r.x2)
        $rawY.Add($r.y1); $rawY.Add($r.y2)
    }
    $rawX.Sort(); $rawY.Sort()

    $xs = New-Object System.Collections.Generic.List[double]
    foreach ($v in $rawX) { if ($xs.Count -eq 0 -or ($v - $xs[$xs.Count - 1]) -gt 0.002) { $xs.Add($v) } }
    $ys = New-Object System.Collections.Generic.List[double]
    foreach ($v in $rawY) { if ($ys.Count -eq 0 -or ($v - $ys[$ys.Count - 1]) -gt 0.002) { $ys.Add($v) } }

    $nx = $xs.Count - 1; $ny = $ys.Count - 1
    if ($nx -le 0 -or $ny -le 0) { return }

    # 2. Populate occupancy grid (cell center inside any wall rect)
    $grid = New-Object 'bool[,]' $nx, $ny
    for ($i = 0; $i -lt $nx; $i++) {
        $mx = ($xs[$i] + $xs[$i + 1]) * 0.5
        for ($j = 0; $j -lt $ny; $j++) {
            $my = ($ys[$j] + $ys[$j + 1]) * 0.5
            foreach ($r in $Collector) {
                if ($mx -gt $r.x1 -and $mx -lt $r.x2 -and $my -gt $r.y1 -and $my -lt $r.y2) {
                    $grid[$i, $j] = $true
                    break
                }
            }
        }
    }

    # 3. Emit merged non-overlapping horizontal solid fills FIRST (underneath outlines!)
    if ($DrawFill) {
        for ($j = 0; $j -lt $ny; $j++) {
            $i = 0
            while ($i -lt $nx) {
                if ($grid[$i, $j]) {
                    $iStart = $i
                    while ($i -lt $nx -and $grid[$i, $j]) { $i++ }
                    Add-HatchRect $MS $xs[$iStart] $ys[$j] $xs[$i] $ys[$j + 1] "SOLID" 1.0 0.0 $FillLayer | Out-Null
                } else {
                    $i++
                }
            }
        }
    }

    # 4. Extract directed boundary half-edges (CCW outer loops, CW inner hole loops)
    # Key = "gx,gy" -> List of edge objects @{ sx; sy; ex; ey; dir; used }
    # dir: 0=+X (East), 1=+Y (North), 2=-X (West), 3=-Y (South)
    $outMap = @{}
    $allEdges = New-Object System.Collections.ArrayList

    function Add-BEdge([int]$sx, [int]$sy, [int]$ex, [int]$ey, [int]$dir) {
        $e = [PSCustomObject]@{ sx=$sx; sy=$sy; ex=$ex; ey=$ey; dir=$dir; used=$false }
        $k = "$sx,$sy"
        if (-not $outMap.ContainsKey($k)) { $outMap[$k] = New-Object System.Collections.ArrayList }
        $null = $outMap[$k].Add($e)
        $null = $allEdges.Add($e)
    }

    for ($i = 0; $i -lt $nx; $i++) {
        for ($j = 0; $j -lt $ny; $j++) {
            if (-not $grid[$i, $j]) { continue }
            # Bottom boundary -> East (+X, dir 0)
            if ($j -eq 0 -or -not $grid[$i, ($j - 1)]) { Add-BEdge $i $j ($i + 1) $j 0 }
            # Right boundary -> North (+Y, dir 1)
            if ($i -eq ($nx - 1) -or -not $grid[($i + 1), $j]) { Add-BEdge ($i + 1) $j ($i + 1) ($j + 1) 1 }
            # Top boundary -> West (-X, dir 2)
            if ($j -eq ($ny - 1) -or -not $grid[$i, ($j + 1)]) { Add-BEdge ($i + 1) ($j + 1) $i ($j + 1) 2 }
            # Left boundary -> South (-Y, dir 3)
            if ($i -eq 0 -or -not $grid[($i - 1), $j]) { Add-BEdge $i ($j + 1) $i $j 3 }
        }
    }

    # 5. Trace closed loops with right-turn preference at pinch vertices & collapse collinear points
    foreach ($startEdge in $allEdges) {
        if ($startEdge.used) { continue }
        $loopPts = New-Object System.Collections.ArrayList
        $cur = $startEdge
        $guard = 0
        while ($null -ne $cur -and -not $cur.used -and $guard -lt 5000) {
            $guard++
            $cur.used = $true
            $null = $loopPts.Add([PSCustomObject]@{ gx=$cur.sx; gy=$cur.sy; dir=$cur.dir })
            $nk = "$($cur.ex),$($cur.ey)"
            $cands = $outMap[$nk]
            $nextEdge = $null
            if ($null -ne $cands) {
                # Prefer turning right (dir - 1 mod 4), then straight (dir), then left (dir + 1 mod 4)
                $prefDirs = @( (($cur.dir + 3) % 4), $cur.dir, (($cur.dir + 1) % 4), (($cur.dir + 2) % 4) )
                foreach ($pd in $prefDirs) {
                    foreach ($c in $cands) {
                        if (-not $c.used -and $c.dir -eq $pd) { $nextEdge = $c; break }
                    }
                    if ($null -ne $nextEdge) { break }
                }
            }
            $cur = $nextEdge
        }

        if ($loopPts.Count -ge 4) {
            # Collapse collinear vertices (keep only direction changes!)
            $cleanCoords = New-Object System.Collections.Generic.List[double]
            $n = $loopPts.Count
            for ($k = 0; $k -lt $n; $k++) {
                $prevDir = $loopPts[($k - 1 + $n) % $n].dir
                $curDir  = $loopPts[$k].dir
                if ($prevDir -ne $curDir) {
                    $cleanCoords.Add($xs[$loopPts[$k].gx])
                    $cleanCoords.Add($ys[$loopPts[$k].gy])
                }
            }
            if ($cleanCoords.Count -ge 6) {
                Add-Poly $MS ($cleanCoords.ToArray()) $OutlineLayer $true $OutlineWidth | Out-Null
            }
        }
    }
}

# ==============================================================================
# PART 2: OFFICIAL AUTODESK AUTOCAD 2027 BLOCK LIBRARY IMPORTER & PLACEMENT
# ==============================================================================
function Import-OfficialCadBlocks {
    param($Doc)
    $ms = $Doc.ModelSpace
    $libs = @(
        "C:\Program Files\Autodesk\AutoCAD 2027\Sample\en-us\DesignCenter\Home - Space Planner.dwg",
        "C:\Program Files\Autodesk\AutoCAD 2027\Sample\en-us\DesignCenter\House Designer.dwg",
        "C:\Program Files\Autodesk\AutoCAD 2027\Sample\en-us\DesignCenter\Kitchens.dwg",
        "C:\Program Files\Autodesk\AutoCAD 2027\Sample\en-us\DesignCenter\Landscaping.dwg",
        "C:\Program Files\Autodesk\AutoCAD 2027\Sample\en-us\Dynamic Blocks\Architectural - Metric.dwg"
    )
    foreach ($lib in $libs) {
        if (Test-Path $lib) {
            try {
                $tmp = Invoke-Retry { $ms.InsertBlock([double[]]@(900.0, 900.0, 0.0), $lib, 1.0, 1.0, 1.0, 0.0) }
                Invoke-Retry { $tmp.Delete() } | Out-Null
            } catch {}
        }
    }

    # Normalize entity colors & layers inside the imported blocks we use so they inherit our clean architectural layer styling!
    $usedBlocks = @(
        "Chair - Desk", "Computer Terminal", "Copy Machine", "Desk - 30 x 60 in.",
        "File Cabinet - Letter", "Plant - Rubber or Philodendron",
        "Sofa - Roundback 7 ft.", "Sofa - Roundback Loveseat 5 ft.",
        "Table - Rectangular Woodgrain 60 x 30 in.", "Table - Square Woodgrain 42 x 42 in.",
        "Toilet - top", "Sink - Oval top", "Faucet - Bathroom top",
        "Sink-single - 30 in top", "Refrigerator-2 door - 36 in top", "Microwave",
        "Tree - palm elevation", "Tree - deciduous plan", "Car - sedan  side",
        "Vehicles - Metric"
    )
    foreach ($bn in $usedBlocks) {
        try {
            $bdef = $Doc.Blocks.Item($bn)
            foreach ($ent in $bdef) {
                try { $ent.Layer = "0" } catch {}
                try { $ent.color = 0 } catch {} # 0 = acByBlock (inherits reference's Layer color cleanly!)
                try { $ent.Lineweight = -2 } catch {} # ByBlock
            }
        } catch {}
    }

    # Build a crisp custom multi-curve Architectural Block for our 10-Seat Rounded Conference Table,
    # Curved Executive Reception Desk, and Warehouse Forklift so even specialty items are real CAD blocks!
    try {
        $null = $Doc.Blocks.Item("ARCH_FORKLIFT")
    } catch {
        $fb = $Doc.Blocks.Add([double[]]@(0.0, 0.0, 0.0), "ARCH_FORKLIFT")
        # Forklift centered at (0,0), pointing +X (Length 2.2m incl forks, Width 1.1m)
        Add-Rect $fb -1.10 -0.55 0.35 0.55 "0" | Out-Null                 # Main chassis
        Add-Arc  $fb -1.10  0.00 0.55 90 270 "0" | Out-Null               # Rounded counterweight rear
        Add-Rect $fb -0.75 -0.44 0.10 0.44 "0" | Out-Null                 # Overhead ROPS cage
        Add-Line $fb -0.75 -0.44 0.10 0.44 "0" | Out-Null                 # Cage X brace
        Add-Line $fb -0.75  0.44 0.10 -0.44 "0" | Out-Null
        Add-Rect $fb -0.60 -0.22 -0.25 0.22 "0" | Out-Null                # Driver seat
        Add-Circle $fb -0.05 0.00 0.14 "0" | Out-Null                     # Steering wheel
        Add-Rect $fb  0.35 -0.48 0.50 0.48 "0" | Out-Null                 # Mast carriage
        Add-Rect $fb  0.50 -0.34 1.45 -0.20 "0" | Out-Null                # Left fork tine
        Add-Rect $fb  0.50  0.20 1.45  0.34 "0" | Out-Null                # Right fork tine
        Add-Rect $fb -0.92 -0.62 -0.50 -0.55 "0" | Out-Null               # Rear steer wheel L
        Add-Rect $fb -0.92  0.55 -0.50  0.62 "0" | Out-Null               # Rear steer wheel R
        Add-Rect $fb  0.02 -0.64  0.42 -0.55 "0" | Out-Null               # Front drive wheel L
        Add-Rect $fb  0.02  0.55  0.42  0.64 "0" | Out-Null               # Front drive wheel R
    }
}

# Helper: Insert an Official Block centered at world (cx, cy), rotated by RotDeg, with optional X/Y scale!
# LocalCenter = block's natural bounding center in raw block units; BaseScale = 0.0254 for inch blocks, 0.001 for mm blocks.
function Insert-ProBlock {
    param(
        $MS, [string]$BlockName,
        [double]$cx, [double]$cy,
        [double]$ScaleX = 0.0254, [double]$ScaleY = 0.0254,
        [double]$RotDeg = 0.0,
        [double]$LocalCenterX = 0.0, [double]$LocalCenterY = 0.0,
        [string]$Layer = "A-FURN"
    )
    $rad = $RotDeg * [Math]::PI / 180.0
    $cos = [Math]::Cos($rad); $sin = [Math]::Sin($rad)
    $ox = $LocalCenterX * $ScaleX; $oy = $LocalCenterY * $ScaleY
    # Rotate center offset and subtract from target center so block lands EXACTLY centered at (cx, cy)!
    $ix = $cx - ($ox * $cos - $oy * $sin)
    $iy = $cy - ($ox * $sin + $oy * $cos)
    $ref = $MS.InsertBlock([double[]]@($ix, $iy, 0.0), $BlockName, $ScaleX, $ScaleY, 1.0, $rad)
    $ref.Layer = $Layer
    return $ref
}

# Specialized Precision Architectural Block Wrappers (using Autodesk's verified extents!)
function Place-ProToilet {
    # Autodesk "Toilet - top": W=21 in (0.53m), H=33 in (0.84m), Center=(0, -16.5), Tank at Top (+Y = 0), Bowl extends to -Y (-33)
    # Face="DOWN" -> Rot=0; Face="UP" -> Rot=180; Face="RIGHT" -> Rot=90; Face="LEFT" -> Rot=270
    param($MS, [double]$cx, [double]$cy, [string]$Face = "DOWN", [bool]$WithGrabBars = $false)
    $rot = switch ($Face) { "DOWN" { 0 } "UP" { 180 } "RIGHT" { 90 } "LEFT" { 270 } default { 0 } }
    $sc = 0.022 # Slightly compact 0.46m x 0.72m standard metric WC
    Insert-ProBlock $MS "Toilet - top" $cx $cy $sc $sc $rot 0.0 -16.5 "A-FURN" | Out-Null
    if ($WithGrabBars) {
        Add-Line $MS ($cx - 0.36) ($cy + 0.36) ($cx - 0.36) ($cy - 0.42) "A-GLAZ" | Out-Null
        Add-Line $MS ($cx - 0.36) ($cy + 0.36) ($cx + 0.42) ($cy + 0.36) "A-GLAZ" | Out-Null
    }
}

function Place-ProBasin {
    # Autodesk "Sink - Oval top" + "Faucet - Bathroom top"
    param($MS, [double]$cx, [double]$cy, [double]$RotDeg = 0.0, [double]$Scale = 0.021)
    Insert-ProBlock $MS "Sink - Oval top" $cx $cy $Scale $Scale $RotDeg 0.0 0.0 "A-FURN" | Out-Null
    $rad = ($RotDeg + 90.0) * [Math]::PI / 180.0
    $fx = $cx + 0.14 * [Math]::Cos($rad); $fy = $cy + 0.14 * [Math]::Sin($rad)
    Insert-ProBlock $MS "Faucet - Bathroom top" $fx $fy ($Scale * 0.75) ($Scale * 0.75) $RotDeg 0.0 -1.75 "A-FURN" | Out-Null
}

function Place-ProDeskChair {
    # Autodesk "Chair - Desk": W=21 in (0.53m), H=17 in (0.43m), Center=(0, -8.5), faces +Y at Rot=0
    param($MS, [double]$cx, [double]$cy, [double]$RotDeg = 0.0, [double]$Scale = 0.0254)
    Insert-ProBlock $MS "Chair - Desk" $cx $cy $Scale $Scale $RotDeg 0.0 -8.5 "A-FURN" | Out-Null
}

function Place-ProWorkstation {
    # Complete Autodesk Office Workstation: "Desk - 30 x 60 in." + "Chair - Desk" + "Computer Terminal"!
    # RotDeg=0: Desk horizontal, person sits on BOTTOM (-Y) facing +Y
    # RotDeg=180: Desk horizontal, person sits on TOP (+Y) facing -Y
    param($MS, [double]$cx, [double]$cy, [double]$RotDeg = 0.0, [double]$WScale = 0.0235, [double]$DScale = 0.0245)
    $rad = $RotDeg * [Math]::PI / 180.0; $cos = [Math]::Cos($rad); $sin = [Math]::Sin($rad)
    Insert-ProBlock $MS "Desk - 30 x 60 in." $cx $cy $WScale $DScale $RotDeg 0.0 -15.5 "A-FURN-ACC" | Out-Null
    # Computer Terminal on desk (slightly toward back edge +0.10m in local Y)
    $tx = $cx - (0.10 * $sin); $ty = $cy + (0.10 * $cos)
    Insert-ProBlock $MS "Computer Terminal" $tx $ty 0.022 0.022 $RotDeg 0.0 0.0 "A-FURN" | Out-Null
    # Ergonomic Desk Chair positioned cleanly at local (0, -0.58m)
    $chx = $cx - (-0.56 * $sin); $chy = $cy + (-0.56 * $cos)
    Place-ProDeskChair $MS $chx $chy $RotDeg 0.0245
}

function Place-ProSofa {
    # Autodesk "Sofa - Roundback 7 ft." (W=84 in=2.13m, D=34 in=0.86m) or Loveseat 5 ft (W=60 in=1.52m)
    # Center=(0, -17), back is at +Y (0), seat faces -Y at Rot=0!
    param($MS, [double]$cx, [double]$cy, [double]$RotDeg = 0.0, [bool]$Loveseat = $false, [double]$Scale = 0.0245)
    $bn = if ($Loveseat) { "Sofa - Roundback Loveseat 5 ft." } else { "Sofa - Roundback 7 ft." }
    Insert-ProBlock $MS $bn $cx $cy $Scale $Scale $RotDeg 0.0 -17.0 "A-FURN-ACC" | Out-Null
}

function Place-ProPlant {
    # Autodesk 120-entity "Plant - Rubber or Philodendron" (raw ~37 in -> scale 0.016 = Ø0.60m lush indoor plant!)
    param($MS, [double]$cx, [double]$cy, [double]$Scale = 0.017)
    Insert-ProBlock $MS "Plant - Rubber or Philodendron" $cx $cy $Scale $Scale 0.0 0.69 -1.18 "A-STAIR" | Out-Null
}

function Place-ProVehicle {
    # Autodesk Official Dynamic Block "Vehicles - Metric" (64-entity Sedan Top / Truck Top!)
    # Sedan Top raw: X=[0..4.95m], Y=[-1.09..+1.09m], Center=(+2.48, 0)
    # Truck Top raw: X=[0..4.525m], Y=[-1.07..+1.07m], Center=(+2.26, 0)
    param($MS, [double]$cx, [double]$cy, [string]$ViewType = "Sedan (Top)", [double]$RotDeg = 90.0, [double]$LenScale = 0.86, [double]$WidScale = 0.86, [string]$Layer = "A-FURN")
    $lcx = if ($ViewType -like "Truck*") { 2262.0 } else { 2478.0 }
    $sx = 0.001 * $LenScale; $sy = 0.001 * $WidScale
    $ref = Insert-ProBlock $MS "Vehicles - Metric" $cx $cy $sx $sy $RotDeg $lcx 0.0 $Layer
    foreach ($p in $ref.GetDynamicBlockProperties()) {
        if ($p.PropertyName -eq "Type (view)") { $p.Value = $ViewType; break }
    }
    $ref.Update()
    return $ref
}
