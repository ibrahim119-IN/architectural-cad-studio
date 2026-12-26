# ==============================================================================
# CHK15_stack_continuity.ps1 - Wet stacks must run unbroken to the top floor
# ==============================================================================
# A plumbing stack (shafts[].stack_id) that appears on one floor must appear on
# every floor above it (soil stack + vent to roof). Core CHK14 only matches an
# upper shaft to a lower one; it never flags a lower stack that stops.
# Origin: Madinah mixed-use project - Shop 2 stack S2 ended under the GM office.
# Floors are ordered by ffl_m (file order when ffl_m is missing).
$chk15Floors = @($spec.floors | Where-Object { $null -ne $_ })
$chk15Sorted = @($chk15Floors | Sort-Object @{ Expression = { if ($null -ne $_.ffl_m) { [double]$_.ffl_m } else { 0.0 } } })
if ($chk15Sorted.Count -ge 2) {
    for ($chk15i = 0; $chk15i -lt $chk15Sorted.Count - 1; $chk15i++) {
        $chk15Lo = $chk15Sorted[$chk15i]
        if ($null -eq $chk15Lo.PSObject.Properties['shafts'] -or $null -eq $chk15Lo.shafts) { continue }
        foreach ($chk15Sh in $chk15Lo.shafts) {
            if ($null -eq $chk15Sh.PSObject.Properties['stack_id'] -or [string]::IsNullOrWhiteSpace([string]$chk15Sh.stack_id)) { continue }
            for ($chk15j = $chk15i + 1; $chk15j -lt $chk15Sorted.Count; $chk15j++) {
                $chk15Up = $chk15Sorted[$chk15j]
                # If the upper floor has an explicit building envelope and does NOT extend over
                # this lower-floor shaft (e.g., a detached single-storey rear warehouse or guard room),
                # the wet stack vents directly out that lower wing's roof and is NOT discontinuous.
                if ($null -ne $chk15Up.PSObject.Properties['allowed_envelope_rects'] -and $null -ne $chk15Up.allowed_envelope_rects -and @($chk15Up.allowed_envelope_rects).Count -gt 0) {
                    $shRect = New-RectObj ([double]$chk15Sh.x1) ([double]$chk15Sh.y1) ([double]$chk15Sh.x2) ([double]$chk15Sh.y2)
                    $overUpper = $false
                    foreach ($ue in @($chk15Up.allowed_envelope_rects)) {
                        $ueRect = New-RectObj ([double]$ue.x1) ([double]$ue.y1) ([double]$ue.x2) ([double]$ue.y2)
                        if (Test-RectOverlap $shRect $ueRect 0.01) { $overUpper = $true; break }
                    }
                    if (-not $overUpper) { continue }
                }
                $chk15Found = $false
                if ($null -ne $chk15Up.PSObject.Properties['shafts'] -and $null -ne $chk15Up.shafts) {
                    foreach ($chk15U in $chk15Up.shafts) {
                        if ($null -ne $chk15U.PSObject.Properties['stack_id'] -and [string]$chk15U.stack_id -eq [string]$chk15Sh.stack_id) { $chk15Found = $true; break }
                    }
                }
                if (-not $chk15Found) {
                    Add-Err "CHK15_STACK_DISCONTINUOUS" $chk15Up.id $chk15Sh.id ("Stack '{0}' from floor {1} has no shaft on floor {2}; carry it up to the roof (vent) or relocate the wet room." -f $chk15Sh.stack_id, $chk15Lo.id, $chk15Up.id)
                    break
                }
            }
        }
    }
}
