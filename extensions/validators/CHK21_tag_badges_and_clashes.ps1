# ==============================================================================
# CHK21_tag_badges_and_clashes.ps1 - Window/shutter tag clearance & tag overlap
# ==============================================================================
# Core CHK12E checks door tag_pos against walls, columns, swings, and fixtures,
# but never checks window/shutter tag_pos OR pairwise collisions between two tag
# bubbles on the same floor. Stacked tag circles make architectural plans unreadable.
# Origin: Madinah mixed-use A-101/A-102 visual review (overlapping door/window tags).
foreach ($chk21Fl in @($spec.floors | Where-Object { $null -ne $_ })) {
    $chk21Fid = [string]$chk21Fl.id
    $chk21Badges = New-Object System.Collections.ArrayList

    # Collect all door, window, and shutter tag bubbles on this floor
    foreach ($grp in @(@("DOOR","doors"), @("WINDOW","windows"), @("SHUTTER","rolling_shutters"))) {
        $cat = $grp[0]; $prop = $grp[1]
        if ($null -eq $chk21Fl.PSObject.Properties[$prop] -or $null -eq $chk21Fl.$prop) { continue }
        foreach ($o in @($chk21Fl.$prop)) {
            if ($null -eq $o -or $null -eq $o.PSObject.Properties['tag_pos'] -or $null -eq $o.tag_pos) { continue }
            $tp = $o.tag_pos
            $bx = [double]$tp.x; $by = [double]$tp.y; $br = [double]$tp.r
            if ($br -le 0.0) { continue }
            $null = $chk21Badges.Add([PSCustomObject]@{ Cat = $cat; Id = [string]$o.id; Tag = [string]$o.tag; x = $bx; y = $by; r = $br })

            # For windows & shutters (not already checked by core CHK12E), verify clear of walls & columns
            if ($cat -ne "DOOR") {
                $tRect = New-RectObj ($bx - $br) ($by - $br) ($bx + $br) ($by + $br)
                foreach ($w in @($chk21Fl.walls)) {
                    if ($null -ne $w -and (Test-RectOverlap $tRect $w 0.005)) {
                        Add-Err "CHK21_WINDOW_TAG_CLASH" $chk21Fid "$($o.id) ($($o.tag)) vs $($w.id)" "Window/shutter tag badge overlaps solid wall; offset tag_pos clear of the wall."
                        break
                    }
                }
                foreach ($col in @($chk21Fl.columns)) {
                    if ($null -ne $col -and (Test-RectOverlap $tRect (Get-ColRect $col 0.0) 0.005)) {
                        Add-Err "CHK21_WINDOW_TAG_CLASH" $chk21Fid "$($o.id) ($($o.tag)) vs $($col.id)" "Window/shutter tag badge overlaps structural column."
                        break
                    }
                }
            }
        }
    }

    # Pairwise tag-bubble overlap check across ALL tags on this floor
    for ($i = 0; $i -lt $chk21Badges.Count; $i++) {
        for ($j = $i + 1; $j -lt $chk21Badges.Count; $j++) {
            $a = $chk21Badges[$i]; $b = $chk21Badges[$j]
            $dx = $a.x - $b.x; $dy = $a.y - $b.y
            $dist = [Math]::Sqrt($dx * $dx + $dy * $dy)
            $minD = ($a.r + $b.r) - 0.015
            if ($dist -lt $minD) {
                Add-Err "CHK21_TAG_OVERLAP" $chk21Fid "$($a.Id)($($a.Tag)) vs $($b.Id)($($b.Tag))" ("Tag bubbles collide (center distance {0:N2}m < sum of radii {1:N2}m); separate tag_pos coordinates." -f $dist, ($a.r + $b.r))
            }
        }
    }
}
