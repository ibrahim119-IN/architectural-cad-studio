# ==============================================================================
# CHK24_daylight_and_blind_walls.ps1 - Habitable Daylighting & Blind Neighbor Protection
# ==============================================================================
# 1. Blocks exterior windows placed on a zero-setback blind neighbor property wall
#    (within 0.35m of any side listed in site.neighbors).
# 2. Blocks residential habitable rooms (Bedroom, Living, Reception, Dining, Majlis,
#    Maid) that have ZERO exterior windows/glazed doors, and warns if WFR < 8%.
$c24Site = if ($null -ne $spec.PSObject.Properties['site'] -and $null -ne $spec.site) { $spec.site } elseif ($null -ne $spec.PSObject.Properties['_site'] -and $null -ne $spec._site) { $spec._site } else { $null }
$c24Pb   = if ($null -ne $spec.project -and $null -ne $spec.project.PSObject.Properties['plot_bounds']) { $spec.project.plot_bounds } else { $null }
$c24Neighbors = @()
if ($null -ne $c24Site -and $null -ne $c24Site.PSObject.Properties['neighbors'] -and $null -ne $c24Site.neighbors) {
    foreach ($np in $c24Site.neighbors.PSObject.Properties) {
        $c24Neighbors += ([string]$np.Name).ToUpper().Substring(0, 1)
    }
}

foreach ($c24Fl in @($spec.floors | Where-Object { $null -ne $_ })) {
    $c24Fid = [string]$c24Fl.id
    $c24IsBase = (($null -ne $c24Fl.PSObject.Properties['is_basement'] -and [bool]$c24Fl.is_basement) -or ($null -ne $c24Fl.PSObject.Properties['ffl_m'] -and [double]$c24Fl.ffl_m -lt -0.1))
    if ($c24IsBase) { continue }

    $c24Wins = @(if ($null -ne $c24Fl.PSObject.Properties['windows'] -and $null -ne $c24Fl.windows) { $c24Fl.windows })
    $c24Doors = @(if ($null -ne $c24Fl.PSObject.Properties['doors'] -and $null -ne $c24Fl.doors) { $c24Fl.doors })

    # Check 1: Zero-setback blind neighbor wall window ban
    if ($null -ne $c24Pb -and $c24Neighbors.Count -gt 0) {
        foreach ($w in $c24Wins) {
            if ($null -eq $w) { continue }
            $ori = if ($null -ne $w.PSObject.Properties['orientation']) { [string]$w.orientation } else { "H" }
            if ($ori -eq "H" -and ($c24Neighbors -contains "N") -and [double]$w.y2 -ge ([double]$c24Pb.y2 - 0.35)) {
                Add-Err "CHK24_WINDOW_ON_BLIND_BOUNDARY" $c24Fid "$($w.id) ($($w.tag))" "Window placed directly on North zero-setback neighbor boundary (y=$([double]$w.y2)); setback >= 1.50m or relocate window to legal facade/lightwell."
            }
            if ($ori -eq "H" -and ($c24Neighbors -contains "S") -and [double]$w.y1 -le ([double]$c24Pb.y1 + 0.35)) {
                Add-Err "CHK24_WINDOW_ON_BLIND_BOUNDARY" $c24Fid "$($w.id) ($($w.tag))" "Window placed directly on South zero-setback neighbor boundary."
            }
            if ($ori -eq "V" -and ($c24Neighbors -contains "E") -and [double]$w.x2 -ge ([double]$c24Pb.x2 - 0.35)) {
                Add-Err "CHK24_WINDOW_ON_BLIND_BOUNDARY" $c24Fid "$($w.id) ($($w.tag))" "Window placed directly on East zero-setback neighbor boundary (x=$([double]$w.x2)); setback >= 1.50m or relocate window to legal facade/lightwell."
            }
            if ($ori -eq "V" -and ($c24Neighbors -contains "W") -and [double]$w.x1 -le ([double]$c24Pb.x1 + 0.35)) {
                Add-Err "CHK24_WINDOW_ON_BLIND_BOUNDARY" $c24Fid "$($w.id) ($($w.tag))" "Window placed directly on West zero-setback neighbor boundary."
            }
        }
    }

    # Check 2: Mandatory daylighting for residential habitable rooms (WFR >= 8%)
    if ($null -eq $c24Fl.PSObject.Properties['rooms'] -or $null -eq $c24Fl.rooms) { continue }
    foreach ($rm in @($c24Fl.rooms)) {
        if ($null -eq $rm -or $null -eq $rm.PSObject.Properties['rects'] -or @($rm.rects).Count -eq 0) { continue }
        if ($null -ne $rm.PSObject.Properties['is_outdoor'] -and [bool]$rm.is_outdoor) { continue }
        $rName = if ($null -ne $rm.PSObject.Properties['name'] -and -not [string]::IsNullOrWhiteSpace([string]$rm.name)) { ([string]$rm.name).ToUpper() } else { ([string]$rm.id).ToUpper() }
        if ($rName -notmatch "BEDROOM|MASTER|LIVING|RECEPTION|MAJLIS|MAJLES|DINING|MAID") { continue }
        if ($rName -match "W\.?C|BATH|HALL|LOBBY|CORRIDOR|DRESSING|CINEMA|STORE|TERRACE|ROOF") { continue }

        $roomArea = 0.0
        foreach ($rr in @($rm.rects)) {
            $roomArea += [Math]::Abs([double]$rr.x2 - [double]$rr.x1) * [Math]::Abs([double]$rr.y2 - [double]$rr.y1)
        }
        if ($roomArea -lt 3.0) { continue }

        $glassArea = 0.0
        # Sum windows touching any clear rect of this room (within 0.45m wall thickness)
        foreach ($w in $c24Wins) {
            if ($null -eq $w) { continue }
            $wExp = New-RectObj ([double]$w.x1 - 0.35) ([double]$w.y1 - 0.35) ([double]$w.x2 + 0.35) ([double]$w.y2 + 0.35)
            $touches = $false
            foreach ($rr in @($rm.rects)) {
                if (Test-RectOverlap $wExp $rr 0.01) { $touches = $true; break }
            }
            if ($touches) {
                $ori = if ($null -ne $w.PSObject.Properties['orientation']) { [string]$w.orientation } else { "H" }
                $ww = if ($ori -eq "V") { [Math]::Abs([double]$w.y2 - [double]$w.y1) } else { [Math]::Abs([double]$w.x2 - [double]$w.x1) }
                $wh = if ($null -ne $w.PSObject.Properties['height_m'] -and [double]$w.height_m -gt 0.2) { [double]$w.height_m } else { 1.65 }
                $glassArea += ($ww * $wh)
            }
        }
        # Also count exterior sliding glass terrace doors & glazed doors connecting to EXTERIOR or outdoor terraces
        foreach ($d in $c24Doors) {
            if ($null -eq $d) { continue }
            $dtp = if ($null -ne $d.PSObject.Properties['type']) { ([string]$d.type).ToLower() } else { "" }
            if ($dtp -ne "sliding") { continue }
            $dExp = New-RectObj ([double]$d.x1 - 0.35) ([double]$d.y1 - 0.35) ([double]$d.x2 + 0.35) ([double]$d.y2 + 0.35)
            $touches = $false
            foreach ($rr in @($rm.rects)) { if (Test-RectOverlap $dExp $rr 0.01) { $touches = $true; break } }
            if ($touches) {
                $ori = if ($null -ne $d.PSObject.Properties['orientation']) { [string]$d.orientation } else { "H" }
                $dw = if ($ori -eq "V") { [Math]::Abs([double]$d.y2 - [double]$d.y1) } else { [Math]::Abs([double]$d.x2 - [double]$d.x1) }
                $dh = if ($null -ne $d.PSObject.Properties['height_m'] -and [double]$d.height_m -gt 0.2) { [double]$d.height_m } else { 2.30 }
                $glassArea += ($dw * $dh * 0.85)
            }
        }

        if ($glassArea -le 0.05) {
            Add-Err "CHK24_HABITABLE_NO_DAYLIGHT" $c24Fid "$($rm.id) ($rName)" ("Habitable room ({0:N1} m2) has ZERO exterior windows or glazed terrace doors (SBC 201 §1205 daylighting violation)!" -f $roomArea)
        } else {
            $wfr = 100.0 * $glassArea / $roomArea
            if ($wfr -lt 8.0) {
                Add-Warn "CHK24_LOW_WFR" $c24Fid "$($rm.id) ($rName)" ("Window-to-Floor Ratio {0:N1}% ({1:N2} m2 glass / {2:N1} m2 floor) is below 8.0% daylight minimum." -f $wfr, $glassArea, $roomArea)
            }
        }
    }
}
