# ==============================================================================
# CHK17_ada_door_zone_and_grabs.ps1 - ADA door clear zones & ADA WC grab bars
# ==============================================================================
# (a) For every door with is_ada=true, the floor clear zone in front of the leaf
#     (pull side = swing side, ada_pull_approach_m deep; push side ada_push_approach_m
#     deep, both as wide as the opening) must be free of shafts and fixtures.
#     Core CHK02 only tests walls, ramps and stair flights against those boxes.
# (b) Every ADA toilet must have a side grab bar >= 1.07 m long (ADA 604.5.1) and,
#     when its bars are modelled, the side bar must start <= 0.305 m from the rear wall.
# Origin: Madinah mixed-use project - a shaft and a basin sat inside the pull zone
# of the accessible WC door; the side grab bar was only 0.80 m.
$chk17Pull = 1.5; $chk17Push = 1.2
if ($null -ne $tol) {
    if ($null -ne $tol.PSObject.Properties['ada_pull_approach_m']) { $chk17Pull = [double]$tol.ada_pull_approach_m }
    if ($null -ne $tol.PSObject.Properties['ada_push_approach_m']) { $chk17Push = [double]$tol.ada_push_approach_m }
}
foreach ($chk17F in $spec.floors) {
    $chk17Obs = @()
    if ($null -ne $chk17F.PSObject.Properties['shafts'] -and $null -ne $chk17F.shafts) { foreach ($s in $chk17F.shafts) { $chk17Obs += ,@($s.id, (New-RectObj ([double]$s.x1) ([double]$s.y1) ([double]$s.x2) ([double]$s.y2))) } }
    if ($null -ne $chk17F.PSObject.Properties['fixtures'] -and $null -ne $chk17F.fixtures) { foreach ($fx in $chk17F.fixtures) { $b = $fx.body_rect; $chk17Obs += ,@($fx.id, (New-RectObj ([double]$b.x1) ([double]$b.y1) ([double]$b.x2) ([double]$b.y2))) } }
    if ($null -ne $chk17F.doors) {
        foreach ($d in $chk17F.doors) {
            if ($null -eq $d.PSObject.Properties['is_ada'] -or -not [bool]$d.is_ada) { continue }
            if ([string]$d.type -eq "sliding") { continue }
            $sw = [string]$d.swing
            $x1 = [double]$d.x1; $x2 = [double]$d.x2; $y1 = [double]$d.y1; $y2 = [double]$d.y2
            $zones = @()
            if ([string]$d.orientation -eq "H") {
                $up = if ($sw -eq "UP") { $chk17Pull } else { $chk17Push }
                $dn = if ($sw -eq "DOWN") { $chk17Pull } else { $chk17Push }
                $zones += ,(New-RectObj $x1 $y2 $x2 ($y2 + $up)); $zones += ,(New-RectObj $x1 ($y1 - $dn) $x2 $y1)
            } else {
                $rt = if ($sw -eq "RIGHT") { $chk17Pull } else { $chk17Push }
                $lf = if ($sw -eq "LEFT") { $chk17Pull } else { $chk17Push }
                $zones += ,(New-RectObj $x2 $y1 ($x2 + $rt) $y2); $zones += ,(New-RectObj ($x1 - $lf) $y1 $x1 $y2)
            }
            foreach ($z in $zones) {
                foreach ($o in $chk17Obs) {
                    if (Test-RectOverlap $z $o[1] 0.005) {
                        Add-Err "CHK17_ADA_ZONE_BLOCKED" $chk17F.id ("{0} | {1}" -f $d.id, $o[0]) ("Accessible door {0}: clear maneuvering zone is obstructed by {1}." -f $d.id, $o[0])
                    }
                }
            }
        }
    }
    if ($null -ne $chk17F.PSObject.Properties['fixtures'] -and $null -ne $chk17F.fixtures) {
        foreach ($fx in $chk17F.fixtures) {
            if ([string]$fx.kind -ne "toilet" -or $null -eq $fx.PSObject.Properties['is_ada'] -or -not [bool]$fx.is_ada) { continue }
            $best = 0.0; $bestBar = $null
            if ($null -ne $fx.PSObject.Properties['grab_bars'] -and $null -ne $fx.grab_bars) {
                foreach ($g in $fx.grab_bars) {
                    $len = [Math]::Max([double]([double]$g.x2 - [double]$g.x1), [double]([double]$g.y2 - [double]$g.y1))
                    if ($len -gt $best) { $best = $len; $bestBar = $g }
                }
            }
            if ($best -lt 1.065) {
                Add-Err "CHK17_ADA_GRAB_BAR" $chk17F.id $fx.id ("Accessible toilet {0}: longest side grab bar is {1:N2} m (min 1.07 m)." -f $fx.id, $best)
            } elseif ([string]$fx.wall_face -eq "TOP" -and $null -ne $fx.PSObject.Properties['anchor_y']) {
                $gap = [double]$fx.anchor_y - [double]$bestBar.y2
                if ($gap -gt 0.31) { Add-Err "CHK17_ADA_GRAB_BAR" $chk17F.id $fx.id ("Accessible toilet {0}: side grab bar starts {1:N3} m from the rear wall (max 0.305 m)." -f $fx.id, $gap) }
            }
        }
    }
}
