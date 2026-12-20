# ==============================================================================
# CHK23_room_proportions_and_min_dims.ps1 - Architectural Room Proportions & Min Widths
# ==============================================================================
# Enforces human-scale minimum clear room dimensions (Neufert / SBC 201 / SBC 1101)
# so generated layouts never produce unusable narrow bedrooms, kitchens, or baths,
# and warns when habitable rooms exceed 2.75:1 bowling-alley proportions.
foreach ($c23Fl in @($spec.floors | Where-Object { $null -ne $_ })) {
    $c23Fid = [string]$c23Fl.id
    $c23IsBase = (($null -ne $c23Fl.PSObject.Properties['is_basement'] -and [bool]$c23Fl.is_basement) -or ($null -ne $c23Fl.PSObject.Properties['ffl_m'] -and [double]$c23Fl.ffl_m -lt -0.1))
    if ($c23IsBase) { continue }
    if ($null -eq $c23Fl.PSObject.Properties['rooms'] -or $null -eq $c23Fl.rooms) { continue }

    foreach ($rm in @($c23Fl.rooms)) {
        if ($null -eq $rm -or $null -eq $rm.PSObject.Properties['rects'] -or @($rm.rects).Count -eq 0) { continue }
        if ($null -ne $rm.PSObject.Properties['is_outdoor'] -and [bool]$rm.is_outdoor) { continue }
        $rIdUp = ([string]$rm.id).ToUpper()
        $rName = if ($null -ne $rm.PSObject.Properties['name'] -and -not [string]::IsNullOrWhiteSpace([string]$rm.name)) { ([string]$rm.name).ToUpper() } else { $rIdUp }
        if ($rName -match "ROOF|TERRACE|BALCONY|CARPORT|GARAGE|PARKING|DRIVEWAY|STAIR|ELEV|LIFT|SHAFT|CORRIDOR|HALL|LOBBY|WAITING|ENTRANCE|VESTIBULE|PASSAGE|ANTE|ARCHIVE|STORE|CLOSET|DRESSING|LAUNDRY|PUMP|ELECTRICAL|LV|WAREHOUSE|SERVICE|WASH") { continue }
        if ($rIdUp -match "LOBBY|CORR|HALL|STAIR|ELEV|SHAFT") { continue }

        # Evaluate largest clear rectangle of room
        $bestW = 0.0; $bestH = 0.0; $bestA = -1.0
        foreach ($rr in @($rm.rects)) {
            $rw = [Math]::Abs([double]$rr.x2 - [double]$rr.x1)
            $rh = [Math]::Abs([double]$rr.y2 - [double]$rr.y1)
            $ra = $rw * $rh
            if ($ra -gt $bestA) { $bestA = $ra; $bestW = $rw; $bestH = $rh }
        }
        if ($bestA -le 0.01) { continue }
        $minDim = [Math]::Min($bestW, $bestH)
        $maxDim = [Math]::Max($bestW, $bestH)
        $ratio  = if ($minDim -gt 0.01) { $maxDim / $minDim } else { 99.0 }

        # Check wet rooms FIRST so 'MAID W.C' or 'MAJLES W.C' classifies as WC, not Maid/Majles!
        $reqMin = 0.0; $catLbl = ""
        if ($rName -match "BATHROOM|MASTER BATH|FAMILY BATH")        { $reqMin = 1.50; $catLbl = "Full Bathroom" }
        elseif ($rName -match "W\.?C|TOILET")                        { $reqMin = 1.05; $catLbl = "WC/Toilet" }
        elseif ($rName -match "MASTER.*BED|MASTER.*SUITE")           { $reqMin = 3.20; $catLbl = "Master Bedroom" }
        elseif ($rName -match "BEDROOM|SLEEP")                       { $reqMin = 2.75; $catLbl = "Bedroom" }
        elseif ($rName -match "LIVING|RECEPTION|MAJLIS|MAJLES|SALON"){ $reqMin = 3.20; $catLbl = "Living/Reception" }
        elseif ($rName -match "DINING")                              { $reqMin = 2.80; $catLbl = "Dining" }
        elseif ($rName -match "KITCHEN")                             { $reqMin = 2.00; $catLbl = "Kitchen" }
        elseif ($rName -match "MAID")                                { $reqMin = 1.90; $catLbl = "Maid Room" }

        if ($reqMin -gt 0.0 -and $minDim -lt ($reqMin - 0.02)) {
            Add-Err "CHK23_ROOM_TOO_NARROW" $c23Fid "$($rm.id) ($rName)" ("$catLbl clear width {0:N2}m < {1:N2}m architectural minimum ({2:N2}x{3:N2}m)." -f $minDim, $reqMin, $bestW, $bestH)
        }
        if ($rName -notmatch "W\.?C|TOILET|BATH" -and $rName -match "BEDROOM|LIVING|RECEPTION|MAJLIS|MAJLES|DINING" -and $ratio -gt 2.75 -and $maxDim -gt 5.0) {
            Add-Warn "CHK23_ROOM_ASPECT_RATIO" $c23Fid "$($rm.id) ($rName)" ("Habitable room aspect ratio {0:N2}:1 ({1:N2}x{2:N2}m) exceeds 2.75:1 proportion guideline." -f $ratio, $bestW, $bestH)
        }
    }
}
