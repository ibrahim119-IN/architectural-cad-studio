# ==============================================================================
# CHK22_annotations_and_layout.ps1 - Label overlap & sheet framing/fill QA gate
# ==============================================================================
# Opt-in presentation checks when plan_spec.json declares:
#   1) floors[].annotations: [{ id, x, y, text, height_m, max_width_m, allow_wall_overlap }]
#      Checks estimated text boxes against other annotations and solid walls/columns.
#   2) sheet_layout (or _sheet_layout):
#      { min_fill_ratio: 0.55, sheets: [{ id, paper_w, paper_h, content_w, content_h,
#        items: [{ id, x1, y1, x2, y2 }] }] }
#      Prevents tiny 25%-corner plans (70% blank sheets) and text/chart overflow
#      outside the printable sheet frame.
# Origin: Madinah mixed-use A-102 (70% blank sheet + clipped notes) & A-301 (chart overflow).

function Get-Chk22TextRect($ann) {
    $th = if ($null -ne $ann.PSObject.Properties['height_m'] -and [double]$ann.height_m -gt 0.0) { [double]$ann.height_m } else { 0.25 }
    $txt = if ($null -ne $ann.PSObject.Properties['text']) { [string]$ann.text } else { "" }
    $maxW = if ($null -ne $ann.PSObject.Properties['max_width_m'] -and [double]$ann.max_width_m -gt 0.0) { [double]$ann.max_width_m } else { [Math]::Max(0.8, $txt.Length * $th * 0.58) }
    $rawW = [Math]::Max(0.4, $txt.Length * $th * 0.58)
    $boxW = [Math]::Min($maxW, $rawW)
    $lines = [Math]::Max(1, [int][Math]::Ceiling($rawW / [Math]::Max(0.2, $maxW)))
    $boxH = $lines * $th * 1.40
    $cx = [double]$ann.x; $cy = [double]$ann.y
    return New-RectObj ($cx - $boxW * 0.5) ($cy - $boxH * 0.5) ($cx + $boxW * 0.5) ($cy + $boxH * 0.5)
}

# 1. Per-floor explicit annotations collision check
foreach ($chk22Fl in @($spec.floors | Where-Object { $null -ne $_ })) {
    $chk22Fid = [string]$chk22Fl.id
    if ($null -eq $chk22Fl.PSObject.Properties['annotations'] -or $null -eq $chk22Fl.annotations) { continue }
    $annList = @($chk22Fl.annotations)
    $annRects = @()
    foreach ($a in $annList) {
        if ($null -eq $a) { continue }
        $r = Get-Chk22TextRect $a
        $annRects += [PSCustomObject]@{ Id = [string]$a.id; Rect = $r; AllowWall = ($null -ne $a.PSObject.Properties['allow_wall_overlap'] -and [bool]$a.allow_wall_overlap) }
    }
    for ($i = 0; $i -lt $annRects.Count; $i++) {
        $ai = $annRects[$i]
        for ($j = $i + 1; $j -lt $annRects.Count; $j++) {
            $aj = $annRects[$j]
            if (Test-RectOverlap $ai.Rect $aj.Rect 0.02) {
                Add-Err "CHK22_LABEL_OVERLAP" $chk22Fid "$($ai.Id) vs $($aj.Id)" "Two floor annotation text boxes overlap; relocate one label or shorten text."
            }
        }
        if (-not $ai.AllowWall) {
            foreach ($w in @($chk22Fl.walls)) {
                if ($null -ne $w -and (Test-RectOverlap $ai.Rect $w 0.02)) {
                    Add-Err "CHK22_LABEL_HITS_WALL" $chk22Fid "$($ai.Id) vs $($w.id)" "Annotation text overlaps solid wall; move annotation into clear space."
                    break
                }
            }
        }
    }
}

# 2. Top-level sheet_layout framing, fill-ratio & border-clipping check
$chk22Layout = $null
if ($null -ne $spec.PSObject.Properties['sheet_layout']) { $chk22Layout = $spec.sheet_layout }
elseif ($null -ne $spec.PSObject.Properties['_sheet_layout']) { $chk22Layout = $spec._sheet_layout }

if ($null -ne $chk22Layout -and $null -ne $chk22Layout.PSObject.Properties['sheets'] -and $null -ne $chk22Layout.sheets) {
    $minFill = if ($null -ne $chk22Layout.PSObject.Properties['min_fill_ratio'] -and [double]$chk22Layout.min_fill_ratio -gt 0.0) { [double]$chk22Layout.min_fill_ratio } else { 0.55 }
    foreach ($sh in @($chk22Layout.sheets)) {
        if ($null -eq $sh) { continue }
        $sid = [string]$sh.id
        $pw = [double]$sh.paper_w; $ph = [double]$sh.paper_h
        if ($pw -le 0.0 -or $ph -le 0.0) { continue }

        if ($null -ne $sh.PSObject.Properties['content_w'] -and $null -ne $sh.PSObject.Properties['content_h']) {
            $cw = [double]$sh.content_w; $ch = [double]$sh.content_h
            $fill = ($cw * $ch) / ($pw * $ph)
            if ($fill -lt $minFill) {
                Add-Err "CHK22_SHEET_UNDERFILLED" "SHEET" $sid ("Sheet '$sid' content occupies only {0:P1} of printable area (minimum {1:P0}); switch Portrait/Landscape or tighten the plot window." -f $fill, $minFill)
            }
        }
        if ($null -ne $sh.PSObject.Properties['items'] -and $null -ne $sh.items) {
            foreach ($it in @($sh.items)) {
                if ($null -eq $it) { continue }
                if ([double]$it.x1 -lt -0.01 -or [double]$it.y1 -lt -0.01 -or [double]$it.x2 -gt ($pw + 0.01) -or [double]$it.y2 -gt ($ph + 0.01)) {
                    Add-Err "CHK22_CONTENT_OUTSIDE_SHEET" "SHEET" "$sid.$($it.id)" ("Item '$($it.id)' [{0:N2}..{1:N2}]x[{2:N2}..{3:N2}] overflows sheet border [0..{4:N2}]x[0..{5:N2}]." -f $it.x1, $it.x2, $it.y1, $it.y2, $pw, $ph)
                }
            }
        }
    }
}
