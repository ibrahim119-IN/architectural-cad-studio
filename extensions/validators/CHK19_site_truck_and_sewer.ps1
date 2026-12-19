# ==============================================================================
# CHK19_site_truck_and_sewer.ps1 - Service-vehicle path & site sewer network
# ==============================================================================
# Optional block "site" (or "_site") in plan_spec.json:
#   truck: { L, W, R_outer, ref_point, wheelbase, front_overhang, rear_overhang,
#            path_fwd, path_rev, path_out }       (points = rear-axle midpoint)
#   sewer_route: [[x,y],...]  sewer_branches: [[[x,y],...],...]
#   inspection_chambers: [{id,cx,cy,s,cover}]
# Truck: ref_point must be declared; every bend of a path (circumradius of three
#   consecutive points) must be >= the minimum rear-axle radius
#   sqrt(R_outer^2 - (wheelbase+front_overhang)^2) - W/2; when the reverse path ends
#   inside a GF rolling shutter, the whole body must be past the shutter wall.
# Sewer: every change of direction needs a chamber; chambers lying on a truck path
#   need cover "D400"; every GF stack needs a branch (or the main) starting at it;
#   no pipe may pass under a room named PUMP or ELECTRICAL.
# Origin: Madinah mixed-use project (truck path read as front axle was infeasible;
#   chamber missing at a bend; stack S1/S2 had no branch).
$chk19Site = $null
if ($null -ne $spec.PSObject.Properties['site']) { $chk19Site = $spec.site } elseif ($null -ne $spec.PSObject.Properties['_site']) { $chk19Site = $spec._site }
function Get-Chk19Pts($arr) { $o = @(); if ($null -ne $arr) { foreach ($p in $arr) { $o += ,@([double]$p[0], [double]$p[1]) } }; return ,$o }
function Get-Chk19SegDist($px, $py, $ax, $ay, $bx, $by) {
    $dx = $bx - $ax; $dy = $by - $ay; $L2 = $dx * $dx + $dy * $dy
    $t = 0.0; if ($L2 -gt 1e-12) { $t = [Math]::Max([double]0.0, [Math]::Min([double]1.0, [double]((($px - $ax) * $dx + ($py - $ay) * $dy) / $L2))) }
    $qx = $ax + $t * $dx; $qy = $ay + $t * $dy
    return [Math]::Sqrt(($px - $qx) * ($px - $qx) + ($py - $qy) * ($py - $qy))
}
$chk19Gf = $null
if ($null -ne $spec.project -and $null -ne $spec.project.PSObject.Properties['ground_floor_id']) { foreach ($f in $spec.floors) { if ([string]$f.id -eq [string]$spec.project.ground_floor_id) { $chk19Gf = $f } } }
if ($null -eq $chk19Gf -and $spec.floors.Count -gt 0) { $chk19Gf = $spec.floors[0] }
$chk19Paths = @()
if ($null -ne $chk19Site -and $null -ne $chk19Site.PSObject.Properties['truck'] -and $null -ne $chk19Site.truck) {
    $tk = $chk19Site.truck
    if ($null -eq $tk.PSObject.Properties['ref_point'] -or [string]::IsNullOrWhiteSpace([string]$tk.ref_point)) {
        Add-Err "CHK19_TRUCK_REF_POINT" "SITE" "truck" "Truck path has no ref_point: declare which point the path traces (e.g. rear_axle_mid)."
    }
    foreach ($nm in @("path_fwd", "path_rev", "path_out")) { if ($null -ne $tk.PSObject.Properties[$nm]) { $chk19Paths += ,@($nm, (Get-Chk19Pts $tk.$nm)) } }
    $hasGeo = ($null -ne $tk.PSObject.Properties['wheelbase'] -and $null -ne $tk.PSObject.Properties['front_overhang'] -and $null -ne $tk.PSObject.Properties['R_outer'] -and $null -ne $tk.PSObject.Properties['W'])
    if ($hasGeo) {
        $wbf = [double]$tk.wheelbase + [double]$tk.front_overhang
        $ro = [double]$tk.R_outer
        if ($ro -gt $wbf) {
            $rmin = [Math]::Sqrt($ro * $ro - $wbf * $wbf) - [double]$tk.W / 2.0
            foreach ($pp in $chk19Paths) {
                $pts = $pp[1]
                for ($i = 1; $i -lt $pts.Count - 1; $i++) {
                    $a = $pts[$i - 1]; $b = $pts[$i]; $c = $pts[$i + 1]
                    $ab = [Math]::Sqrt([Math]::Pow($b[0] - $a[0], 2) + [Math]::Pow($b[1] - $a[1], 2))
                    $bc = [Math]::Sqrt([Math]::Pow($c[0] - $b[0], 2) + [Math]::Pow($c[1] - $b[1], 2))
                    $ca = [Math]::Sqrt([Math]::Pow($a[0] - $c[0], 2) + [Math]::Pow($a[1] - $c[1], 2))
                    $cross = [Math]::Abs(($b[0] - $a[0]) * ($c[1] - $a[1]) - ($b[1] - $a[1]) * ($c[0] - $a[0]))
                    if ($cross -lt 1e-6) { continue }
                    $rc = ($ab * $bc * $ca) / (2.0 * $cross)
                    if ($rc -lt $rmin - 0.05) {
                        Add-Err "CHK19_TRUCK_RADIUS" "SITE" ("truck.{0}[{1}]" -f $pp[0], $i) ("Truck {0} bends at radius {1:N2} m, below the minimum rear-axle radius {2:N2} m." -f $pp[0], $rc, $rmin)
                    }
                }
            }
        }
        # parked body behind the shutter line
        $rev = $null; foreach ($pp in $chk19Paths) { if ($pp[0] -eq "path_rev") { $rev = $pp[1] } }
        if ($null -ne $rev -and $rev.Count -ge 2 -and $null -ne $chk19Gf -and $null -ne $chk19Gf.PSObject.Properties['rolling_shutters'] -and $null -ne $chk19Gf.rolling_shutters) {
            $p = $rev[$rev.Count - 1]; $q = $rev[$rev.Count - 2]
            $dx = $p[0] - $q[0]; $dy = $p[1] - $q[1]; $dl = [Math]::Sqrt($dx * $dx + $dy * $dy)
            if ($dl -gt 1e-6) {
                $dx /= $dl; $dy /= $dl
                $fx = $p[0] - $dx * $wbf; $fy = $p[1] - $dy * $wbf
                foreach ($rs in $chk19Gf.rolling_shutters) {
                    if ([string]$rs.orientation -ne "H") { continue }
                    if ($p[0] -lt [double]$rs.x1 -or $p[0] -gt [double]$rs.x2) { continue }
                    $wallFar = if ($dy -gt 0) { [double]$rs.y2 } else { [double]$rs.y1 }
                    $inside = if ($dy -gt 0) { $fy -ge $wallFar } else { $fy -le $wallFar }
                    if (-not $inside) {
                        Add-Err "CHK19_TRUCK_PARKED_PAST_SHUTTER" "SITE" $rs.id ("Parked truck front end at y={0:N2} has not cleared shutter {1} (wall face y={2:N2}); the shutter cannot close." -f $fy, $rs.id, $wallFar)
                    }
                }
            }
        }
    }
}
if ($null -ne $chk19Site -and $null -ne $chk19Site.PSObject.Properties['sewer_route'] -and $null -ne $chk19Site.sewer_route) {
    $ics = @(); if ($null -ne $chk19Site.PSObject.Properties['inspection_chambers'] -and $null -ne $chk19Site.inspection_chambers) { $ics = @($chk19Site.inspection_chambers) }
    $lines = @(); $lines += ,(Get-Chk19Pts $chk19Site.sewer_route)
    if ($null -ne $chk19Site.PSObject.Properties['sewer_branches'] -and $null -ne $chk19Site.sewer_branches) { foreach ($br in $chk19Site.sewer_branches) { $lines += ,(Get-Chk19Pts $br) } }
    $main = $lines[0]
    for ($i = 1; $i -lt $main.Count - 1; $i++) {
        $hit = $false
        foreach ($ic in $ics) { if ([Math]::Abs([double]$ic.cx - $main[$i][0]) -le 0.05 -and [Math]::Abs([double]$ic.cy - $main[$i][1]) -le 0.05) { $hit = $true } }
        if (-not $hit) { Add-Err "CHK19_SEWER_BEND_NO_CHAMBER" "SITE" ("sewer_route[{0}]" -f $i) ("Sewer main changes direction at ({0:N2}, {1:N2}) without an inspection chamber." -f $main[$i][0], $main[$i][1]) }
    }
    $halfW = 1.15; if ($null -ne $chk19Site.PSObject.Properties['truck'] -and $null -ne $chk19Site.truck -and $null -ne $chk19Site.truck.PSObject.Properties['W']) { $halfW = [double]$chk19Site.truck.W / 2.0 }
    foreach ($ic in $ics) {
        $cov = ""; if ($null -ne $ic.PSObject.Properties['cover']) { $cov = [string]$ic.cover }
        $near = $false
        foreach ($pp in $chk19Paths) { $pts = $pp[1]; for ($k = 0; $k -lt $pts.Count - 1; $k++) { if ((Get-Chk19SegDist ([double]$ic.cx) ([double]$ic.cy) $pts[$k][0] $pts[$k][1] $pts[$k + 1][0] $pts[$k + 1][1]) -le ($halfW + 0.30)) { $near = $true } } }
        if ($near -and $cov -ne "D400") { Add-Err "CHK19_CHAMBER_UNDER_TRUCK" "SITE" $ic.id ("Inspection chamber {0} lies in the truck swept path; specify cover = D400." -f $ic.id) }
    }
    if ($null -ne $chk19Gf) {
        if ($null -ne $chk19Gf.PSObject.Properties['shafts'] -and $null -ne $chk19Gf.shafts) {
            foreach ($sh in $chk19Gf.shafts) {
                $cx = ([double]$sh.x1 + [double]$sh.x2) / 2.0; $cy = ([double]$sh.y1 + [double]$sh.y2) / 2.0
                $served = $false
                foreach ($ln in $lines) { if ($ln.Count -gt 0) { foreach ($end in @($ln[0], $ln[$ln.Count - 1])) { if ([Math]::Abs($end[0] - $cx) -le 0.5 -and [Math]::Abs($end[1] - $cy) -le 0.5) { $served = $true } } } }
                if (-not $served) { Add-Err "CHK19_STACK_NO_BRANCH" $chk19Gf.id $sh.id ("Stack shaft {0} has no sewer branch starting at it." -f $sh.id) }
            }
        }
        if ($null -ne $chk19Gf.rooms) {
            foreach ($rm in $chk19Gf.rooms) {
                $nmU = ([string]$rm.name).ToUpper()
                if (-not ($nmU.Contains("PUMP") -or $nmU.Contains("ELECTRICAL"))) { continue }
                foreach ($rr in $rm.rects) {
                    foreach ($ln in $lines) {
                        for ($k = 0; $k -lt $ln.Count - 1; $k++) {
                            $a = $ln[$k]; $b = $ln[$k + 1]; $cut = $false
                            for ($s = 0; $s -le 40; $s++) { $t = $s / 40.0; $x = $a[0] + ($b[0] - $a[0]) * $t; $y = $a[1] + ($b[1] - $a[1]) * $t
                                if ($x -gt [double]$rr.x1 + 0.01 -and $x -lt [double]$rr.x2 - 0.01 -and $y -gt [double]$rr.y1 + 0.01 -and $y -lt [double]$rr.y2 - 0.01) { $cut = $true } }
                            if ($cut) { Add-Err "CHK19_SEWER_UNDER_MEP_ROOM" $chk19Gf.id $rm.id ("A sewer pipe passes under {0}; reroute it outside the room." -f $rm.name) }
                        }
                    }
                }
            }
        }
    }
}
