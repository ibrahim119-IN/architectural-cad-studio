# ==============================================================================
# CHK20_unique_schedule_tags.ps1 - Opening schedule tags must map to ONE size
# ==============================================================================
# Every door, window, or rolling shutter sharing the same schedule tag (e.g. D2,
# W1, SF1) across the project must have the same structural width (within 3 cm)
# and same height_m (if specified). Reusing one tag for multiple widths breaks
# architectural schedules (e.g. D2 listed 3 times as 0.90, 1.00, and 1.10 m).
# Origin: Madinah mixed-use A-401 schedule review (duplicate D2/D3/W1/W2/W4/SF1).
$chk20Seen = @{}
$chk20Tol = 0.03

foreach ($chk20Fl in @($spec.floors | Where-Object { $null -ne $_ })) {
    $chk20Fid = [string]$chk20Fl.id
    $chk20Groups = @(
        @("DOOR",    "doors"),
        @("WINDOW",  "windows"),
        @("SHUTTER", "rolling_shutters")
    )
    foreach ($grp in $chk20Groups) {
        $cat  = $grp[0]
        $prop = $grp[1]
        if ($null -eq $chk20Fl.PSObject.Properties[$prop] -or $null -eq $chk20Fl.$prop) { continue }
        foreach ($o in @($chk20Fl.$prop)) {
            if ($null -eq $o -or $null -eq $o.PSObject.Properties['tag']) { continue }
            $tag = ([string]$o.tag).Trim()
            if ([string]::IsNullOrWhiteSpace($tag)) { continue }
            $orient = if ($null -ne $o.PSObject.Properties['orientation']) { [string]$o.orientation } else { "H" }
            $w = if ($orient -eq "V") { [Math]::Abs([double]$o.y2 - [double]$o.y1) } else { [Math]::Abs([double]$o.x2 - [double]$o.x1) }
            $h = $null
            if ($null -ne $o.PSObject.Properties['height_m'] -and $null -ne $o.height_m) { $h = [double]$o.height_m }

            $key = "${cat}:${tag}"
            if (-not $chk20Seen.ContainsKey($key)) {
                $chk20Seen[$key] = [PSCustomObject]@{ Floor = $chk20Fid; Id = [string]$o.id; Width = $w; Height = $h }
            } else {
                $ref = $chk20Seen[$key]
                if ([Math]::Abs($w - $ref.Width) -gt $chk20Tol) {
                    Add-Err "CHK20_INCONSISTENT_TAG_SIZE" $chk20Fid "$($o.id) ($tag)" ("Tag '$tag' has width {0:N2}m on $chk20Fid ($($o.id)) but {1:N2}m on $($ref.Floor) ($($ref.Id)); assign distinct sub-tags (e.g. ${tag}A/${tag}B)." -f $w, $ref.Width)
                } elseif ($null -ne $h -and $null -ne $ref.Height -and [Math]::Abs($h - $ref.Height) -gt $chk20Tol) {
                    Add-Err "CHK20_INCONSISTENT_TAG_SIZE" $chk20Fid "$($o.id) ($tag)" ("Tag '$tag' has height {0:N2}m on $chk20Fid ($($o.id)) but {1:N2}m on $($ref.Floor) ($($ref.Id)); assign distinct sub-tags." -f $h, $ref.Height)
                }
            }
        }
    }
}
