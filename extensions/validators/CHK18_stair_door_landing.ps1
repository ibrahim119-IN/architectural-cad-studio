# ==============================================================================
# CHK18_stair_door_landing.ps1 - Doors swinging onto stair landings
# ==============================================================================
# A door that opens into a stair room (connects[] contains an id with STAIR) and
# whose leaf swings over a landing must leave at least half of the required stair
# width clear: (landing length along the door wall) - (leaf width) >= 0.5 * minimum
# flight width (tolerances.min_flight_width_m, default 1.12 m). SBC 201 1011.6 /
# IBC 1005.7.1.  Origin: Madinah mixed-use project - 1.00 m leaves left 0.55 m.
$chk18MinFlight = 1.12
if ($null -ne $tol -and $null -ne $tol.PSObject.Properties['min_flight_width_m']) { $chk18MinFlight = [double]$tol.min_flight_width_m }
foreach ($chk18F in $spec.floors) {
    if ($null -eq $chk18F.doors -or $null -eq $chk18F.PSObject.Properties['stairs'] -or $null -eq $chk18F.stairs) { continue }
    foreach ($d in $chk18F.doors) {
        if ($null -eq $d.PSObject.Properties['connects'] -or $null -eq $d.connects) { continue }
        $toStair = $false
        foreach ($c in $d.connects) { if (([string]$c).ToUpper().Contains("STAIR")) { $toStair = $true } }
        if (-not $toStair -or [string]$d.type -eq "sliding") { continue }
        $x1 = [double]$d.x1; $x2 = [double]$d.x2; $y1 = [double]$d.y1; $y2 = [double]$d.y2
        $vert = ([string]$d.orientation -ne "H")
        $leaf = if ($vert) { $y2 - $y1 } else { $x2 - $x1 }
        # swept square of the leaf on the swing side
        if ($vert) { $sweep = if ([string]$d.swing -eq "RIGHT") { New-RectObj $x2 $y1 ($x2 + $leaf) $y2 } else { New-RectObj ($x1 - $leaf) $y1 $x1 $y2 } }
        else { $sweep = if ([string]$d.swing -eq "UP") { New-RectObj $x1 $y2 $x2 ($y2 + $leaf) } else { New-RectObj $x1 ($y1 - $leaf) $x2 $y1 } }
        foreach ($st in $chk18F.stairs) {
            if ($null -eq $st.PSObject.Properties['landings'] -or $null -eq $st.landings) { continue }
            foreach ($ld in $st.landings) {
                $lr = New-RectObj ([double]$ld.x1) ([double]$ld.y1) ([double]$ld.x2) ([double]$ld.y2)
                if (-not (Test-RectOverlap $sweep $lr 0.01)) { continue }
                $along = if ($vert) { $lr.y2 - $lr.y1 } else { $lr.x2 - $lr.x1 }
                $clear = $along - $leaf
                if ($clear -lt (0.5 * $chk18MinFlight) - 0.001) {
                    Add-Err "CHK18_STAIR_DOOR_LANDING" $chk18F.id ("{0} | {1}" -f $d.id, $ld.id) ("Door {0} swings onto landing {1}: {2:N2} m left clear, need >= {3:N2} m (half the stair width)." -f $d.id, $ld.id, $clear, (0.5 * $chk18MinFlight))
                }
            }
        }
    }
}
