# ==============================================================================
# _TEMPLATE_CHK15.ps1 — Custom Gate 0 Mathematical Clash Validator Template
# ==============================================================================
# HOW TO ACTIVATE:
#   1. Copy this file to extensions/validators/CHK15_<your_check_name>.ps1
#      (filename MUST NOT start with `_` to be auto-loaded by Validate-ArchPlan.ps1!)
#   2. Use `$spec`, `$tol`, `$floorsById`, `Add-Err`, `Add-Warn`, and geometric
#      helpers (`New-RectObj`, `Test-RectOverlap`, `Expand-Rect`, etc.).
#   3. ALWAYS guard optional JSON properties with `$null -ne` so specs from
#      earlier projects stay 100% compatible!
#   4. NEVER call `exit` — report errors with `Add-Err` and let Gate 0 aggregate.
# ==============================================================================

# Example (Stage 8 Furnishing Check): verify furniture does not collide with walls
foreach ($fl in $spec.floors) {
    if ($null -eq $fl.PSObject.Properties['furniture'] -or $null -eq $fl.furniture) { continue }
    $flWalls = @()
    if ($null -ne $fl.walls) {
        foreach ($w in $fl.walls) {
            $flWalls += New-RectObj ([double]$w.x1) ([double]$w.y1) ([double]$w.x2) ([double]$w.y2)
        }
    }
    foreach ($item in $fl.furniture) {
        $fRect = New-RectObj ([double]$item.x1) ([double]$item.y1) ([double]$item.x2) ([double]$item.y2)
        foreach ($wr in $flWalls) {
            if (Test-RectOverlap $fRect $wr 0.005) {
                Add-Err "CHK15_FURN_WALL_CLASH" $fl.id $item.id "Furniture item overlaps a structural/partition wall."
            }
        }
    }
}
