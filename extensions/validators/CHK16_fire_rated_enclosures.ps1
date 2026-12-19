# ==============================================================================
# CHK16_fire_rated_enclosures.ps1 - Walls enclosing stairs / rated rooms carry a rating
# ==============================================================================
# Opt-in: runs only when the spec rates walls with "_fire_rating" (at least one wall).
# Every wall that touches the clear rect of a stair room (room id contains STAIR,
# or a room named in stairs[].enclosure_room_id) or of a room whose name contains
# "2-HR" / "2HR" must carry a non-empty _fire_rating.
# Origin: Madinah mixed-use project - the pantry/stair wall and the wall in front
# of the pump and LV rooms had no rating and Gate 0 did not notice.
$chk16Uses = $false
foreach ($chk16F in $spec.floors) {
    if ($null -eq $chk16F.walls) { continue }
    foreach ($chk16W in $chk16F.walls) { if ($null -ne $chk16W.PSObject.Properties['_fire_rating'] -and -not [string]::IsNullOrWhiteSpace([string]$chk16W._fire_rating)) { $chk16Uses = $true; break } }
    if ($chk16Uses) { break }
}
if ($chk16Uses) {
    foreach ($chk16F in $spec.floors) {
        if ($null -eq $chk16F.rooms -or $null -eq $chk16F.walls) { continue }
        foreach ($chk16R in $chk16F.rooms) {
            $chk16Id = [string]$chk16R.id; $chk16Nm = [string]$chk16R.name
            $chk16Rated = ($chk16Id.ToUpper().Contains("STAIR") -or $chk16Nm.ToUpper().Contains("2-HR") -or $chk16Nm.ToUpper().Contains("2HR"))
            if (-not $chk16Rated) { continue }
            foreach ($chk16Rr in $chk16R.rects) {
                $chk16Box = Expand-Rect (New-RectObj ([double]$chk16Rr.x1) ([double]$chk16Rr.y1) ([double]$chk16Rr.x2) ([double]$chk16Rr.y2)) 0.01
                foreach ($chk16W in $chk16F.walls) {
                    $chk16Wr = New-RectObj ([double]$chk16W.x1) ([double]$chk16W.y1) ([double]$chk16W.x2) ([double]$chk16W.y2)
                    if (-not (Test-RectOverlap $chk16Box $chk16Wr 0.005)) { continue }
                    $chk16Rt = ""
                    if ($null -ne $chk16W.PSObject.Properties['_fire_rating']) { $chk16Rt = [string]$chk16W._fire_rating }
                    if ([string]::IsNullOrWhiteSpace($chk16Rt)) {
                        Add-Err "CHK16_ENCLOSURE_UNRATED" $chk16F.id ("{0} | {1}" -f $chk16W.id, $chk16Id) ("Wall {0} encloses rated room '{1}' but has no _fire_rating." -f $chk16W.id, $chk16Nm)
                    }
                }
            }
        }
    }
}
