# ==============================================================================
# CHK26_opening_quality_and_alignment.ps1 - Facade Window Rhythm & Door Nib Guidance
# ==============================================================================
# Checks vertical alignment of exterior windows across consecutive above-grade floors
# (warns when upper windows drift 0.15..0.80m off lower windows on the same wall plane).
$c26Floors = @($spec.floors | Where-Object {
    $null -ne $_ -and -not (($null -ne $_.PSObject.Properties['is_basement'] -and [bool]$_.is_basement) -or ($null -ne $_.PSObject.Properties['ffl_m'] -and [double]$_.ffl_m -lt -0.1))
} | Sort-Object { if ($null -ne $_.ffl_m) { [double]$_.ffl_m } else { 0.0 } })

for ($i = 1; $i -lt $c26Floors.Count; $i++) {
    $loFl = $c26Floors[$i - 1]
    $hiFl = $c26Floors[$i]
    $loWins = @(if ($null -ne $loFl.PSObject.Properties['windows'] -and $null -ne $loFl.windows) { $loFl.windows })
    $hiWins = @(if ($null -ne $hiFl.PSObject.Properties['windows'] -and $null -ne $hiFl.windows) { $hiFl.windows })
    if ($loWins.Count -eq 0 -or $hiWins.Count -eq 0) { continue }

    foreach ($hw in $hiWins) {
        if ($null -eq $hw) { continue }
        $hOri = if ($null -ne $hw.PSObject.Properties['orientation']) { [string]$hw.orientation } else { "H" }
        $hPlane = if ($hOri -eq "H") { ([double]$hw.y1 + [double]$hw.y2) * 0.5 } else { ([double]$hw.x1 + [double]$hw.x2) * 0.5 }
        $hMid   = if ($hOri -eq "H") { ([double]$hw.x1 + [double]$hw.x2) * 0.5 } else { ([double]$hw.y1 + [double]$hw.y2) * 0.5 }

        $minDrift = 999.0; $nearLo = $null
        foreach ($lw in $loWins) {
            if ($null -eq $lw) { continue }
            $lOri = if ($null -ne $lw.PSObject.Properties['orientation']) { [string]$lw.orientation } else { "H" }
            if ($lOri -ne $hOri) { continue }
            $lPlane = if ($lOri -eq "H") { ([double]$lw.y1 + [double]$lw.y2) * 0.5 } else { ([double]$lw.x1 + [double]$lw.x2) * 0.5 }
            if ([Math]::Abs($hPlane - $lPlane) -gt 0.35) { continue }
            $lMid = if ($lOri -eq "H") { ([double]$lw.x1 + [double]$lw.x2) * 0.5 } else { ([double]$lw.y1 + [double]$lw.y2) * 0.5 }
            $d = [Math]::Abs($hMid - $lMid)
            if ($d -lt $minDrift) { $minDrift = $d; $nearLo = $lw }
        }
        if ($null -ne $nearLo -and $minDrift -gt 0.15 -and $minDrift -lt 0.80) {
            Add-Warn "CHK26_FACADE_WINDOW_DRIFT" ([string]$hiFl.id) "$($hw.id) vs $($nearLo.id)" ("Upper facade window center drifts {0:N2}m off lower window on same plane (align <=0.15m for crisp elevation rhythm)." -f $minDrift)
        }
    }
}
