# ==============================================================================
# CHK27_custom_design_rules.ps1 — Custom Architect Design Rules Gate 0 Validator
# Part of Architectural CAD Studio v2.2.0
#
# Automatically enforces architect-defined rules from (in priority order):
#   1. Inline spec.project.design_rules (JSON object in plan_spec.json)
#   2. Project-local <spec_dir>/design-rules.md (fenced ```json block with "enabled": true)
#   3. Studio-wide <plugin_root>/extensions/design-rules.md (fenced ```json block with "enabled": true)
#
# Zero false positives when no custom rules block is enabled!
# Pure Windows PowerShell 5.1 + PowerShell 7+ compatible.
# ==============================================================================

function Read-CustomDesignRulesFromMarkdown {
    param([string]$MdPath)
    if ([string]::IsNullOrWhiteSpace($MdPath) -or -not (Test-Path $MdPath)) { return $null }
    $raw = [IO.File]::ReadAllText($MdPath, [Text.Encoding]::UTF8)
    $m = [regex]::Match($raw, '```json\s*(\{.*?\})\s*```', [Text.RegularExpressions.RegexOptions]::Singleline)
    if (-not $m.Success) { return $null }
    try {
        $obj = $m.Groups[1].Value | ConvertFrom-Json
        if ($null -ne $obj -and $null -ne $obj.PSObject.Properties['enabled'] -and [bool]$obj.enabled) {
            return $obj
        }
    } catch {
        Add-Warn "CHK27_RULES_PARSE_WARN" "SPEC" (Split-Path -Leaf $MdPath) ("Could not parse JSON block in {0}: {1}" -f $MdPath, $_.Exception.Message)
    }
    return $null
}

$customRules = $null
$rulesSource = ""

# Priority 1: Inline project.design_rules inside plan_spec.json
if ($null -ne $spec -and $null -ne $spec.project -and $null -ne $spec.project.PSObject.Properties['design_rules'] -and $null -ne $spec.project.design_rules) {
    $drInline = $spec.project.design_rules
    $isEn = if ($null -ne $drInline.PSObject.Properties['enabled']) { [bool]$drInline.enabled } else { $true }
    if ($isEn) {
        $customRules = $drInline
        $rulesSource = "plan_spec.json:project.design_rules"
    }
}

# Priority 2: Project-local design-rules.md next to plan_spec.json
if ($null -eq $customRules -and -not [string]::IsNullOrWhiteSpace($SpecPath)) {
    $specDir = Split-Path -Parent (Resolve-Path $SpecPath).Path
    $localMd = Join-Path $specDir "design-rules.md"
    $localObj = Read-CustomDesignRulesFromMarkdown -MdPath $localMd
    if ($null -ne $localObj) {
        $customRules = $localObj
        $rulesSource = $localMd
    }
}

# Priority 3: Studio-wide extensions/design-rules.md
if ($null -eq $customRules -and -not [string]::IsNullOrWhiteSpace($resolvedExtDir)) {
    $extParent = Split-Path -Parent $resolvedExtDir
    $studioMd = Join-Path $extParent "design-rules.md"
    $studioObj = Read-CustomDesignRulesFromMarkdown -MdPath $studioMd
    if ($null -ne $studioObj) {
        $customRules = $studioObj
        $rulesSource = $studioMd
    }
}

if ($null -eq $customRules) { return }

# Helper: match room name/name_ar/id against a keyword (case-insensitive)
function Test-RoomMatchesKeyword($RoomObj, [string]$Kw) {
    if ($null -eq $RoomObj -or [string]::IsNullOrWhiteSpace($Kw)) { return $false }
    $pat = [regex]::Escape($Kw.Trim())
    $candidates = New-Object System.Collections.Generic.List[string]
    if ($null -ne $RoomObj.PSObject.Properties['id'] -and $null -ne $RoomObj.id) { $candidates.Add([string]$RoomObj.id) }
    if ($null -ne $RoomObj.PSObject.Properties['name'] -and $null -ne $RoomObj.name) { $candidates.Add([string]$RoomObj.name) }
    if ($null -ne $RoomObj.PSObject.Properties['name_ar'] -and $null -ne $RoomObj.name_ar) { $candidates.Add([string]$RoomObj.name_ar) }
    foreach ($c in $candidates) {
        if ($c -imatch $pat) { return $true }
    }
    return $false
}

$allSpecRooms = New-Object System.Collections.ArrayList
foreach ($fl in @($spec.floors)) {
    if ($null -eq $fl) { continue }
    $fid = [string]$fl.id

    # 1. Custom minimum corridor clear width
    if ($null -ne $customRules.PSObject.Properties['min_corridor_width_m'] -and [double]$customRules.min_corridor_width_m -gt 0.0) {
        $reqCorW = [double]$customRules.min_corridor_width_m
        foreach ($cor in @($fl.corridors)) {
            if ($null -eq $cor) { continue }
            $cRects = @(if ($null -ne $cor.PSObject.Properties['rects'] -and $null -ne $cor.rects) { $cor.rects } elseif ($null -ne $cor.PSObject.Properties['x1']) { $cor })
            foreach ($cr in $cRects) {
                $w = [Math]::Abs([double]$cr.x2 - [double]$cr.x1)
                $h = [Math]::Abs([double]$cr.y2 - [double]$cr.y1)
                $minDim = [Math]::Min($w, $h)
                if ($minDim -gt 0.1 -and $minDim -lt ($reqCorW - 0.015)) {
                    Add-Err "CHK27_CUSTOM_CORRIDOR_NARROW" $fid ([string]$cor.id) ("Corridor clear width {0:N2}m < custom design-rules minimum {1:N2}m ({2})" -f $minDim, $reqCorW, $rulesSource)
                }
            }
        }
    }

    # Build room lookup for this floor
    $roomById = @{}
    foreach ($rm in @($fl.rooms)) {
        if ($null -eq $rm) { continue }
        $null = $allSpecRooms.Add($rm)
        $roomById[[string]$rm.id] = $rm
        if ($null -ne $rm.PSObject.Properties['is_outdoor'] -and [bool]$rm.is_outdoor) { continue }
        $rects = @($rm.rects)
        if ($rects.Count -eq 0) { continue }

        $totArea = 0.0; $maxW = 0.0; $maxH = 0.0; $primaryMin = 0.0; $primaryMax = 0.0; $primaryArea = -1.0
        foreach ($rc in $rects) {
            $rw = [Math]::Abs([double]$rc.x2 - [double]$rc.x1)
            $rh = [Math]::Abs([double]$rc.y2 - [double]$rc.y1)
            $ra = $rw * $rh
            $totArea += $ra
            if ($ra -gt $primaryArea) {
                $primaryArea = $ra
                $primaryMin = [Math]::Min($rw, $rh)
                $primaryMax = [Math]::Max($rw, $rh)
            }
        }

        $rmDisp = if ($null -ne $rm.PSObject.Properties['name'] -and -not [string]::IsNullOrWhiteSpace([string]$rm.name)) { [string]$rm.name } else { [string]$rm.id }

        # 2. Custom minimum room width by keyword
        if ($null -ne $customRules.PSObject.Properties['min_room_widths_m'] -and $null -ne $customRules.min_room_widths_m) {
            foreach ($p in $customRules.min_room_widths_m.PSObject.Properties) {
                $kw = [string]$p.Name; $reqW = [double]$p.Value
                if ($reqW -gt 0.0 -and (Test-RoomMatchesKeyword $rm $kw)) {
                    if ($primaryMin -lt ($reqW - 0.015)) {
                        Add-Err "CHK27_CUSTOM_ROOM_MIN_WIDTH" $fid ([string]$rm.id) ("Room '{0}' clear width {1:N2}m < custom design-rules minimum {2:N2}m for '{3}' ({4})" -f $rmDisp, $primaryMin, $reqW, $kw, $rulesSource)
                    }
                }
            }
        }

        # 3. Custom minimum room area by keyword
        if ($null -ne $customRules.PSObject.Properties['min_room_areas_m2'] -and $null -ne $customRules.min_room_areas_m2) {
            foreach ($p in $customRules.min_room_areas_m2.PSObject.Properties) {
                $kw = [string]$p.Name; $reqA = [double]$p.Value
                if ($reqA -gt 0.0 -and (Test-RoomMatchesKeyword $rm $kw)) {
                    if ($totArea -lt ($reqA - 0.05)) {
                        Add-Err "CHK27_CUSTOM_ROOM_MIN_AREA" $fid ([string]$rm.id) ("Room '{0}' net area {1:N2}m2 < custom design-rules minimum {2:N2}m2 for '{3}' ({4})" -f $rmDisp, $totArea, $reqA, $kw, $rulesSource)
                    }
                }
            }
        }

        # 4. Custom max room aspect ratio (habitable rooms >= 6 m2, skip corridors/lobbies/stairs)
        if ($null -ne $customRules.PSObject.Properties['max_room_aspect_ratio'] -and [double]$customRules.max_room_aspect_ratio -gt 1.0) {
            $maxAr = [double]$customRules.max_room_aspect_ratio
            $isCirc = ($rmDisp -imatch 'CORRIDOR|HALLWAY|PASSAGE|STAIR|LOBBY|FOYER|VESTIBULE|SHAFT|BALCONY|TERRACE|DRIVEWAY')
            if (-not $isCirc -and $totArea -ge 6.0 -and $primaryMin -gt 0.2) {
                $ar = $primaryMax / $primaryMin
                if ($ar -gt ($maxAr + 0.02)) {
                    Add-Err "CHK27_CUSTOM_ASPECT_RATIO" $fid ([string]$rm.id) ("Room '{0}' aspect ratio {1:N2}:1 > custom design-rules max {2:N2}:1 ({3})" -f $rmDisp, $ar, $maxAr, $rulesSource)
                }
            }
        }
    }

    # 5. Forbidden direct door connections between room pairs (e.g. ["MAJLIS","LIVING"], ["WC","MAJLIS"])
    if ($null -ne $customRules.PSObject.Properties['forbid_direct_door_between'] -and $null -ne $customRules.forbid_direct_door_between) {
        foreach ($dr in @($fl.doors)) {
            if ($null -eq $dr -or $null -eq $dr.PSObject.Properties['connects'] -or @($dr.connects).Count -lt 2) { continue }
            $cList = @($dr.connects)
            $rA = if ($roomById.ContainsKey([string]$cList[0])) { $roomById[[string]$cList[0]] } else { $null }
            $rB = if ($roomById.ContainsKey([string]$cList[1])) { $roomById[[string]$cList[1]] } else { $null }
            if ($null -eq $rA -or $null -eq $rB) { continue }
            foreach ($pair in @($customRules.forbid_direct_door_between)) {
                $pArr = @($pair)
                if ($pArr.Count -lt 2) { continue }
                $k1 = [string]$pArr[0]; $k2 = [string]$pArr[1]
                $hit = ((Test-RoomMatchesKeyword $rA $k1) -and (Test-RoomMatchesKeyword $rB $k2)) -or
                       ((Test-RoomMatchesKeyword $rA $k2) -and (Test-RoomMatchesKeyword $rB $k1))
                if ($hit) {
                    $nA = if ($null -ne $rA.PSObject.Properties['name'] -and -not [string]::IsNullOrWhiteSpace([string]$rA.name)) { [string]$rA.name } else { [string]$rA.id }
                    $nB = if ($null -ne $rB.PSObject.Properties['name'] -and -not [string]::IsNullOrWhiteSpace([string]$rB.name)) { [string]$rB.name } else { [string]$rB.id }
                    Add-Err "CHK27_CUSTOM_FORBIDDEN_ADJACENCY" $fid ([string]$dr.id) ("Door '{0}' directly connects '{1}' and '{2}', forbidden by custom design-rules pair [{3}, {4}] ({5})" -f $dr.id, $nA, $nB, $k1, $k2, $rulesSource)
                }
            }
        }
    }
}

# 6. Required rooms across the whole building
if ($null -ne $customRules.PSObject.Properties['required_rooms'] -and $null -ne $customRules.required_rooms) {
    foreach ($reqKw in @($customRules.required_rooms)) {
        $kwStr = [string]$reqKw
        if ([string]::IsNullOrWhiteSpace($kwStr)) { continue }
        $found = $false
        foreach ($rm in $allSpecRooms) {
            if (Test-RoomMatchesKeyword $rm $kwStr) { $found = $true; break }
        }
        if (-not $found) {
            Add-Err "CHK27_CUSTOM_MISSING_ROOM" "BUILDING" $kwStr ("Required room matching '{0}' not found in any floor per custom design-rules ({1})" -f $kwStr, $rulesSource)
        }
    }
}
