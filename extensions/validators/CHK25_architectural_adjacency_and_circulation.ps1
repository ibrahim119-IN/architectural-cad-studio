# ==============================================================================
# CHK25_architectural_adjacency_and_circulation.ps1 - Privacy & No Pass-Through Flow
# ==============================================================================
# 1. Blocks railroad / pass-through circulation: no independent room may require
#    walking THROUGH a Kitchen, Bedroom, or WC/Bath to reach it (except true
#    private suites: Master Bed -> Dressing/Bath/Jacuzzi/Terrace, Maid -> Maid WC,
#    Guard -> Guard WC, Shop/GM/Supervisor -> private WC/ante-room).
# 2. Blocks wet-zone privacy violations: WC/Bathroom doors opening directly onto
#    Kitchen, Dining, Reception, or Majlis without a lobby/corridor/vestibule.
# 3. Warns when standard interior room doors swing outward into a corridor.
$c25GfId = if ($null -ne $spec.project -and $null -ne $spec.project.PSObject.Properties['ground_floor_id']) { [string]$spec.project.ground_floor_id } else { "GF" }

foreach ($c25Fl in @($spec.floors | Where-Object { $null -ne $_ })) {
    $c25Fid = [string]$c25Fl.id
    if ($null -eq $c25Fl.PSObject.Properties['rooms'] -or $null -eq $c25Fl.rooms) { continue }
    if ($null -eq $c25Fl.PSObject.Properties['doors'] -or $null -eq $c25Fl.doors) { continue }

    $rmMap = @{}
    foreach ($rm in @($c25Fl.rooms)) {
        if ($null -eq $rm) { continue }
        $nm = if ($null -ne $rm.PSObject.Properties['name'] -and -not [string]::IsNullOrWhiteSpace([string]$rm.name)) { ([string]$rm.name).ToUpper() } else { ([string]$rm.id).ToUpper() }
        $rmMap[[string]$rm.id] = [PSCustomObject]@{ Room = $rm; Name = $nm }
    }

    function Get-RoomRole([string]$Rid, [string]$Rname) {
        if ($Rid -eq "EXTERIOR") { return "EXTERIOR" }
        if ($Rname -match "W\.?C|TOILET|BATH|JACUZZI") { return "WET" }
        if ($Rname -match "KITCHEN|PANTRY") { return "KITCHEN" }
        if ($Rname -match "BEDROOM|MASTER") { return "BEDROOM" }
        if ($Rname -match "MAID") { return "MAID" }
        if ($Rname -match "GUARD") { return "GUARD" }
        if ($Rname -match "DRESSING|CLOSET") { return "DRESSING" }
        if ($Rname -match "TERRACE|BALCONY|ROOF") { return "OUTDOOR" }
        if ($Rname -match "DINING|RECEPTION|MAJLIS|MAJLES") { return "FORMAL" }
        if ($Rname -match "LIVING|FAMILY|SALON") { return "LIVING" }
        if ($Rname -match "CORRIDOR|HALL|LOBBY|ENTRANCE|STAIR|CORE|VESTIBULE|WASH|PASSAGE|ANTE") { return "CIRC" }
        if ($Rname -match "SHOP|RETAIL|OFFICE|MANAGER|SUPERVISOR") { return "COMMERCIAL" }
        return "OTHER"
    }

    # Build adjacency graph + Check Rule 2 (Direct WC Privacy)
    $adj = @{}
    foreach ($d in @($c25Fl.doors)) {
        if ($null -eq $d -or $null -eq $d.PSObject.Properties['connects'] -or @($d.connects).Count -lt 2) { continue }
        $u = [string]$d.connects[0]; $v = [string]$d.connects[1]
        if (-not $adj.ContainsKey($u)) { $adj[$u] = New-Object System.Collections.Generic.List[string] }
        if (-not $adj.ContainsKey($v)) { $adj[$v] = New-Object System.Collections.Generic.List[string] }
        $adj[$u].Add($v); $adj[$v].Add($u)

        $uNm = if ($rmMap.ContainsKey($u)) { $rmMap[$u].Name } else { $u.ToUpper() }
        $vNm = if ($rmMap.ContainsKey($v)) { $rmMap[$v].Name } else { $v.ToUpper() }
        $uRole = Get-RoomRole $u $uNm
        $vRole = Get-RoomRole $v $vNm

        # Direct WC/Bath opening straight into Kitchen, Dining, Reception, Majlis, or Living!
        if (($uRole -eq "WET" -and ($vRole -eq "KITCHEN" -or $vRole -eq "FORMAL" -or $vRole -eq "LIVING")) -or
            ($vRole -eq "WET" -and ($uRole -eq "KITCHEN" -or $uRole -eq "FORMAL" -or $uRole -eq "LIVING"))) {
            Add-Err "CHK25_WC_OPENS_TO_PUBLIC" $c25Fid "$($d.id) ($u <-> $v)" "Wet room (WC/Bath) opens directly into Kitchen/Dining/Reception/Living without an intervening corridor, wash lobby, or vestibule!"
        }

        # Check Rule 3: Standard non-exit interior door swinging outward into Corridor/Hall
        $dtp = if ($null -ne $d.PSObject.Properties['type']) { ([string]$d.type).ToLower() } else { "" }
        $isAda = ($null -ne $d.PSObject.Properties['is_ada'] -and [bool]$d.is_ada)
        $isFire = ([string]$d.tag -match "^FE|^FD")
        if ($dtp -eq "single" -and -not $isAda -and -not $isFire -and $u -ne "EXTERIOR" -and $v -ne "EXTERIOR") {
            $corrSide = if ($uRole -eq "CIRC" -and $vRole -ne "CIRC") { $u } elseif ($vRole -eq "CIRC" -and $uRole -ne "CIRC") { $v } else { "" }
            $roomSide = if ($corrSide -eq $u) { $v } elseif ($corrSide -eq $v) { $u } else { "" }
            if ($corrSide -ne "" -and $rmMap.ContainsKey($corrSide) -and $rmMap.ContainsKey($roomSide)) {
                $rmArea = 0.0
                foreach ($rr in @($rmMap[$roomSide].Room.rects)) { $rmArea += [Math]::Abs([double]$rr.x2 - [double]$rr.x1) * [Math]::Abs([double]$rr.y2 - [double]$rr.y1) }
                if ($rmArea -ge 2.6) {
                    $ori = [string]$d.orientation; $sw = [string]$d.swing
                    $px = ([double]$d.x1 + [double]$d.x2) * 0.5; $py = ([double]$d.y1 + [double]$d.y2) * 0.5
                    if ($ori -eq "H") { $py = if ($sw -eq "UP") { [double]$d.y2 + 0.35 } else { [double]$d.y1 - 0.35 } }
                    else              { $px = if ($sw -eq "RIGHT") { [double]$d.x2 + 0.35 } else { [double]$d.x1 - 0.35 } }
                    $ptR = New-RectObj ($px - 0.05) ($py - 0.05) ($px + 0.05) ($py + 0.05)
                    $hitsCorr = $false
                    foreach ($cr in @($rmMap[$corrSide].Room.rects)) { if (Test-RectOverlap $ptR $cr 0.005) { $hitsCorr = $true; break } }
                    if ($hitsCorr) {
                        Add-Warn "CHK25_OUTWARD_CORRIDOR_SWING" $c25Fid "$($d.id) ($($d.tag))" ("Door swings outward into circulation space '$corrSide' instead of inward into '$roomSide' ({0:N1} m2)." -f $rmArea)
                    }
                }
            }
        }
    }

    # Check Rule 1: Pass-through BFS (cannot traverse THROUGH Kitchen, Bedroom, or WC/Bath to reach unrelated rooms!)
    $seeds = New-Object System.Collections.Generic.Queue[string]
    $visited = New-Object System.Collections.Generic.HashSet[string]
    if ($c25Fid -eq $c25GfId) {
        $seeds.Enqueue("EXTERIOR"); $null = $visited.Add("EXTERIOR")
    } else {
        # Only true vertical core arrival rooms (STAIR, CORE, ELEV) seed upper floors; fallback to main CORR/LOBBY only if no core room exists
        foreach ($rid in $rmMap.Keys) {
            if ($rid -match "STAIR|CORE|ELEV" -or $rmMap[$rid].Name -match "STAIR|CORE|ELEV") {
                $seeds.Enqueue($rid); $null = $visited.Add($rid)
            }
        }
        if ($seeds.Count -eq 0) {
            foreach ($rid in $rmMap.Keys) {
                if ($rid -match "CORR|LOBBY" -or $rmMap[$rid].Name -match "CORR|LOBBY") {
                    $seeds.Enqueue($rid); $null = $visited.Add($rid)
                }
            }
        }
    }
    while ($seeds.Count -gt 0) {
        $cur = $seeds.Dequeue()
        if (-not $adj.ContainsKey($cur)) { continue }
        $curNm   = if ($rmMap.ContainsKey($cur)) { $rmMap[$cur].Name } else { $cur.ToUpper() }
        $curRole = Get-RoomRole $cur $curNm

        # Restrict onward traversal out of private/service terminal rooms!
        foreach ($nxt in $adj[$cur]) {
            if ($visited.Contains($nxt)) { continue }
            $nxtNm   = if ($rmMap.ContainsKey($nxt)) { $rmMap[$nxt].Name } else { $nxt.ToUpper() }
            $nxtRole = Get-RoomRole $nxt $nxtNm

            $allowedStep = $true
            if ($curRole -eq "KITCHEN") {
                # Kitchen may lead ONLY to exterior service door, pantry/store, laundry, or dining — NEVER to a general hall/bedroom/cinema/WC!
                if ($nxtRole -notin @("EXTERIOR", "FORMAL", "OTHER") -and $nxtNm -notmatch "STORE|PANTRY|LAUNDRY|YARD|TERRACE") { $allowedStep = $false }
                if ($nxtNm -match "HALL|CORR|CINEMA|BED|WC|W\.C|BATH") { $allowedStep = $false }
            } elseif ($curRole -eq "BEDROOM") {
                # Bedroom may lead ONLY to its own en-suite Bath/WC, Dressing, Jacuzzi, or private Terrace/Balcony!
                if ($nxtRole -notin @("WET", "DRESSING", "OUTDOOR")) { $allowedStep = $false }
            } elseif ($curRole -eq "WET") {
                # Never pass through a bathroom/WC to reach another room (except Master Bath <-> Dressing/Jacuzzi)
                if ($nxtNm -notmatch "JACUZZI|SHOWER|DRESSING") { $allowedStep = $false }
            }
            if ($allowedStep) {
                $null = $visited.Add($nxt)
                $seeds.Enqueue($nxt)
            }
        }
    }
    foreach ($rid in $rmMap.Keys) {
        $rm = $rmMap[$rid].Room
        $reqAcc = if ($null -ne $rm.PSObject.Properties['requires_access']) { [bool]$rm.requires_access } else { $true }
        if ($reqAcc -and -not $visited.Contains($rid)) {
            Add-Err "CHK25_PASSTHROUGH_VIOLATION" $c25Fid "$rid ($($rmMap[$rid].Name))" "Room can ONLY be reached by walking through a Kitchen, Bedroom, or Bathroom! Provide independent corridor/lobby access."
        }
    }
}
