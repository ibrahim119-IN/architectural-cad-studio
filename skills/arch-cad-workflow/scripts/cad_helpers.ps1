# Reusable AutoCAD COM Architectural Library (Supports Mode = "ARCH" or "FURNISHED")
$ErrorActionPreference = "Stop"

# Register standard OLE COM MessageFilter so transient AutoCAD RPC_E_CALL_REJECTED busy states retry seamlessly
try {
    if (-not ([System.Management.Automation.PSTypeName]'ArchCadComFilter').Type) {
        Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
[ComImport, Guid("00000016-0000-0000-C000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IArchOleMessageFilter {
    [PreserveSig] int HandleInComingCall(int dwCallType, IntPtr hTaskCaller, int dwTickCount, IntPtr lpInterfaceInfo);
    [PreserveSig] int RetryRejectedCall(IntPtr hTaskCallee, int dwTickCount, int dwRejectType);
    [PreserveSig] int MessagePending(IntPtr hTaskCallee, int dwTickCount, int dwPendingType);
}
public class ArchCadComFilter : IArchOleMessageFilter {
    [DllImport("Ole32.dll")]
    private static extern int CoRegisterMessageFilter(IArchOleMessageFilter newFilter, out IArchOleMessageFilter oldFilter);
    public static void Register() {
        IArchOleMessageFilter oldF = null;
        CoRegisterMessageFilter(new ArchCadComFilter(), out oldF);
    }
    int IArchOleMessageFilter.HandleInComingCall(int dwCallType, IntPtr hTaskCaller, int dwTickCount, IntPtr lpInterfaceInfo) { return 0; }
    int IArchOleMessageFilter.RetryRejectedCall(IntPtr hTaskCallee, int dwTickCount, int dwRejectType) { return (dwRejectType == 2) ? 120 : -1; }
    int IArchOleMessageFilter.MessagePending(IntPtr hTaskCallee, int dwTickCount, int dwPendingType) { return 2; }
}
"@ -ErrorAction SilentlyContinue
    }
    [ArchCadComFilter]::Register()
} catch {}

function Invoke-Retry {
    param([scriptblock]$Action, [int]$Max = 35, [int]$WaitMs = 500)
    for ($i = 1; $i -le $Max; $i++) {
        try { return (& $Action) }
        catch { if ($i -eq $Max) { throw }; Start-Sleep -Milliseconds $WaitMs }
    }
}

function Open-OrCreateDraftDoc {
    param([string]$DocName, [string]$OutDir)
    $acad = $null
    if ($null -ne $global:DedicatedAcad) {
        try { if ($global:DedicatedAcad.GetAcadState().IsQuiescent) { $acad = $global:DedicatedAcad } } catch {}
    }
    if ($null -eq $acad) {
        try {
            $existing = [Runtime.InteropServices.Marshal]::GetActiveObject("AutoCAD.Application")
            $isQuiet = $false
            for ($q = 0; $q -lt 4; $q++) {
                try { if ($existing.GetAcadState().IsQuiescent) { $isQuiet = $true; break } } catch {}
                Start-Sleep -Milliseconds 350
            }
            if ($isQuiet) { $acad = $existing }
        } catch {}
    }
    if ($null -eq $acad) {
        Write-Output "[ACAD] Existing AutoCAD absent or busy — launching dedicated AutoCAD 2027 COM instance..."
        $acad = New-Object -ComObject "AutoCAD.Application"
        $acad.Visible = $true
        $global:DedicatedAcad = $acad
        for ($w = 0; $w -lt 60; $w++) {
            try { if ($acad.GetAcadState().IsQuiescent) { break } } catch {}
            Start-Sleep -Milliseconds 1000
        }
        Start-Sleep -Milliseconds 2500
    }
    $savePath = Join-Path $OutDir $DocName
    $doc = $null
    $docs = Invoke-Retry { $acad.Documents }
    foreach ($d in $docs) {
        if ($d.Name -eq $DocName) {
            # Only reuse an open drawing if it is OUR output file. A same-named drawing the user
            # has open from another folder must never be edited.
            $openPath = ""
            try { $openPath = [string]$d.FullName } catch {}
            $samePath = $false
            if ($openPath -ne "") {
                try { $samePath = ([IO.Path]::GetFullPath($openPath) -eq [IO.Path]::GetFullPath($savePath)) } catch {}
            }
            if (-not $samePath) {
                throw ("A different drawing named '{0}' is open in AutoCAD ({1}). Close it or choose another output name; the user's drawings are never modified." -f $DocName, $openPath)
            }
            $doc = $d; break
        }
    }
    if ($null -eq $doc) {
        if (Test-Path $savePath) {
            $doc = Invoke-Retry { $acad.Documents.Open($savePath) }
            Start-Sleep -Milliseconds 900
        } else {
            $doc = Invoke-Retry { $acad.Documents.Add("acadiso.dwt") }
            Start-Sleep -Milliseconds 1200
            Invoke-Retry { $doc.SaveAs($savePath) } | Out-Null
            Start-Sleep -Milliseconds 1200
        }
    }
    try {
        if ($acad.ActiveDocument.Name -ne $doc.Name) {
            Invoke-Retry { $doc.Activate() } | Out-Null
            Start-Sleep -Milliseconds 600
        }
    } catch {
        Invoke-Retry { $doc.Activate() } | Out-Null
        Start-Sleep -Milliseconds 600
    }
    return @{ Acad = $acad; Doc = $doc; MS = $doc.ModelSpace; Path = $savePath }
}

function Load-LinetypeSafe {
    param($Doc, [string]$Name)
    try { $null = $Doc.Linetypes.Item($Name); return $Name } catch {}
    try { $Doc.Linetypes.Load($Name, "acadiso.lin"); return $Name } catch {}
    try { $Doc.Linetypes.Load($Name, "acad.lin"); return $Name } catch {}
    return "Continuous"
}

function Ensure-Layer {
    param($Doc, [string]$Name, [int]$Color = 7, [string]$Linetype = "Continuous", [int]$Lineweight = -3)
    $lay = $null
    try { $lay = $Doc.Layers.Item($Name) } catch { $lay = Invoke-Retry { $Doc.Layers.Add($Name) } }
    Invoke-Retry { $lay.Color = $Color } | Out-Null
    $lt = Load-LinetypeSafe -Doc $Doc -Name $Linetype
    Invoke-Retry { $lay.Linetype = $lt } | Out-Null
    if ($Lineweight -ge 0) { Invoke-Retry { $lay.Lineweight = $Lineweight } | Out-Null }
    return $lay
}

function Init-CadStandards {
    param($Doc)
    $Doc.SetVariable("INSUNITS", 6)
    $Doc.SetVariable("LUNITS", 2)
    $Doc.SetVariable("LUPREC", 2)
    $Doc.SetVariable("MEASUREMENT", 1)
    $Doc.SetVariable("LTSCALE", 0.02)
    $Doc.SetVariable("LWDISPLAY", 1)

    $tsEn = $null
    try { $tsEn = $Doc.TextStyles.Item("ARCH_EN") } catch { $tsEn = $Doc.TextStyles.Add("ARCH_EN") }
    $tsEn.SetFont("Arial", $false, $false, 0, 34)

    $tsBold = $null
    try { $tsBold = $Doc.TextStyles.Item("ARCH_BOLD") } catch { $tsBold = $Doc.TextStyles.Add("ARCH_BOLD") }
    $tsBold.SetFont("Arial", $true, $false, 0, 34)

    # Arabic TrueType styles (ARABIC_CHARSET = 178) for native connected RTL MText & PDF output
    $tsAr = $null
    try { $tsAr = $Doc.TextStyles.Item("ARCH_AR") } catch { $tsAr = $Doc.TextStyles.Add("ARCH_AR") }
    try { $tsAr.SetFont("Arial", $false, $false, 178, 34) } catch { $tsAr.SetFont("Arial", $false, $false, 0, 34) }

    $tsArBold = $null
    try { $tsArBold = $Doc.TextStyles.Item("ARCH_AR_BOLD") } catch { $tsArBold = $Doc.TextStyles.Add("ARCH_AR_BOLD") }
    try { $tsArBold.SetFont("Arial", $true, $false, 178, 34) } catch { $tsArBold.SetFont("Arial", $true, $false, 0, 34) }

    $Doc.ActiveTextStyle = $tsEn

    $Doc.SetVariable("DIMTXT", 0.26)
    $Doc.SetVariable("DIMASZ", 0.16)
    $Doc.SetVariable("DIMEXO", 0.14)
    $Doc.SetVariable("DIMEXE", 0.14)
    $Doc.SetVariable("DIMGAP", 0.10)
    $Doc.SetVariable("DIMDEC", 2)
    $Doc.SetVariable("DIMTAD", 1)
    $Doc.SetVariable("DIMTXSTY", "ARCH_EN")
    $Doc.SetVariable("DIMZIN", 0)

    # AIA / Saudi Consultancy Layer System
    Ensure-Layer $Doc "A-SITE-BNDY"   1   "DASHED"     50 | Out-Null
    Ensure-Layer $Doc "A-SITE-SETB"   6   "DASHED"     25 | Out-Null
    Ensure-Layer $Doc "A-SITE-ROAD"   8   "Continuous" 18 | Out-Null
    Ensure-Layer $Doc "A-SITE-PARK"   9   "Continuous" 18 | Out-Null
    Ensure-Layer $Doc "A-SITE-ARROW"  30  "DASHED"     18 | Out-Null
    Ensure-Layer $Doc "A-GRID"        8   "CENTER"     13 | Out-Null
    Ensure-Layer $Doc "A-COLS"        7   "Continuous" 40 | Out-Null
    Ensure-Layer $Doc "A-COLS-PATT"   251 "Continuous" 9  | Out-Null
    Ensure-Layer $Doc "A-WALL"        7   "Continuous" 40 | Out-Null
    Ensure-Layer $Doc "A-WALL-INT"    7   "Continuous" 30 | Out-Null
    Ensure-Layer $Doc "A-WALL-PATT"   254 "Continuous" 9  | Out-Null
    Ensure-Layer $Doc "A-WALL-FENC"   30  "Continuous" 35 | Out-Null
    Ensure-Layer $Doc "A-DOOR"        140 "Continuous" 25 | Out-Null
    Ensure-Layer $Doc "A-GLAZ"        150 "Continuous" 25 | Out-Null
    Ensure-Layer $Doc "A-STAIR"       92  "Continuous" 25 | Out-Null
    Ensure-Layer $Doc "A-ADA"         150 "DASHED"     18 | Out-Null
    Ensure-Layer $Doc "A-EGRESS"      1   "DASHED"     25 | Out-Null
    Ensure-Layer $Doc "A-FURN"        9   "Continuous" 15 | Out-Null
    Ensure-Layer $Doc "A-FURN-ACC"    34  "Continuous" 15 | Out-Null
    Ensure-Layer $Doc "A-SANR"        8   "Continuous" 20 | Out-Null
    Ensure-Layer $Doc "A-ELEV-BASE"   251 "Continuous" 35 | Out-Null
    Ensure-Layer $Doc "A-ELEV-BODY"   7   "Continuous" 30 | Out-Null
    Ensure-Layer $Doc "A-ELEV-ROSH"   34  "Continuous" 18 | Out-Null
    Ensure-Layer $Doc "A-ELEV-SIGN"   30  "Continuous" 25 | Out-Null
    Ensure-Layer $Doc "A-SECT-CUT"    7   "Continuous" 50 | Out-Null
    Ensure-Layer $Doc "A-SECT-FILL"   253 "Continuous" 9  | Out-Null
    Ensure-Layer $Doc "A-SECT-BEYD"   8   "Continuous" 18 | Out-Null
    Ensure-Layer $Doc "A-ANNO-DIMS"   14  "Continuous" 15 | Out-Null
    Ensure-Layer $Doc "A-ANNO-IDIM"   92  "Continuous" 13 | Out-Null
    Ensure-Layer $Doc "A-ANNO-TEXT"   7   "Continuous" 18 | Out-Null
    Ensure-Layer $Doc "A-AREA-IDEN"   150 "Continuous" 18 | Out-Null
    Ensure-Layer $Doc "A-TAG"         30  "Continuous" 18 | Out-Null
    Ensure-Layer $Doc "A-GRAPH-BLU"   141 "Continuous" 20 | Out-Null
    Ensure-Layer $Doc "A-GRAPH-GRN"   83  "Continuous" 20 | Out-Null
    Ensure-Layer $Doc "A-GRAPH-ORG"   41  "Continuous" 20 | Out-Null
    Ensure-Layer $Doc "A-GRAPH-PUR"   211 "Continuous" 20 | Out-Null
    Ensure-Layer $Doc "A-GRAPH-RED"   1   "DASHED"     25 | Out-Null
    Ensure-Layer $Doc "A-GRAPH-GRY"   254 "Continuous" 9  | Out-Null
    Ensure-Layer $Doc "A-TITLE"       7   "Continuous" 40 | Out-Null
    Ensure-Layer $Doc "A-TITLE-SUB"   8   "Continuous" 18 | Out-Null
}

function Add-Line {
    param($MS, [double]$x1, [double]$y1, [double]$x2, [double]$y2, [string]$Layer = "0", [double]$LtScale = 0)
    [double[]]$p1 = @($x1, $y1, 0.0); [double[]]$p2 = @($x2, $y2, 0.0)
    $l = $MS.AddLine($p1, $p2); $l.Layer = $Layer
    if ($LtScale -gt 0) { $l.LinetypeScale = $LtScale }
    return $l
}

function Add-Rect {
    param($MS, [double]$x1, [double]$y1, [double]$x2, [double]$y2, [string]$Layer = "0", [double]$Width = 0, [double]$LtScale = 0)
    [double[]]$pts = @($x1,$y1, $x2,$y1, $x2,$y2, $x1,$y2)
    $pl = $MS.AddLightWeightPolyline($pts); $pl.Closed = $true; $pl.Layer = $Layer
    if ($Width -gt 0) { $pl.ConstantWidth = $Width }
    if ($LtScale -gt 0) { $pl.LinetypeScale = $LtScale }
    return $pl
}

function Add-Poly {
    param($MS, [double[]]$Pts, [string]$Layer = "0", [bool]$Closed = $false, [double]$Width = 0, [double]$LtScale = 0)
    $pl = $MS.AddLightWeightPolyline($Pts); $pl.Closed = $Closed; $pl.Layer = $Layer
    if ($Width -gt 0) { $pl.ConstantWidth = $Width }
    if ($LtScale -gt 0) { $pl.LinetypeScale = $LtScale }
    return $pl
}

function Add-Circle {
    param($MS, [double]$cx, [double]$cy, [double]$r, [string]$Layer = "0", [double]$LtScale = 0)
    [double[]]$c = @($cx, $cy, 0.0)
    $ci = $MS.AddCircle($c, $r); $ci.Layer = $Layer
    if ($LtScale -gt 0) { $ci.LinetypeScale = $LtScale }
    return $ci
}

function Add-Arc {
    param($MS, [double]$cx, [double]$cy, [double]$r, [double]$StartDeg, [double]$EndDeg, [string]$Layer = "0")
    [double[]]$c = @($cx, $cy, 0.0)
    $a = $MS.AddArc($c, $r, ($StartDeg * [Math]::PI / 180.0), ($EndDeg * [Math]::PI / 180.0))
    $a.Layer = $Layer
    return $a
}

function Add-HatchRect {
    param($MS, [double]$x1, [double]$y1, [double]$x2, [double]$y2, [string]$Pattern = "SOLID", [double]$Scale = 1.0, [double]$AngleDeg = 0.0, [string]$Layer = "A-WALL-PATT")
    # Native AutoCAD 2D Solid Fill (AcDbSolid: vertex order BL, BR, TL, TR -> 100% reliable, instant vibrant fill!)
    if ($Pattern -eq "SOLID") {
        [double[]]$p1 = @($x1, $y1, 0.0)
        [double[]]$p2 = @($x2, $y1, 0.0)
        [double[]]$p3 = @($x1, $y2, 0.0)
        [double[]]$p4 = @($x2, $y2, 0.0)
        $s = $MS.AddSolid($p1, $p2, $p3, $p4)
        $s.Layer = $Layer
        return $s
    } else {
        # Crisp architectural diagonal hatching lines (ANSI31 style) - 100% reliable!
        $step = [Math]::Max(0.35, $Scale * 8.0)
        $w = $x2 - $x1; $h = $y2 - $y1
        for ($d = -$h; $d -le $w; $d += $step) {
            $lx1 = [Math]::Max($x1, $x1 + $d)
            $ly1 = $y1 + ($lx1 - ($x1 + $d))
            $lx2 = [Math]::Min($x2, $x1 + $d + $h)
            $ly2 = $y1 + ($lx2 - ($x1 + $d))
            if ($lx2 -gt $lx1 + 0.02) { Add-Line $MS $lx1 $ly1 $lx2 $ly2 $Layer | Out-Null }
        }
        return $null
    }
}

function Add-SolidQuad {
    param($MS, [double]$ax, [double]$ay, [double]$bx, [double]$by, [double]$cx, [double]$cy, [double]$dx, [double]$dy, [string]$Layer = "A-GRAPH-BLU")
    # AutoCAD 2D Solid: p1=A, p2=B, p3=D, p4=C (for quad A-B-C-D where A-B is inner chord and D-C is outer chord)
    [double[]]$p1 = @($ax, $ay, 0.0)
    [double[]]$p2 = @($bx, $by, 0.0)
    [double[]]$p3 = @($dx, $dy, 0.0)
    [double[]]$p4 = @($cx, $cy, 0.0)
    $s = $MS.AddSolid($p1, $p2, $p3, $p4)
    $s.Layer = $Layer
    return $s
}

function Add-WallRect {
    param($MS, [double]$x1, [double]$y1, [double]$x2, [double]$y2, [string]$Layer = "A-WALL", [bool]$Fill = $true)
    $null = Add-Rect $MS $x1 $y1 $x2 $y2 $Layer
    if ($Fill) { $null = Add-HatchRect $MS $x1 $y1 $x2 $y2 "SOLID" 1.0 0.0 "A-WALL-PATT" }
}

function Add-Column {
    param($MS, [double]$cx, [double]$cy, [double]$w = 0.35, [double]$h = 0.50)
    $x1 = $cx - $w/2.0; $x2 = $cx + $w/2.0; $y1 = $cy - $h/2.0; $y2 = $cy + $h/2.0
    $null = Add-HatchRect $MS $x1 $y1 $x2 $y2 "SOLID" 1.0 0.0 "A-COLS-PATT"
    $null = Add-Rect $MS $x1 $y1 $x2 $y2 "A-COLS"
}

# ==============================================================================
# INTERNATIONALIZATION (i18n) — ENGLISH / ARABIC / BILINGUAL CAD SUPPORT (v2.2)
# ==============================================================================
$script:ArchLang = "en"
$script:ArchI18nAr = $null

function Test-HasArabicText {
    param([string]$Text)
    if ([string]::IsNullOrWhiteSpace($Text)) { return $false }
    return ($Text -match '[\u0600-\u06FF]')
}

function Initialize-ArchI18n {
    param($Spec, [string]$LanguageOverride = "")
    $lang = "en"
    if (-not [string]::IsNullOrWhiteSpace($LanguageOverride)) {
        $lang = $LanguageOverride.Trim().ToLowerInvariant()
    } elseif ($null -ne $Spec -and $null -ne $Spec.project -and $null -ne $Spec.project.PSObject.Properties['language'] -and -not [string]::IsNullOrWhiteSpace([string]$Spec.project.language)) {
        $lang = ([string]$Spec.project.language).Trim().ToLowerInvariant()
    }
    if ($lang -notin @("en", "ar", "bilingual")) { $lang = "en" }
    $script:ArchLang = $lang

    if ($lang -in @("ar", "bilingual") -and $null -eq $script:ArchI18nAr -and $PSScriptRoot) {
        $dictPath = Join-Path $PSScriptRoot "..\..\..\extensions\i18n\ar.json"
        if (Test-Path $dictPath) {
            try { $script:ArchI18nAr = Get-Content -Raw -Encoding UTF8 $dictPath | ConvertFrom-Json } catch {}
        }
    }
    return $script:ArchLang
}

function Get-ArchText {
    param([string]$Key, [string]$Fallback)
    if ($script:ArchLang -eq "en" -or $null -eq $script:ArchI18nAr -or $null -eq $script:ArchI18nAr.ui) {
        return $Fallback
    }
    $arVal = $null
    if ($null -ne $script:ArchI18nAr.ui.PSObject.Properties[$Key]) {
        $arVal = [string]$script:ArchI18nAr.ui.$Key
    }
    if ([string]::IsNullOrWhiteSpace($arVal)) { return $Fallback }
    if ($script:ArchLang -eq "ar") { return $arVal }
    # Stack Arabic above English on separate MText lines to avoid AutoCAD single-line BiDi scrambling
    return "$arVal\P$Fallback"
}

function Resolve-ArchRoomArabicName {
    param($Room)
    if ($null -eq $Room) { return "" }
    if ($null -ne $Room.PSObject.Properties['name_ar'] -and -not [string]::IsNullOrWhiteSpace([string]$Room.name_ar)) {
        return ([string]$Room.name_ar).Trim()
    }
    $raw = if ($null -ne $Room.PSObject.Properties['name']) { ([string]$Room.name).Trim() } else { "" }
    if ([string]::IsNullOrWhiteSpace($raw)) { return "" }
    if (Test-HasArabicText $raw) { return $raw }
    if ($null -eq $script:ArchI18nAr -or $null -eq $script:ArchI18nAr.rooms) { return "" }

    $upper = $raw.ToUpperInvariant()
    # 1. Exact match in dictionary
    if ($null -ne $script:ArchI18nAr.rooms.PSObject.Properties[$upper]) {
        return [string]$script:ArchI18nAr.rooms.$upper
    }
    # 2. Trailing number pattern e.g. "SHOP 01", "BEDROOM 2", "OFFICE 3"
    if ($upper -match '^(.+?)\s+(\d+[A-Z]?)$') {
        $base = $Matches[1].Trim()
        $num  = $Matches[2].Trim()
        if ($null -ne $script:ArchI18nAr.rooms.PSObject.Properties[$base]) {
            return ("{0} {1}" -f [string]$script:ArchI18nAr.rooms.$base, $num)
        }
    }
    # 3. Longest keyword match
    $bestKey = ""; $bestVal = ""
    foreach ($prop in $script:ArchI18nAr.rooms.PSObject.Properties) {
        $k = [string]$prop.Name
        if ($upper -match [regex]::Escape($k) -and $k.Length -gt $bestKey.Length) {
            $bestKey = $k; $bestVal = [string]$prop.Value
        }
    }
    return $bestVal
}

function Format-ArchRoomDisplayName {
    param($Room)
    $enName = if ($null -ne $Room -and $null -ne $Room.PSObject.Properties['name']) { ([string]$Room.name).Trim() } else { "" }
    if ($script:ArchLang -eq "en") { return $enName }
    $arName = Resolve-ArchRoomArabicName -Room $Room
    if ([string]::IsNullOrWhiteSpace($arName)) { return $enName }
    if ($script:ArchLang -eq "ar" -or $arName -eq $enName) { return $arName }
    return "$arName\P$enName"
}

function Format-ArchAreaLine {
    param([double]$Area, [double]$Ffl)
    $fflFmt = if ($Ffl -ge 0.0) { ("+{0:N2}" -f $Ffl) } else { ("{0:N2}" -f $Ffl) }
    if ($script:ArchLang -eq "ar") {
        return ("{0:N1} م²\P{1}" -f $Area, $fflFmt)
    }
    # Use clean LTR engineering units in 'en' and 'bilingual' to guarantee zero AutoCAD BiDi number scrambling
    return ("{0:N1} m2 | {1}" -f $Area, $fflFmt)
}

function Add-Label {
    param($MS, [double]$x, [double]$y, [string]$Text, [double]$Height = 0.35, [double]$Width = 4.0, [string]$Layer = "A-ANNO-TEXT", [string]$Style = "ARCH_EN", [int]$Attach = 5, [double]$RotDeg = 0.0)
    # Split 2-line stacked bilingual labels (Arabic\PEnglish) into separate RTL + LTR MText objects
    # so AutoCAD's ARABIC_CHARSET paragraph direction NEVER reverses Latin punctuation/numbers on line 2!
    if ($RotDeg -eq 0.0 -and $Text -match '\\P') {
        $segs = @($Text -split '\\P')
        if ($segs.Count -eq 2) {
            $hasAr0 = Test-HasArabicText $segs[0]
            $hasAr1 = Test-HasArabicText $segs[1]
            if ($hasAr0 -xor $hasAr1) {
                $gap = $Height * 1.48
                $yTop = $y; $yBot = $y
                if ($Attach -in @(1, 2, 3))     { $yTop = $y;                  $yBot = $y - $gap }
                elseif ($Attach -in @(7, 8, 9)) { $yTop = $y + $gap;           $yBot = $y }
                else                            { $yTop = $y + ($gap * 0.5);   $yBot = $y - ($gap * 0.5) }
                $null = Add-Label $MS $x $yTop $segs[0] $Height $Width $Layer $Style $Attach 0.0
                return (Add-Label $MS $x $yBot $segs[1] $Height $Width $Layer $Style $Attach 0.0)
            }
        }
    }

    [double[]]$pt = @($x, $y, 0.0)
    $useStyle = $Style
    if (Test-HasArabicText $Text) {
        if ($Style -eq "ARCH_BOLD") { $useStyle = "ARCH_AR_BOLD" }
        elseif ($Style -eq "ARCH_EN") { $useStyle = "ARCH_AR" }
    }
    $mt = $MS.AddMText($pt, $Width, $Text)
    $mt.Layer = $Layer
    try { $mt.StyleName = $useStyle } catch { $mt.StyleName = $Style }
    $mt.Height = $Height
    $mt.AttachmentPoint = $Attach; $mt.InsertionPoint = $pt
    if ($RotDeg -ne 0.0) { $mt.Rotation = $RotDeg * [Math]::PI / 180.0 }
    return $mt
}

function Add-RoomTag {
    param($MS, [double]$x, [double]$y, [string]$Name, [string]$AreaStr, [double]$Width = 4.2, [double]$NameH = 0.34, [double]$AreaH = 0.25)
    $null = Add-Label $MS $x ($y + 0.09) $Name $NameH $Width "A-ANNO-TEXT" "ARCH_BOLD" 8
    $null = Add-Label $MS $x ($y - 0.09) $AreaStr $AreaH $Width "A-AREA-IDEN" "ARCH_EN" 2
}

function Add-TagBadge {
    param($MS, [double]$cx, [double]$cy, [string]$Code, [double]$r = 0.30, [string]$Layer = "A-TAG")
    $txtH = [Math]::Min(0.19, [Math]::Max(0.11, $r * 0.72))
    Add-Circle $MS $cx $cy $r $Layer | Out-Null
    Add-Label  $MS $cx $cy $Code $txtH ([Math]::Max(0.55, $r * 3.0)) $Layer "ARCH_BOLD" 5 | Out-Null
}

function Add-Door {
    param($MS, [double]$hx, [double]$hy, [double]$w = 0.90, [string]$Orient = "H_UP_R", [string]$Layer = "A-DOOR")
    switch ($Orient) {
        "H_UP_R" { Add-Line $MS $hx $hy $hx ($hy + $w) $Layer | Out-Null; Add-Arc $MS $hx $hy $w 0 90 $Layer | Out-Null }
        "H_UP_L" { Add-Line $MS $hx $hy $hx ($hy + $w) $Layer | Out-Null; Add-Arc $MS $hx $hy $w 90 180 $Layer | Out-Null }
        "H_DN_R" { Add-Line $MS $hx $hy $hx ($hy - $w) $Layer | Out-Null; Add-Arc $MS $hx $hy $w 270 360 $Layer | Out-Null }
        "H_DN_L" { Add-Line $MS $hx $hy $hx ($hy - $w) $Layer | Out-Null; Add-Arc $MS $hx $hy $w 180 270 $Layer | Out-Null }
        "V_R_UP" { Add-Line $MS $hx $hy ($hx + $w) $hy $Layer | Out-Null; Add-Arc $MS $hx $hy $w 0 90 $Layer | Out-Null }
        "V_R_DN" { Add-Line $MS $hx $hy ($hx + $w) $hy $Layer | Out-Null; Add-Arc $MS $hx $hy $w 270 360 $Layer | Out-Null }
        "V_L_UP" { Add-Line $MS $hx $hy ($hx - $w) $hy $Layer | Out-Null; Add-Arc $MS $hx $hy $w 90 180 $Layer | Out-Null }
        "V_L_DN" { Add-Line $MS $hx $hy ($hx - $w) $hy $Layer | Out-Null; Add-Arc $MS $hx $hy $w 180 270 $Layer | Out-Null }
    }
}

function Add-DoubleDoorH {
    param($MS, [double]$x1, [double]$x2, [double]$y, [bool]$SwingUp = $true, [string]$Layer = "A-DOOR")
    $half = ($x2 - $x1) / 2.0
    if ($SwingUp) { Add-Door $MS $x1 $y $half "H_UP_R" $Layer; Add-Door $MS $x2 $y $half "H_UP_L" $Layer }
    else          { Add-Door $MS $x1 $y $half "H_DN_R" $Layer; Add-Door $MS $x2 $y $half "H_DN_L" $Layer }
}

function Add-WindowH {
    param($MS, [double]$x1, [double]$x2, [double]$yBot, [double]$thick = 0.25, [string]$Layer = "A-GLAZ")
    $yTop = $yBot + $thick; $ym = $yBot + $thick / 2.0
    Add-Rect $MS $x1 $yBot $x2 $yTop $Layer | Out-Null
    Add-Line $MS $x1 ($ym - 0.03) $x2 ($ym - 0.03) $Layer | Out-Null
    Add-Line $MS $x1 ($ym + 0.03) $x2 ($ym + 0.03) $Layer | Out-Null
}

function Add-WindowV {
    param($MS, [double]$xLeft, [double]$y1, [double]$y2, [double]$thick = 0.25, [string]$Layer = "A-GLAZ")
    $xRight = $xLeft + $thick; $xm = $xLeft + $thick / 2.0
    Add-Rect $MS $xLeft $y1 $xRight $y2 $Layer | Out-Null
    Add-Line $MS ($xm - 0.03) $y1 ($xm - 0.03) $y2 $Layer | Out-Null
    Add-Line $MS ($xm + 0.03) $y1 ($xm + 0.03) $y2 $Layer | Out-Null
}

function Add-GridLineV {
    param($MS, [double]$x, [double]$y1, [double]$y2, [string]$Tag, [bool]$TopBubble = $true, [bool]$BotBubble = $true, [double]$R = 0.50)
    Add-Line $MS $x $y1 $x $y2 "A-GRID" 1.0 | Out-Null
    if ($TopBubble) { Add-Circle $MS $x ($y2 + $R) $R "A-GRID" | Out-Null; Add-Label $MS $x ($y2 + $R) $Tag 0.40 1.2 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null }
    if ($BotBubble) { Add-Circle $MS $x ($y1 - $R) $R "A-GRID" | Out-Null; Add-Label $MS $x ($y1 - $R) $Tag 0.40 1.2 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null }
}

function Add-GridLineH {
    param($MS, [double]$y, [double]$x1, [double]$x2, [string]$Tag, [bool]$LeftBubble = $true, [bool]$RightBubble = $true, [double]$R = 0.50)
    Add-Line $MS $x1 $y $x2 $y "A-GRID" 1.0 | Out-Null
    if ($LeftBubble)  { Add-Circle $MS ($x1 - $R) $y $R "A-GRID" | Out-Null; Add-Label $MS ($x1 - $R) $y $Tag 0.40 1.2 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null }
    if ($RightBubble) { Add-Circle $MS ($x2 + $R) $y $R "A-GRID" | Out-Null; Add-Label $MS ($x2 + $R) $y $Tag 0.40 1.2 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null }
}

function Add-DimAligned {
    param($MS, [double]$x1, [double]$y1, [double]$x2, [double]$y2, [double]$tx, [double]$ty, [string]$Layer = "A-ANNO-DIMS", [double]$TxtH = 0.27)
    [double[]]$p1 = @($x1, $y1, 0.0); [double[]]$p2 = @($x2, $y2, 0.0); [double[]]$tp = @($tx, $ty, 0.0)
    $d = $MS.AddDimAligned($p1, $p2, $tp)
    $d.Layer = $Layer; $d.TextStyle = "ARCH_EN"; $d.TextHeight = $TxtH; $d.TextGap = 0.10
    $d.DecimalSeparator = "."; $d.SuppressTrailingZeros = $false
    $d.Arrowhead1Type = 10; $d.Arrowhead2Type = 10; $d.ArrowheadSize = 0.14
    $d.ExtensionLineOffset = 0.12; $d.ExtensionLineExtend = 0.12; $d.PrimaryUnitsPrecision = 2
    $d.TextColor = 7; $d.DimensionLineColor = 256; $d.ExtensionLineColor = 256
    return $d
}

function Add-ParkingBay {
    param($MS, [double]$x, [double]$y, [double]$w = 2.50, [double]$d = 5.00, [string]$Label = "P1", [bool]$IsADA = $false, [bool]$WheelStopTop = $true, [bool]$DrawCar = $true)
    Add-Rect $MS $x $y ($x + $w) ($y + $d) "A-SITE-PARK" | Out-Null
    $wy = if ($WheelStopTop) { $y + $d - 0.65 } else { $y + 0.65 }
    Add-Rect $MS ($x + 0.35) ($wy - 0.07) ($x + $w - 0.35) ($wy + 0.07) "A-SITE-PARK" | Out-Null
    if ($IsADA) {
        $ax1 = $x + 2.40; $ax2 = $x + $w
        Add-Line $MS $ax1 $y $ax1 ($y + $d) "A-SITE-PARK" | Out-Null
        Add-HatchRect $MS $ax1 $y $ax2 ($y + $d) "ANSI31" 0.04 0.0 "A-SITE-PARK" | Out-Null
        Add-Circle $MS ($x + 1.20) ($y + $d * 0.48) 0.52 "A-GLAZ" | Out-Null
        Add-Label  $MS ($x + 1.20) ($y + $d * 0.48) "ADA" 0.25 1.2 "A-GLAZ" "ARCH_BOLD" 5 | Out-Null
        Add-Label  $MS ($x + 1.20) ($y + 0.55) $Label 0.23 1.8 "A-SITE-PARK" "ARCH_BOLD" 5 | Out-Null
    } else {
        if ($DrawCar) {
            # Detailed car silhouette (body + cabin + windshield + hood)
            $cx1 = $x + 0.34; $cx2 = $x + $w - 0.34; $cy1 = $y + 0.55; $cy2 = $y + $d - 0.85
            Add-Rect $MS $cx1 $cy1 $cx2 $cy2 "A-FURN" | Out-Null
            Add-Rect $MS ($cx1 + 0.14) ($cy1 + 0.75) ($cx2 - 0.14) ($cy2 - 0.95) "A-FURN" | Out-Null
            Add-Line $MS $cx1 ($cy1 + 0.65) ($cx1 + 0.14) ($cy1 + 0.75) "A-FURN" | Out-Null
            Add-Line $MS $cx2 ($cy1 + 0.65) ($cx2 - 0.14) ($cy1 + 0.75) "A-FURN" | Out-Null
            Add-Line $MS $cx1 ($cy2 - 0.80) ($cx1 + 0.14) ($cy2 - 0.95) "A-FURN" | Out-Null
            Add-Line $MS $cx2 ($cy2 - 0.80) ($cx2 - 0.14) ($cy2 - 0.95) "A-FURN" | Out-Null
        }
        Add-Label $MS ($x + $w/2.0) ($y + $d/2.0) $Label 0.26 1.8 "A-SITE-PARK" "ARCH_EN" 5 | Out-Null
    }
}

function Add-SanitaryWC {
    param($MS, [double]$cx, [double]$cy, [string]$Face = "DOWN", [bool]$WithGrabBars = $false)
    switch ($Face) {
        "DOWN"  { Add-Rect $MS ($cx-0.22) ($cy+0.12) ($cx+0.22) ($cy+0.30) "A-FURN" | Out-Null; Add-Circle $MS $cx ($cy-0.06) 0.19 "A-FURN" | Out-Null }
        "UP"    { Add-Rect $MS ($cx-0.22) ($cy-0.30) ($cx+0.22) ($cy-0.12) "A-FURN" | Out-Null; Add-Circle $MS $cx ($cy+0.06) 0.19 "A-FURN" | Out-Null }
        "RIGHT" { Add-Rect $MS ($cx-0.30) ($cy-0.22) ($cx-0.12) ($cy+0.22) "A-FURN" | Out-Null; Add-Circle $MS ($cx+0.06) $cy 0.19 "A-FURN" | Out-Null }
        "LEFT"  { Add-Rect $MS ($cx+0.12) ($cy-0.22) ($cx+0.30) ($cy+0.22) "A-FURN" | Out-Null; Add-Circle $MS ($cx-0.06) $cy 0.19 "A-FURN" | Out-Null }
    }
    if ($WithGrabBars) {
        Add-Line $MS ($cx - 0.35) ($cy + 0.32) ($cx - 0.35) ($cy - 0.45) "A-GLAZ" | Out-Null
        Add-Line $MS ($cx - 0.35) ($cy + 0.32) ($cx + 0.45) ($cy + 0.32) "A-GLAZ" | Out-Null
    }
}

function Add-Basin {
    param($MS, [double]$cx, [double]$cy)
    Add-Rect   $MS ($cx - 0.24) ($cy - 0.19) ($cx + 0.24) ($cy + 0.19) "A-FURN" | Out-Null
    Add-Circle $MS $cx $cy 0.13 "A-FURN" | Out-Null
}

function Add-Chair {
    param($MS, [double]$cx, [double]$cy, [double]$r = 0.22)
    Add-Circle $MS $cx $cy $r "A-FURN" | Out-Null
    Add-Arc    $MS $cx $cy ($r + 0.07) 210 330 "A-FURN" | Out-Null
}

function Add-DeskUnit {
    param($MS, [double]$x, [double]$y, [double]$w = 1.40, [double]$d = 0.75, [string]$ChairSide = "BOTTOM")
    Add-Rect $MS $x $y ($x + $w) ($y + $d) "A-FURN" | Out-Null
    # Monitor/laptop line
    $mx = $x + $w / 2.0
    if ($ChairSide -eq "BOTTOM") {
        Add-Rect  $MS ($mx - 0.25) ($y + $d - 0.22) ($mx + 0.25) ($y + $d - 0.10) "A-FURN-ACC" | Out-Null
        Add-Chair $MS $mx ($y - 0.28) 0.20
    } else {
        Add-Rect  $MS ($mx - 0.25) ($y + 0.10) ($mx + 0.25) ($y + 0.22) "A-FURN-ACC" | Out-Null
        Add-Chair $MS $mx ($y + $d + 0.28) 0.20
    }
}

function Add-StairCore {
    param($MS, [double]$ox, [double]$oy, [bool]$IsFirstFloor = $false)
    # Elevator shaft (SBC 201 ADA wheelchair elevator): local X = [14.50..16.40], Y = [9.60..11.80]
    $ex1 = $ox + 14.50; $ex2 = $ox + 16.40; $ey1 = $oy + 9.60; $ey2 = $oy + 11.80
    Add-WallRect $MS $ex1 $ey1 ($ex1 + 0.20) $ey2 "A-WALL-INT" $true
    Add-WallRect $MS $ex1 ($ey2 - 0.20) $ex2 $ey2 "A-WALL-INT" $true
    Add-WallRect $MS $ex1 $ey1 $ex2 ($ey1 + 0.20) "A-WALL-INT" $true
    Add-WallRect $MS ($ex2 - 0.20) $ey1 $ex2 ($ey1 + 0.50) "A-WALL-INT" $true
    Add-WallRect $MS ($ex2 - 0.20) ($ey2 - 0.50) $ex2 $ey2 "A-WALL-INT" $true
    Add-Rect $MS ($ex1 + 0.25) ($ey1 + 0.25) ($ex2 - 0.25) ($ey2 - 0.25) "A-STAIR" | Out-Null
    Add-Line $MS ($ex1 + 0.25) ($ey1 + 0.25) ($ex2 - 0.25) ($ey2 - 0.25) "A-STAIR" | Out-Null
    Add-Line $MS ($ex1 + 0.25) ($ey2 - 0.25) ($ex2 - 0.25) ($ey1 + 0.25) "A-STAIR" | Out-Null
    Add-Label $MS (($ex1 + $ex2)/2.0) (($ey1 + $ey2)/2.0) "ADA ELEV" 0.21 1.4 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    # U-Shaped Fire-Rated Commercial Staircase (26R @ 17.3cm x 28cm = Exact 4.50m GF-FF!)
    $sx1 = $ox + 14.55; $sx2 = $ox + 17.75
    $sm1 = $ox + 16.00; $sm2 = $ox + 16.30
    $sy1 = $oy + 13.25; $sy2 = $oy + 16.61; $sy3 = $oy + 17.75

    # Fire-rated Stair Enclosure Separation Wall at Y = 12.00 on First Floor with 0.95m 1-hr Fire Door!
    if ($IsFirstFloor) {
        Add-WallRect $MS ($ox + 14.475) ($oy + 12.00) ($ox + 15.10) ($oy + 12.15) "A-WALL-INT" $true
        Add-Door     $MS ($ox + 15.10)  ($oy + 12.08) 0.95 "H_UP_R" "A-DOOR"
        Add-WallRect $MS ($ox + 16.05)  ($oy + 12.00) ($ox + 17.75) ($oy + 12.15) "A-WALL-INT" $true
    }

    Add-Rect $MS $sm1 $sy1 $sm2 $sy2 "A-STAIR" | Out-Null
    for ($i = 0; $i -le 12; $i++) {
        $ty = $sy1 + $i * 0.28
        Add-Line $MS $sx1 $ty $sm1 $ty "A-STAIR" | Out-Null
        Add-Line $MS $sm2 $ty $sx2 $ty "A-STAIR" | Out-Null
    }
    $lx = ($sx1 + $sm1)/2.0; $rx = ($sm2 + $sx2)/2.0; $my = ($sy2 + $sy3)/2.0
    Add-Line $MS $lx $sy1 $lx $my "A-STAIR" | Out-Null
    Add-Line $MS $lx $my  $rx $my "A-STAIR" | Out-Null
    Add-Line $MS $rx $my  $rx $sy1 "A-STAIR" | Out-Null
    Add-Line $MS $lx ($sy1+2.2) ($lx-0.18) ($sy1+1.9) "A-STAIR" | Out-Null
    Add-Line $MS $lx ($sy1+2.2) ($lx+0.18) ($sy1+1.9) "A-STAIR" | Out-Null
    Add-Line $MS $rx ($sy1+0.5) ($rx-0.18) ($sy1+0.8) "A-STAIR" | Out-Null
    Add-Line $MS $rx ($sy1+0.5) ($rx+0.18) ($sy1+0.8) "A-STAIR" | Out-Null

    if ($IsFirstFloor) {
        Add-Label $MS $lx ($sy1 - 0.35) "DN" 0.24 1.0 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
        Add-Label $MS $rx ($sy1 - 0.35) "UP" 0.24 1.0 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
        Add-Label $MS (($sx1+$sx2)/2.0) $my "1-HR FIRE STAIR (26R)" 0.21 3.0 "A-ANNO-TEXT" "ARCH_EN" 5 | Out-Null
    } else {
        Add-Label $MS $lx ($sy1 - 0.40) "UP (26R)" 0.23 1.6 "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
        Add-Label $MS (($sx1+$sx2)/2.0) $my "STAIRCASE (H=4.50m)" 0.21 3.0 "A-ANNO-TEXT" "ARCH_EN" 5 | Out-Null
    }
}

# ==============================================================================
# PLUGIN EXTENSION LOADER: Auto-load custom CAD primitive packs from extensions/blocks/
# Usage in caller script: Get-ArchBlockExtensionPaths | ForEach-Object { . $_ }
# ==============================================================================
function Get-ArchBlockExtensionPaths {
    param([string]$BlocksDir = "")
    $dir = $BlocksDir
    if ([string]::IsNullOrWhiteSpace($dir) -and $PSScriptRoot) {
        $cand = Join-Path $PSScriptRoot "..\..\..\extensions\blocks"
        if (Test-Path $cand) { $dir = (Resolve-Path $cand).Path }
    }
    if ([string]::IsNullOrWhiteSpace($dir) -or -not (Test-Path $dir)) { return @() }
    return @(Get-ChildItem -Path $dir -Filter "*.ps1" -File |
             Where-Object { $_.Name -notlike "_*" } |
             Sort-Object Name |
             ForEach-Object { $_.FullName })
}

# ==============================================================================
# PLUGIN REPLAY HELPER: Resolve extensions/replay/event_log.ps1 path
# Usage in caller script: $ev = Get-ArchEventLogScriptPath; if ($ev) { . $ev }
# ==============================================================================
function Get-ArchEventLogScriptPath {
    if ($PSScriptRoot) {
        $cand = Join-Path $PSScriptRoot "..\..\..\extensions\replay\event_log.ps1"
        if (Test-Path $cand) { return (Resolve-Path $cand).Path }
    }
    return $null
}

# ==============================================================================
# V1.3 UNIVERSAL SHEET-FRAMING, AUTO-PLOT, SCHEDULE TABLE & WRAPPED NOTES ENGINE
# ==============================================================================

function Get-SpecFloorBounds {
    param($Floor, $Project = $null, [double]$Pad = 0.0)
    $script:bMinX = [double]::PositiveInfinity; $script:bMinY = [double]::PositiveInfinity
    $script:bMaxX = [double]::NegativeInfinity; $script:bMaxY = [double]::NegativeInfinity

    function Expand-Box([double]$x1, [double]$y1, [double]$x2, [double]$y2) {
        if ($x1 -lt $script:bMinX) { $script:bMinX = $x1 }
        if ($y1 -lt $script:bMinY) { $script:bMinY = $y1 }
        if ($x2 -gt $script:bMaxX) { $script:bMaxX = $x2 }
        if ($y2 -gt $script:bMaxY) { $script:bMaxY = $y2 }
    }

    if ($null -ne $Floor) {
        foreach ($r in @($Floor.allowed_envelope_rects)) {
            if ($null -ne $r) { Expand-Box ([double]$r.x1) ([double]$r.y1) ([double]$r.x2) ([double]$r.y2) }
        }
        foreach ($w in @($Floor.walls)) {
            if ($null -ne $w) { Expand-Box ([double]$w.x1) ([double]$w.y1) ([double]$w.x2) ([double]$w.y2) }
        }
        foreach ($win in @($Floor.windows)) {
            if ($null -ne $win) {
                $rd = if ($null -ne $win.PSObject.Properties['roshan_depth_m']) { [double]$win.roshan_depth_m } else { 0.0 }
                Expand-Box ([double]$win.x1) ([double]$win.y1 - $rd) ([double]$win.x2) ([double]$win.y2)
            }
        }
    }
    $gfId = if ($null -ne $Project -and $null -ne $Project.PSObject.Properties['ground_floor_id']) { [string]$Project.ground_floor_id } else { "GF" }
    if ($null -ne $Project -and $null -ne $Project.PSObject.Properties['plot_bounds'] -and $null -ne $Project.plot_bounds -and ($null -eq $Floor -or [string]$Floor.id -eq $gfId)) {
        $pb = $Project.plot_bounds
        Expand-Box ([double]$pb.x1) ([double]$pb.y1) ([double]$pb.x2) ([double]$pb.y2)
    }
    if ([double]::IsInfinity($script:bMinX)) {
        $script:bMinX = 0.0; $script:bMinY = 0.0; $script:bMaxX = 20.0; $script:bMaxY = 20.0
    }
    return [PSCustomObject]@{
        x1 = $script:bMinX - $Pad
        y1 = $script:bMinY - $Pad
        x2 = $script:bMaxX + $Pad
        y2 = $script:bMaxY + $Pad
        w  = ($script:bMaxX - $script:bMinX) + 2.0 * $Pad
        h  = ($script:bMaxY - $script:bMinY) + 2.0 * $Pad
    }
}

function Add-WrappedNotesColumn {
    param(
        $MS,
        [double]$xLeft,
        [double]$yTop,
        [double]$yBot,
        [double]$ColWidth,
        [string]$Header = "GENERAL NOTES",
        [string[]]$Notes = @(),
        [double]$TextH = 0.24,
        [string]$Layer = "A-ANNO-TEXT"
    )
    # Uses Top-Left attachment (1) so multi-line MText grows DOWNWARD and never overprints previous notes!
    $yCur = $yTop
    if (-not [string]::IsNullOrWhiteSpace($Header)) {
        Add-Label $MS $xLeft $yCur $Header ($TextH * 1.25) $ColWidth $Layer "ARCH_BOLD" 1 | Out-Null
        $yCur -= ($TextH * 2.0)
        Add-Line $MS $xLeft ($yCur + $TextH * 0.4) ($xLeft + $ColWidth) ($yCur + $TextH * 0.4) "A-TITLE-SUB" | Out-Null
    }
    $avgCharW = $TextH * 0.62
    $charsPerLine = [Math]::Max(18, [int][Math]::Floor($ColWidth / $avgCharW))
    $overflowed = $false

    foreach ($note in $Notes) {
        if ([string]::IsNullOrWhiteSpace($note)) { continue }
        $clean = ($note -replace "`r`n", " " -replace "`n", " ").Trim()
        # Conservative wrapped line count estimate (word-boundary overhead +10%)
        $estLines = [Math]::Max(1, [int][Math]::Ceiling(($clean.Length * 1.12) / [double]$charsPerLine))
        $blockH = ($estLines * $TextH * 1.55) + ($TextH * 0.65)
        if (($yCur - $blockH) -lt $yBot) {
            $overflowed = $true
            # Step down text height gracefully? Never clip outside border: stop and report!
            break
        }
        Add-Label $MS $xLeft $yCur ("- " + $clean) $TextH $ColWidth $Layer "ARCH_EN" 1 | Out-Null
        $yCur -= $blockH
    }
    return [PSCustomObject]@{ EndY = $yCur; Overflowed = $overflowed }
}

function Add-RuledScheduleTable {
    param(
        $MS,
        [double]$x1,
        [double]$yTop,
        [double]$TotalWidth,
        [string]$Title,
        [string[]]$Headers,
        [double[]]$ColWeights,
        [object[]]$Rows,
        [double]$RowH = 0.72,
        [double]$HeaderH = 0.90,
        [double]$TitleH = 1.05,
        [double]$TextH = 0.24
    )
    # Normalize column widths to exact TotalWidth
    $wSum = 0.0
    foreach ($cw in $ColWeights) { $wSum += [double]$cw }
    if ($wSum -le 0.0) { $wSum = 1.0 }
    $colX = New-Object System.Collections.Generic.List[double]
    $cx = $x1
    $colX.Add($cx)
    foreach ($cw in $ColWeights) {
        $cx += $TotalWidth * ([double]$cw / $wSum)
        $colX.Add($cx)
    }
    $x2 = $x1 + $TotalWidth
    $nRows = @($Rows).Count
    $isMultiTitle = ($Title -match '\\P')
    $effTitleH = if ($isMultiTitle) { [Math]::Max($TitleH, $TextH * 5.6) } else { $TitleH }
    $titleTxtH = if ($isMultiTitle) { $TextH * 0.96 } else { $TextH * 1.25 }
    $yTitleBot = $yTop - $effTitleH
    $yHeadBot  = $yTitleBot - $HeaderH
    $yBot      = $yHeadBot - ($nRows * $RowH)

    # Outer box & title band
    Add-HatchRect $MS $x1 $yTitleBot $x2 $yTop "SOLID" 1.0 0.0 "A-WALL-PATT" | Out-Null
    Add-Rect $MS $x1 $yBot $x2 $yTop "A-TITLE" 0.04 | Out-Null
    Add-Line $MS $x1 $yTitleBot $x2 $yTitleBot "A-TITLE" | Out-Null
    Add-Label $MS (($x1 + $x2) * 0.5) (($yTop + $yTitleBot) * 0.5) $Title $titleTxtH ($TotalWidth - 0.4) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null

    # Column header band
    Add-HatchRect $MS $x1 $yHeadBot $x2 $yTitleBot "SOLID" 1.0 0.0 "A-GRAPH-GRY" | Out-Null
    Add-Line $MS $x1 $yHeadBot $x2 $yHeadBot "A-TITLE" | Out-Null
    for ($c = 0; $c -lt $Headers.Count; $c++) {
        $cL = $colX[$c]; $cR = $colX[$c + 1]
        if ($c -gt 0) { Add-Line $MS $cL $yBot $cL $yTitleBot "A-TITLE-SUB" | Out-Null }
        Add-Label $MS (($cL + $cR) * 0.5) (($yTitleBot + $yHeadBot) * 0.5) $Headers[$c] ($TextH * 1.02) ([Math]::Max(0.4, ($cR - $cL) - 0.25)) "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    }

    # Data rows
    for ($r = 0; $r -lt $nRows; $r++) {
        $ryTop = $yHeadBot - $r * $RowH
        $ryBot = $ryTop - $RowH
        $ryMid = ($ryTop + $ryBot) * 0.5
        if ($r -lt ($nRows - 1)) { Add-Line $MS $x1 $ryBot $x2 $ryBot "A-TITLE-SUB" | Out-Null }
        $rowVals = @($Rows[$r])
        for ($c = 0; $c -lt $Headers.Count -and $c -lt $rowVals.Count; $c++) {
            $cL = $colX[$c]; $cR = $colX[$c + 1]
            $cellW = [Math]::Max(0.4, ($cR - $cL) - 0.25)
            $cellTxt = [string]$rowVals[$c]
            $lay = if ($c -eq 0) { "A-TAG" } else { "A-ANNO-TEXT" }
            $sty = if ($c -eq 0) { "ARCH_BOLD" } else { "ARCH_EN" }
            $att = if ($c -eq 0) { 5 } else { 4 }
            $tx  = if ($c -eq 0) { ($cL + $cR) * 0.5 } else { $cL + 0.16 }
            # Auto-shrink text height slightly if cell string is wide so it never overflows column bounds
            $estW = $cellTxt.Length * ($TextH * 0.56)
            $useH = if ($estW -gt $cellW -and $estW -gt 0.01) { [Math]::Max($TextH * 0.68, $TextH * ($cellW / $estW)) } else { $TextH }
            Add-Label $MS $tx $ryMid $cellTxt $useH $cellW $lay $sty $att | Out-Null
        }
    }
    return [PSCustomObject]@{ x1 = $x1; y1 = $yBot; x2 = $x2; y2 = $yTop; Height = ($yTop - $yBot) }
}

function Add-SheetFrameAndTitleBlock {
    param(
        $MS,
        [double]$x1,
        [double]$y1,
        [double]$x2,
        [double]$y2,
        [string]$ProjectTitle = "ARCHITECTURAL DESIGN PACKAGE",
        [string]$Subtitle = "",
        [string]$SheetTitle = "ARCHITECTURAL PLAN",
        [string]$SheetNo = "A-101",
        [string]$ScaleText = "1:100",
        [string]$DateText = "",
        [string]$IssuedText = "ISSUED FOR CLIENT REVIEW",
        [double]$BannerH = 3.2
    )
    if ([string]::IsNullOrWhiteSpace($DateText)) { $DateText = (Get-Date).ToString("MMM yyyy").ToUpper() }
    $outerPad = 0.45
    Add-Rect $MS ($x1 - $outerPad) ($y1 - $outerPad) ($x2 + $outerPad) ($y2 + $outerPad) "A-TITLE" 0.10 | Out-Null
    Add-Rect $MS $x1 $y1 $x2 $y2 "A-TITLE" 0.04 | Out-Null

    # Crisp bottom architectural title strip (zero wasted 30%-wide sidebar eating plan area!)
    $yStrip = $y1 + $BannerH
    Add-Line $MS $x1 $yStrip $x2 $yStrip "A-TITLE" | Out-Null

    $w = $x2 - $x1
    $c1 = $x1 + $w * 0.46
    $c2 = $x1 + $w * 0.78
    $c3 = $x1 + $w * 0.90
    Add-Line $MS $c1 $y1 $c1 $yStrip "A-TITLE" | Out-Null
    Add-Line $MS $c2 $y1 $c2 $yStrip "A-TITLE" | Out-Null
    Add-Line $MS $c3 $y1 $c3 $yStrip "A-TITLE" | Out-Null

    $yMid = ($y1 + $yStrip) * 0.5
    $thBig = [Math]::Min(0.42, $BannerH * 0.145)
    $thMed = [Math]::Min(0.30, $BannerH * 0.105)
    $thSml = [Math]::Min(0.20, $BannerH * 0.072)

    # Dynamically fit ProjectTitle & SheetTitle (handles single-line AND stacked \P bilingual titles cleanly!)
    $col1W = [Math]::Max(3.0, ($c1 - $x1) - 1.0)
    $col2W = [Math]::Max(3.0, ($c2 - $c1) - 0.8)
    $col3W = [Math]::Max(2.0, ($c3 - $c2) - 0.4)
    $col4W = [Math]::Max(1.6, ($x2 - $c3) - 0.4)

    $ptMaxLen = 1
    foreach ($seg in ($ProjectTitle -split '\\P')) { if ($seg.Length -gt $ptMaxLen) { $ptMaxLen = $seg.Length } }
    $ptBase = if ($ProjectTitle -match '\\P') { $thBig * 0.72 } else { $thBig }
    $ptEst  = $ptMaxLen * ($ptBase * 0.60)
    $ptH    = if ($ptEst -gt $col1W) { [Math]::Max(0.16, $ptBase * ($col1W / $ptEst)) } else { $ptBase }

    $subEst = [Math]::Max(1, $Subtitle.Length) * ($thSml * 0.56)
    $subH   = if ($subEst -gt $col1W) { [Math]::Max(0.13, $thSml * ($col1W / $subEst)) } else { $thSml }

    $stMaxLen = 1
    foreach ($seg in ($SheetTitle -split '\\P')) { if ($seg.Length -gt $stMaxLen) { $stMaxLen = $seg.Length } }
    $stBase = if ($SheetTitle -match '\\P') { $thBig * 0.64 } else { $thBig * 0.86 }
    $stEst  = $stMaxLen * ($stBase * 0.60)
    $stH    = if ($stEst -gt $col2W) { [Math]::Max(0.16, $stBase * ($col2W / $stEst)) } else { $stBase }

    $yRowTop = $y1 + $BannerH * 0.69
    $yRowBot = $y1 + $BannerH * 0.25

    $issuedDisplay = if ($IssuedText -eq "ISSUED FOR CLIENT REVIEW") {
        if ($script:ArchLang -eq "ar" -and $null -ne $script:ArchI18nAr -and $null -ne $script:ArchI18nAr.ui.issued_for_review) { [string]$script:ArchI18nAr.ui.issued_for_review }
        elseif ($script:ArchLang -eq "bilingual" -and $null -ne $script:ArchI18nAr -and $null -ne $script:ArchI18nAr.ui.issued_for_review) { ("{0}\P{1}" -f $script:ArchI18nAr.ui.issued_for_review, $IssuedText) }
        else { $IssuedText }
    } else { $IssuedText }
    $issH = if ($issuedDisplay -match '\\P') { $thSml * 0.82 } else { $thSml }

    Add-Label $MS ($x1 + 0.5) $yRowTop $ProjectTitle $ptH $col1W "A-ANNO-TEXT" "ARCH_BOLD" 4 | Out-Null
    if (-not [string]::IsNullOrWhiteSpace($Subtitle)) {
        Add-Label $MS ($x1 + 0.5) $yRowBot $Subtitle $subH $col1W "A-AREA-IDEN" "ARCH_EN" 4 | Out-Null
    }
    Add-Label $MS (($c1 + $c2) * 0.5) $yRowTop $SheetTitle $stH $col2W "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
    Add-Label $MS (($c1 + $c2) * 0.5) $yRowBot $issuedDisplay $issH $col2W "A-TITLE-SUB" "ARCH_EN" 5 | Out-Null

    # Separate Arabic label & numeric value across lines so AutoCAD never BiDi-scrambles scales or dates
    if ($script:ArchLang -in @("ar", "bilingual") -and $null -ne $script:ArchI18nAr -and $null -ne $script:ArchI18nAr.ui) {
        $scAr = if ($null -ne $script:ArchI18nAr.ui.scale) { [string]$script:ArchI18nAr.ui.scale } else { "المقياس" }
        $dtAr = if ($null -ne $script:ArchI18nAr.ui.date)  { [string]$script:ArchI18nAr.ui.date }  else { "التاريخ" }
        Add-Label $MS (($c2 + $c3) * 0.5) $yRowTop ("{0}\P{1}" -f $scAr, $ScaleText) ($thSml * 0.92) $col3W "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
        Add-Label $MS (($c2 + $c3) * 0.5) $yRowBot ("{0}\P{1}" -f $dtAr, $DateText)  ($thSml * 0.92) $col3W "A-TITLE-SUB" "ARCH_EN" 5 | Out-Null
    } else {
        Add-Label $MS (($c2 + $c3) * 0.5) $yRowTop ("SCALE: {0}" -f $ScaleText) $thSml $col3W "A-ANNO-TEXT" "ARCH_BOLD" 5 | Out-Null
        Add-Label $MS (($c2 + $c3) * 0.5) $yRowBot ("DATE: {0}" -f $DateText)   $thSml $col3W "A-TITLE-SUB" "ARCH_EN" 5 | Out-Null
    }

    $snH = [Math]::Min($thBig * 1.05, $col4W / 3.9)
    Add-Label $MS (($c3 + $x2) * 0.5) $yMid $SheetNo $snH $col4W "A-TAG" "ARCH_BOLD" 5 | Out-Null

    return [PSCustomObject]@{
        PlotLL = @([double]($x1 - $outerPad - 0.3), [double]($y1 - $outerPad - 0.3))
        PlotUR = @([double]($x2 + $outerPad + 0.3), [double]($y2 + $outerPad + 0.3))
        ContentYMin = $yStrip
    }
}

function Plot-WindowPdf {
    param(
        $Doc,
        [string]$OutPath,
        [double[]]$LL,
        [double[]]$UR,
        [string]$Media = "ISO_full_bleed_A3_(420.00_x_297.00_MM)",
        [int]$Rotation = -1,
        [string]$Plotter = "AutoCAD PDF (High Quality Print).pc3",
        [string]$StyleSheet = "acad.ctb",
        [bool]$Extents = $false
    )
    # Auto-choose Landscape (0) vs Portrait (1) from window aspect ratio so drawings fill 80-90% of the page!
    $rotUse = $Rotation
    if ($rotUse -lt 0) {
        if (-not $Extents -and $null -ne $LL -and $null -ne $UR) {
            $dx = [Math]::Abs([double]$UR[0] - [double]$LL[0])
            $dy = [Math]::Abs([double]$UR[1] - [double]$LL[1])
            $rotUse = if ($dy -gt ($dx * 1.05)) { 1 } else { 0 }
        } else {
            $rotUse = 0
        }
    }

    $Doc.SetVariable("BACKGROUNDPLOT", 0)
    $layout = $Doc.ModelSpace.Layout
    Invoke-Retry { $layout.RefreshPlotDeviceInfo() } | Out-Null
    try { $layout.ConfigName = $Plotter } catch { $layout.ConfigName = "DWG To PDF.pc3" }
    $layout.CanonicalMediaName = $Media
    $layout.PlotRotation = $rotUse
    $layout.CenterPlot = $true
    $layout.StandardScale = 0
    $layout.UseStandardScale = $true
    $layout.StyleSheet = $StyleSheet
    $layout.PlotWithLineweights = $true

    # Lesson #25: ALWAYS call SetWindowToPlot BEFORE PlotType = 4!
    if ($Extents) {
        $layout.PlotType = 1
    } else {
        [double[]]$pLL = @([double]$LL[0], [double]$LL[1])
        [double[]]$pUR = @([double]$UR[0], [double]$UR[1])
        $layout.SetWindowToPlot($pLL, $pUR)
        $layout.PlotType = 4
    }
    if (Test-Path $OutPath) { Remove-Item $OutPath -Force }
    Invoke-Retry { $Doc.Plot.PlotToFile($OutPath) } | Out-Null

    # Return estimated printable fill ratio so callers can verify >= 65% sheet fill
    $paperW = if ($rotUse -eq 1) { 297.0 } else { 420.0 }
    $paperH = if ($rotUse -eq 1) { 420.0 } else { 297.0 }
    $fillRatio = 0.85
    if (-not $Extents -and $null -ne $LL -and $null -ne $UR) {
        $dx = [Math]::Max(0.1, [Math]::Abs([double]$UR[0] - [double]$LL[0]))
        $dy = [Math]::Max(0.1, [Math]::Abs([double]$UR[1] - [double]$LL[1]))
        $sc = [Math]::Min(($paperW / $dx), ($paperH / $dy))
        $fillRatio = [Math]::Round((($dx * $sc) * ($dy * $sc)) / ($paperW * $paperH), 3)
    }
    return [PSCustomObject]@{ OutPath = $OutPath; Rotation = $rotUse; FillRatio = $fillRatio }
}

function Get-SpecOpeningSchedule {
    param($Spec)
    # Builds unified, de-duplicated Door & Window/Shutter schedules strictly from plan_spec.json
    $doorMap = @{}
    $winMap  = @{}
    $floorOrder = @{}
    $idx = 0
    foreach ($fl in @($Spec.floors | Sort-Object { if ($null -ne $_.ffl_m) { [double]$_.ffl_m } else { 0.0 } })) {
        $floorOrder[[string]$fl.id] = $idx++
    }
    foreach ($fl in @($Spec.floors)) {
        $fid = [string]$fl.id
        $typMult = if ($null -ne $fl.PSObject.Properties['typical_count'] -and [int]$fl.typical_count -gt 1) { [int]$fl.typical_count } else { 1 }
        foreach ($d in @($fl.doors)) {
            if ($null -eq $d) { continue }
            $w = if ([string]$d.orientation -eq "H") { [double]$d.x2 - [double]$d.x1 } else { [double]$d.y2 - [double]$d.y1 }
            $h = if ($null -ne $d.PSObject.Properties['height_m'] -and $null -ne $d.height_m) { [double]$d.height_m } else { 2.20 }
            $tag = [string]$d.tag
            $key = "{0}|{1:N2}x{2:N2}" -f $tag, $w, $h
            if (-not $doorMap.ContainsKey($key)) {
                $desc = if ($null -ne $d.PSObject.Properties['spec_desc'] -and -not [string]::IsNullOrWhiteSpace([string]$d.spec_desc)) {
                    [string]$d.spec_desc
                } elseif ($null -ne $d.PSObject.Properties['description'] -and -not [string]::IsNullOrWhiteSpace([string]$d.description)) {
                    [string]$d.description
                } elseif ($tag -match "^FE") {
                    "1-hr fire-rated steel exit door w/ panic bar"
                } elseif ($tag -match "^FD") {
                    "1-hr/2-hr fire-rated steel door w/ closer"
                } elseif ([string]$d.type -eq "sliding" -or [string]$d.type -eq "gate" -or $tag -match "^G") {
                    "Motorized sliding steel yard gate (open to sky)"
                } else {
                    $tp = [string]$d.type
                    $adaStr = if ($null -ne $d.PSObject.Properties['is_ada'] -and $d.is_ada) { ", ADA lever & closer" } else { "" }
                    "$tp architectural door$adaStr"
                }
                $doorMap[$key] = [PSCustomObject]@{
                    Tag = $tag; Width = [Math]::Round($w, 2); Height = [Math]::Round($h, 2)
                    Qty = 0; FloorSet = (New-Object System.Collections.Generic.HashSet[string]); Floors = @(); Desc = $desc
                }
            }
            $doorMap[$key].Qty += $typMult
            $null = $doorMap[$key].FloorSet.Add($fid)
        }
        foreach ($o in @($fl.windows)) {
            if ($null -eq $o) { continue }
            $w = if ([string]$o.orientation -eq "H") { [double]$o.x2 - [double]$o.x1 } else { [double]$o.y2 - [double]$o.y1 }
            $tag = [string]$o.tag
            $isSf = ($tag -match "^SF")
            $h = if ($null -ne $o.PSObject.Properties['height_m'] -and $null -ne $o.height_m) { [double]$o.height_m } elseif ($isSf) { 3.20 } else { 1.65 }
            $sill = if ($null -ne $o.PSObject.Properties['sill_m'] -and $null -ne $o.sill_m) { [double]$o.sill_m } elseif ($isSf) { 0.00 } else { 0.95 }
            $key = "{0}|{1:N2}x{2:N2}" -f $tag, $w, $h
            if (-not $winMap.ContainsKey($key)) {
                $desc = if ($null -ne $o.PSObject.Properties['spec_desc'] -and -not [string]::IsNullOrWhiteSpace([string]$o.spec_desc)) {
                    [string]$o.spec_desc
                } elseif ($null -ne $o.PSObject.Properties['description'] -and -not [string]::IsNullOrWhiteSpace([string]$o.description)) {
                    [string]$o.description
                } elseif ($null -ne $o.PSObject.Properties['roshan_depth_m'] -and [double]$o.roshan_depth_m -gt 0) {
                    ("Roshan bay window + mashrabiya, proj. {0:N2}m" -f [double]$o.roshan_depth_m)
                } elseif ($isSf) {
                    "Aluminum storefront glazing, 12mm tempered DGU"
                } else {
                    "Thermally broken Low-E DGU"
                }
                $winMap[$key] = [PSCustomObject]@{
                    Tag = $tag; Width = [Math]::Round($w, 2); Height = [Math]::Round($h, 2); Sill = [Math]::Round($sill, 2)
                    Qty = 0; FloorSet = (New-Object System.Collections.Generic.HashSet[string]); Floors = @(); Desc = $desc
                }
            }
            $winMap[$key].Qty += $typMult
            $null = $winMap[$key].FloorSet.Add($fid)
        }
        foreach ($rs in @($fl.rolling_shutters)) {
            if ($null -eq $rs) { continue }
            $w = if ([string]$rs.orientation -eq "V") { [double]$rs.y2 - [double]$rs.y1 } else { [double]$rs.x2 - [double]$rs.x1 }
            $h = if ($null -ne $rs.PSObject.Properties['height_m'] -and $null -ne $rs.height_m) { [double]$rs.height_m } else { 4.50 }
            $sill = if ($null -ne $rs.PSObject.Properties['sill_m'] -and $null -ne $rs.sill_m) { [double]$rs.sill_m } else { 0.00 }
            $tag = [string]$rs.tag
            $key = "{0}|{1:N2}x{2:N2}" -f $tag, $w, $h
            if (-not $winMap.ContainsKey($key)) {
                $desc = if ($null -ne $rs.PSObject.Properties['spec_desc'] -and -not [string]::IsNullOrWhiteSpace([string]$rs.spec_desc)) {
                    [string]$rs.spec_desc
                } elseif ($null -ne $rs.PSObject.Properties['description'] -and -not [string]::IsNullOrWhiteSpace([string]$rs.description)) {
                    [string]$rs.description
                } else {
                    "Motorized insulated galvanized steel rolling shutter"
                }
                $winMap[$key] = [PSCustomObject]@{
                    Tag = $tag; Width = [Math]::Round($w, 2); Height = [Math]::Round($h, 2); Sill = [Math]::Round($sill, 2)
                    Qty = 0; FloorSet = (New-Object System.Collections.Generic.HashSet[string]); Floors = @(); Desc = $desc
                }
            }
            $winMap[$key].Qty += $typMult
            $null = $winMap[$key].FloorSet.Add($fid)
        }
    }
    foreach ($item in $doorMap.Values) {
        $item.Floors = @(@($item.FloorSet) | Sort-Object { if ($floorOrder.ContainsKey($_)) { $floorOrder[$_] } else { 99 } })
    }
    foreach ($item in $winMap.Values) {
        $item.Floors = @(@($item.FloorSet) | Sort-Object { if ($floorOrder.ContainsKey($_)) { $floorOrder[$_] } else { 99 } })
    }
    return [PSCustomObject]@{
        Doors   = @($doorMap.Values | Sort-Object Tag, Width)
        Windows = @($winMap.Values  | Sort-Object Tag, Width)
    }
}

function Get-RectUnionArea {
    param([object[]]$Rects)
    # Exact 2D union area via coordinate compression (never double-counts overlapping rectangles!)
    $clean = New-Object System.Collections.ArrayList
    $rawX = New-Object System.Collections.Generic.List[double]
    $rawY = New-Object System.Collections.Generic.List[double]
    foreach ($r in @($Rects)) {
        if ($null -eq $r) { continue }
        $x1 = [Math]::Min([double]$r.x1, [double]$r.x2); $x2 = [Math]::Max([double]$r.x1, [double]$r.x2)
        $y1 = [Math]::Min([double]$r.y1, [double]$r.y2); $y2 = [Math]::Max([double]$r.y1, [double]$r.y2)
        if (($x2 - $x1) -lt 0.005 -or ($y2 - $y1) -lt 0.005) { continue }
        $null = $clean.Add([PSCustomObject]@{ x1 = $x1; y1 = $y1; x2 = $x2; y2 = $y2 })
        $rawX.Add($x1); $rawX.Add($x2); $rawY.Add($y1); $rawY.Add($y2)
    }
    if ($clean.Count -eq 0) { return 0.0 }
    $rawX.Sort(); $rawY.Sort()
    $xs = New-Object System.Collections.Generic.List[double]
    foreach ($v in $rawX) { if ($xs.Count -eq 0 -or ($v - $xs[$xs.Count - 1]) -gt 0.002) { $xs.Add($v) } }
    $ys = New-Object System.Collections.Generic.List[double]
    foreach ($v in $rawY) { if ($ys.Count -eq 0 -or ($v - $ys[$ys.Count - 1]) -gt 0.002) { $ys.Add($v) } }
    $area = 0.0
    for ($i = 0; $i -lt ($xs.Count - 1); $i++) {
        $mx = ($xs[$i] + $xs[$i + 1]) * 0.5
        $dx = $xs[$i + 1] - $xs[$i]
        for ($j = 0; $j -lt ($ys.Count - 1); $j++) {
            $my = ($ys[$j] + $ys[$j + 1]) * 0.5
            foreach ($r in $clean) {
                if ($mx -gt $r.x1 -and $mx -lt $r.x2 -and $my -gt $r.y1 -and $my -lt $r.y2) {
                    $area += $dx * ($ys[$j + 1] - $ys[$j])
                    break
                }
            }
        }
    }
    return [Math]::Round($area, 2)
}

function Get-SpecFloorBuiltRects {
    param($Floor)
    # Collects TRUE built geometry rects (rooms + walls + shafts + stairs + elevator), NEVER raw zoning envelopes!
    $rects = New-Object System.Collections.ArrayList
    if ($null -eq $Floor) { return @() }
    foreach ($rm in @($Floor.rooms)) {
        if ($null -eq $rm) { continue }
        if ($null -ne $rm.PSObject.Properties['is_outdoor'] -and [bool]$rm.is_outdoor) { continue }
        foreach ($rr in @($rm.rects)) { if ($null -ne $rr) { $null = $rects.Add($rr) } }
    }
    foreach ($w in @($Floor.walls)) { if ($null -ne $w) { $null = $rects.Add($w) } }
    if ($null -ne $Floor.PSObject.Properties['shafts'] -and $null -ne $Floor.shafts) {
        foreach ($sh in @($Floor.shafts)) { if ($null -ne $sh) { $null = $rects.Add($sh) } }
    }
    if ($null -ne $Floor.PSObject.Properties['stairs'] -and $null -ne $Floor.stairs) {
        foreach ($st in @($Floor.stairs)) {
            if ($null -ne $st -and $null -ne $st.PSObject.Properties['enclosure_clear'] -and $null -ne $st.enclosure_clear) { $null = $rects.Add($st.enclosure_clear) }
        }
    }
    if ($null -ne $Floor.PSObject.Properties['elevator'] -and $null -ne $Floor.elevator -and $null -ne $Floor.elevator.cab) {
        $null = $rects.Add($Floor.elevator.cab)
    }
    if ($rects.Count -eq 0) {
        foreach ($env in @($Floor.allowed_envelope_rects)) { if ($null -ne $env) { $null = $rects.Add($env) } }
    }
    return $rects.ToArray()
}

function Get-PolygonArea {
    param([object[]]$Points)
    $pts = @($Points)
    if ($pts.Count -lt 3) { return 0.0 }
    $sum = 0.0
    for ($i = 0; $i -lt $pts.Count; $i++) {
        $j = ($i + 1) % $pts.Count
        $x1 = [double]$pts[$i][0]; $y1 = [double]$pts[$i][1]
        $x2 = [double]$pts[$j][0]; $y2 = [double]$pts[$j][1]
        $sum += ($x1 * $y2 - $x2 * $y1)
    }
    return [Math]::Round([Math]::Abs($sum) * 0.5, 2)
}

function Get-SpecProfile {
    param($Spec)
    # 100% Typology & Code-Agnostic Profile Resolver (reads project.typology, code_profile, facade_palette, setbacks, streets)
    $proj = $Spec.project
    $siteObj = if ($null -ne $Spec.PSObject.Properties['site'] -and $null -ne $Spec.site) { $Spec.site } elseif ($null -ne $Spec.PSObject.Properties['_site'] -and $null -ne $Spec._site) { $Spec._site } else { $null }
    $floors = @($Spec.floors | Sort-Object { if ($null -ne $_.ffl_m) { [double]$_.ffl_m } else { 0.0 } })

    $hasWarehouse = $false; $hasRetail = $false; $hasBedrooms = $false; $hasClinic = $false
    $hasRoshans = $false; $hasElevator = $false; $hasBasement = $false; $maxTypicalCount = 1
    foreach ($fl in $floors) {
        if ($null -ne $fl.PSObject.Properties['typical_count'] -and [int]$fl.typical_count -gt $maxTypicalCount) { $maxTypicalCount = [int]$fl.typical_count }
        if (($null -ne $fl.PSObject.Properties['is_basement'] -and [bool]$fl.is_basement) -or ($null -ne $fl.PSObject.Properties['ffl_m'] -and [double]$fl.ffl_m -lt -0.1)) { $hasBasement = $true }
        if ($null -ne $fl.PSObject.Properties['elevator'] -and $null -ne $fl.elevator) { $hasElevator = $true }
        foreach ($env in @($fl.allowed_envelope_rects)) {
            if ($null -ne $env -and $null -ne $env.PSObject.Properties['id'] -and [string]$env.id -match "WAREHOUSE|WH") { $hasWarehouse = $true }
        }
        foreach ($rm in @($fl.rooms)) {
            if ($null -eq $rm) { continue }
            $rN1 = if ($null -ne $rm.PSObject.Properties['name']) { [string]$rm.name } else { "" }
            $rI1 = if ($null -ne $rm.PSObject.Properties['id'])   { [string]$rm.id }   else { "" }
            $rn = ($rN1 + " " + $rI1).ToUpper()
            if ($rn -match "WAREHOUSE") { $hasWarehouse = $true }
            if ($rn -match "SHOP|RETAIL|SHOWROOM") { $hasRetail = $true }
            if ($rn -match "BEDROOM|MAJLIS|MAJLES|LIVING|DINING|MASTER|DRESSING|JACUZZI|MAID") { $hasBedrooms = $true }
            if ($rn -match "CLINIC|EXAM|TREATMENT|PHARMACY|TRIAGE|LAB") { $hasClinic = $true }
        }
        foreach ($w in @($fl.windows)) {
            if ($null -ne $w -and $null -ne $w.PSObject.Properties['roshan_depth_m'] -and [double]$w.roshan_depth_m -gt 0.05) { $hasRoshans = $true }
        }
    }
    $hasTruck = ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['truck'] -and $null -ne $siteObj.truck)

    $typology = if ($null -ne $proj -and $null -ne $proj.PSObject.Properties['typology'] -and -not [string]::IsNullOrWhiteSpace([string]$proj.typology)) {
        ([string]$proj.typology).ToLower()
    } elseif ($hasWarehouse -or ($hasRetail -and -not $hasBedrooms)) {
        "mixed_use"
    } elseif ($hasClinic) {
        "clinic"
    } elseif ($hasBedrooms) {
        if ($maxTypicalCount -gt 1 -or $floors.Count -ge 4) { "residential" } else { "villa" }
    } else {
        "office"
    }

    $cp = if ($null -ne $proj -and $null -ne $proj.PSObject.Properties['code_profile'] -and $null -ne $proj.code_profile) { $proj.code_profile } else { $null }
    $codeName = if ($null -ne $cp -and $null -ne $cp.PSObject.Properties['name'] -and -not [string]::IsNullOrWhiteSpace([string]$cp.name)) {
        [string]$cp.name
    } else {
        switch ($typology) {
            "villa"       { "SBC 1101 Residential Villa Code" }
            "residential" { "SBC 201 Multi-Family Residential Code" }
            "clinic"      { "SBC 201 / MOH Healthcare Facility Code" }
            "office"      { "SBC 201 Commercial Office Code" }
            default       { "SBC 201 / 601 / 701 / 801" }
        }
    }
    $maxGfPct = if ($null -ne $cp -and $null -ne $cp.PSObject.Properties['max_gf_coverage_pct'] -and [double]$cp.max_gf_coverage_pct -gt 0) { [double]$cp.max_gf_coverage_pct } else { 60.0 }
    $maxFfPct = if ($null -ne $cp -and $null -ne $cp.PSObject.Properties['max_ff_coverage_pct'] -and [double]$cp.max_ff_coverage_pct -gt 0) {
        [double]$cp.max_ff_coverage_pct
    } elseif ($typology -eq "villa" -or $typology -eq "residential") { 65.0 } else { 70.0 }
    $maxEgM = if ($null -ne $cp -and $null -ne $cp.PSObject.Properties['max_egress_m'] -and [double]$cp.max_egress_m -gt 0) {
        [double]$cp.max_egress_m
    } elseif ($null -ne $proj -and $null -ne $proj.PSObject.Properties['tolerances'] -and $null -ne $proj.tolerances.PSObject.Properties['max_egress_travel_m']) {
        [double]$proj.tolerances.max_egress_travel_m
    } else { 23.0 }

    $pkRatioLabel = if ($null -ne $cp -and $null -ne $cp.PSObject.Properties['parking_ratio_desc'] -and -not [string]::IsNullOrWhiteSpace([string]$cp.parking_ratio_desc)) {
        [string]$cp.parking_ratio_desc
    } else {
        switch ($typology) {
            "villa"       { "SBC 1101 (2 Cars/Villa)" }
            "residential" { "MOMRAH (1-1.5/Unit)" }
            "clinic"      { "MOH (1/30 m2)" }
            default       { "MOMRAH (1/50 m2)" }
        }
    }
    $pkDemandOverride = if ($null -ne $cp -and $null -ne $cp.PSObject.Properties['parking_demand_count'] -and $null -ne $cp.parking_demand_count) { [int]$cp.parking_demand_count } else { -1 }

    $fp = if ($null -ne $proj -and $null -ne $proj.PSObject.Properties['facade_palette'] -and $null -ne $proj.facade_palette) { $proj.facade_palette } else { $null }
    $palStyle = if ($null -ne $fp -and $null -ne $fp.PSObject.Properties['style_title'] -and -not [string]::IsNullOrWhiteSpace([string]$fp.style_title)) {
        [string]$fp.style_title
    } else {
        switch ($typology) {
            "villa"       { "CONTEMPORARY RESIDENTIAL VILLA PALETTE" }
            "residential" { "CONTEMPORARY RESIDENTIAL FACADE PALETTE" }
            "clinic"      { "HEALTHCARE ARCHITECTURAL FACADE PALETTE" }
            "office"      { "CONTEMPORARY CORPORATE FACADE PALETTE" }
            default       { "AL-MADINAH URBAN IDENTITY PALETTE" }
        }
    }
    $p1Lbl = if ($null -ne $fp -and $null -ne $fp.PSObject.Properties['primary_label']) { [string]$fp.primary_label } elseif ($typology -eq "villa") { "WARM LIMESTONE / TEXTURED STUCCO" } elseif ($typology -eq "mixed_use") { "WARM IVORY / SAND STUCCO" } else { "ARCHITECTURAL STUCCO / PRECAST" }
    $p1Pct = if ($null -ne $fp -and $null -ne $fp.PSObject.Properties['primary_pct'])   { [double]$fp.primary_pct } elseif ($typology -eq "mixed_use") { 82.0 } else { 76.0 }
    $a1Lbl = if ($null -ne $fp -and $null -ne $fp.PSObject.Properties['accent1_label']) { [string]$fp.accent1_label } elseif ($typology -eq "mixed_use") { "BASALT" } else { "STONE" }
    $a1Pct = if ($null -ne $fp -and $null -ne $fp.PSObject.Properties['accent1_pct'])   { [double]$fp.accent1_pct } elseif ($typology -eq "mixed_use") { 12.0 } else { 15.0 }
    $a2Lbl = if ($null -ne $fp -and $null -ne $fp.PSObject.Properties['accent2_label']) { [string]$fp.accent2_label } elseif ($hasRoshans -or $typology -eq "mixed_use") { "ROSH." } else { "GLAZING" }
    $a2Pct = if ($null -ne $fp -and $null -ne $fp.PSObject.Properties['accent2_pct'])   { [double]$fp.accent2_pct } else { [Math]::Max(4.0, 100.0 - $p1Pct - $a1Pct) }
    $palNotes = @(if ($null -ne $fp -and $null -ne $fp.PSObject.Properties['notes'] -and $null -ne $fp.notes) { $fp.notes })

    $sbN = 0.0; $sbS = 0.0; $sbE = 0.0; $sbW = 0.0
    if ($null -ne $proj -and $null -ne $proj.PSObject.Properties['setbacks'] -and $null -ne $proj.setbacks) {
        $sb = $proj.setbacks
        if ($null -ne $sb.PSObject.Properties['N']) { $sbN = [double]$sb.N }
        if ($null -ne $sb.PSObject.Properties['S']) { $sbS = [double]$sb.S }
        if ($null -ne $sb.PSObject.Properties['E']) { $sbE = [double]$sb.E }
        if ($null -ne $sb.PSObject.Properties['W']) { $sbW = [double]$sb.W }
    } elseif ($null -ne $cp -and $null -ne $cp.PSObject.Properties['setbacks'] -and $null -ne $cp.setbacks) {
        $sb = $cp.setbacks
        if ($null -ne $sb.PSObject.Properties['N']) { $sbN = [double]$sb.N }
        if ($null -ne $sb.PSObject.Properties['S']) { $sbS = [double]$sb.S }
        if ($null -ne $sb.PSObject.Properties['E']) { $sbE = [double]$sb.E }
        if ($null -ne $sb.PSObject.Properties['W']) { $sbW = [double]$sb.W }
    } else {
        if ($null -ne $proj -and $null -ne $proj.PSObject.Properties['front_setback_y']) { $sbS = [double]$proj.front_setback_y }
        if ($null -ne $proj -and $null -ne $proj.PSObject.Properties['front_setback_x']) { $sbW = [double]$proj.front_setback_x }
    }

    $streetsList = New-Object System.Collections.ArrayList
    if ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['streets'] -and $null -ne $siteObj.streets) {
        foreach ($st in @($siteObj.streets)) {
            if ($null -eq $st) { continue }
            $sd = if ($null -ne $st.PSObject.Properties['side']) { ([string]$st.side).ToUpper().Substring(0,1) } else { "S" }
            $sw = if ($null -ne $st.PSObject.Properties['width_m']) { [double]$st.width_m } else { 15.0 }
            $sn = if ($null -ne $st.PSObject.Properties['name'] -and -not [string]::IsNullOrWhiteSpace([string]$st.name)) { [string]$st.name } else { if ($typology -eq "villa") { "RESIDENTIAL STREET" } else { "COMMERCIAL STREET" } }
            $null = $streetsList.Add([PSCustomObject]@{ Side = $sd; Width = $sw; Name = $sn })
        }
    } else {
        $stSide = Get-SpecStreetSide -Spec $Spec
        $stW = if ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['street_width_m'] -and $null -ne $siteObj.street_width_m) { [double]$siteObj.street_width_m } else { 0.0 }
        if ($stW -gt 0.0) {
            $sn = if ($typology -eq "villa") { "RESIDENTIAL STREET" } else { "COMMERCIAL STREET" }
            $null = $streetsList.Add([PSCustomObject]@{ Side = $stSide; Width = $stW; Name = $sn })
        }
    }

    return [PSCustomObject]@{
        Typology         = $typology
        CodeName         = $codeName
        MaxGfCoveragePct = $maxGfPct
        MaxFfCoveragePct = $maxFfPct
        MaxEgressM       = $maxEgM
        ParkingRatioDesc = $pkRatioLabel
        ParkingDemand    = $pkDemandOverride
        FacadePalette    = [PSCustomObject]@{
            StyleTitle = $palStyle
            PrimaryLbl = $p1Lbl; PrimaryPct = $p1Pct
            Accent1Lbl = $a1Lbl; Accent1Pct = $a1Pct
            Accent2Lbl = $a2Lbl; Accent2Pct = $a2Pct
            Notes      = $palNotes
        }
        Setbacks         = [PSCustomObject]@{ N = $sbN; S = $sbS; E = $sbE; W = $sbW }
        Streets          = $streetsList.ToArray()
        IsCornerPlot     = ($streetsList.Count -ge 2)
        HasWarehouse     = $hasWarehouse
        HasRetail        = $hasRetail
        HasBedrooms      = $hasBedrooms
        HasTruck         = $hasTruck
        HasRoshans       = $hasRoshans
        HasElevator      = $hasElevator
        HasBasement      = $hasBasement
        HasPolygon       = ($null -ne $proj -and $null -ne $proj.PSObject.Properties['plot_polygon'] -and @($proj.plot_polygon).Count -ge 3)
    }
}

function Get-SpecGroundFloorId {
    param($Spec)
    if ($null -ne $Spec.project -and $null -ne $Spec.project.PSObject.Properties['ground_floor_id'] -and -not [string]::IsNullOrWhiteSpace([string]$Spec.project.ground_floor_id)) {
        return [string]$Spec.project.ground_floor_id
    }
    $fls = @($Spec.floors | Sort-Object { if ($null -ne $_.ffl_m) { [double]$_.ffl_m } else { 0.0 } })
    foreach ($f in $fls) {
        if ([string]$f.id -eq "GF") { return "GF" }
    }
    foreach ($f in $fls) {
        $isB = (($null -ne $f.PSObject.Properties['is_basement'] -and [bool]$f.is_basement) -or ($null -ne $f.PSObject.Properties['ffl_m'] -and [double]$f.ffl_m -lt -0.1))
        if (-not $isB) { return [string]$f.id }
    }
    if ($fls.Count -gt 0) { return [string]$fls[0].id }
    return "GF"
}

function Get-SpecBuiltAreaMetrics {
    param($Spec)
    $pb = $Spec.project.plot_bounds
    $plotArea = if ($null -ne $Spec.project.PSObject.Properties['plot_polygon'] -and @($Spec.project.plot_polygon).Count -ge 3) {
        Get-PolygonArea -Points @($Spec.project.plot_polygon)
    } elseif ($null -ne $pb) {
        ([double]$pb.x2 - [double]$pb.x1) * ([double]$pb.y2 - [double]$pb.y1)
    } else { 1.0 }
    if ($plotArea -le 0.0) { $plotArea = 1.0 }

    $profile = Get-SpecProfile -Spec $Spec
    $floors = @($Spec.floors | Sort-Object { if ($null -ne $_.ffl_m) { [double]$_.ffl_m } else { 0.0 } })
    $gfId = Get-SpecGroundFloorId -Spec $Spec

    $floorMetrics = New-Object System.Collections.ArrayList
    $gfBuilt = 0.0; $whBuilt = 0.0; $upperBuilt = 0.0; $baseBuilt = 0.0; $totBua = 0.0
    $catSocial = 0.0; $catPrivate = 0.0; $catService = 0.0; $catCore = 0.0

    foreach ($fl in $floors) {
        $builtRects = Get-SpecFloorBuiltRects -Floor $fl
        $fArea = Get-RectUnionArea -Rects $builtRects
        $typMult = if ($null -ne $fl.PSObject.Properties['typical_count'] -and [int]$fl.typical_count -gt 1) { [int]$fl.typical_count } else { 1 }
        $isBase = (($null -ne $fl.PSObject.Properties['is_basement'] -and [bool]$fl.is_basement) -or ($null -ne $fl.PSObject.Properties['ffl_m'] -and [double]$fl.ffl_m -lt -0.1))
        $netRoomArea = 0.0
        foreach ($rm in @($fl.rooms)) {
            $rA = 0.0
            foreach ($rr in @($rm.rects)) {
                $rA += ([double]$rr.x2 - [double]$rr.x1) * ([double]$rr.y2 - [double]$rr.y1)
            }
            $netRoomArea += $rA
            $rN2 = if ($null -ne $rm.PSObject.Properties['name']) { [string]$rm.name } else { "" }
            $rI2 = if ($null -ne $rm.PSObject.Properties['id'])   { [string]$rm.id }   else { "" }
            $rmNm = ($rN2 + " " + $rI2).ToUpper()
            $wA = $rA * $typMult
            if (($null -ne $rm.PSObject.Properties['is_outdoor'] -and [bool]$rm.is_outdoor) -or $rmNm -match "ROOF|TERRACE|OPEN") { continue }
            if ($rmNm -match "BEDROOM|MASTER|DRESSING|SUITE|JACUZZI|SLEEP") { $catPrivate += $wA }
            elseif ($rmNm -match "LIVING|RECEPTION|DINING|MAJLIS|MAJLES|CINEMA|LOUNGE|FAMILY|SALON|MEETING|EXAM|CLINIC") { $catSocial += $wA }
            elseif ($rmNm -match "KITCHEN|WC|W\.C|BATH|LAUNDRY|MAID|STORE|PANTRY|WASH|UTILITY|GUARD|GARAGE|PARKING") { $catService += $wA }
            else { $catCore += $wA }
        }
        $effArea = $fArea * $typMult
        $totBua += $effArea
        $isGf = ([string]$fl.id -eq $gfId)
        if ($isBase) {
            $baseBuilt += $effArea
        } elseif ($isGf) {
            $gfBuilt = $fArea
            $whEnvs = @($fl.allowed_envelope_rects | Where-Object { $null -ne $_ -and $null -ne $_.PSObject.Properties['id'] -and [string]$_.id -match "WAREHOUSE|WH" })
            $whRects = New-Object System.Collections.ArrayList
            if ($whEnvs.Count -gt 0) {
                foreach ($br in $builtRects) {
                    $bx = ([double]$br.x1 + [double]$br.x2) * 0.5; $by = ([double]$br.y1 + [double]$br.y2) * 0.5
                    foreach ($we in $whEnvs) {
                        if ($bx -ge ([double]$we.x1 - 0.1) -and $bx -le ([double]$we.x2 + 0.1) -and $by -ge ([double]$we.y1 - 0.1) -and $by -le ([double]$we.y2 + 0.1)) {
                            $null = $whRects.Add($br); break
                        }
                    }
                }
            } else {
                foreach ($rm in @($fl.rooms)) {
                    $rmNm = if ($null -ne $rm.PSObject.Properties['name']) { [string]$rm.name } else { "" }
                    $rmId = if ($null -ne $rm.PSObject.Properties['id'])   { [string]$rm.id }   else { "" }
                    if ($rmNm -match "WAREHOUSE|WH" -or $rmId -match "WAREHOUSE|WH") {
                        foreach ($rr in @($rm.rects)) { $null = $whRects.Add($rr) }
                    }
                }
            }
            $whBuilt = Get-RectUnionArea -Rects ($whRects.ToArray())
        } else {
            $upperBuilt += $effArea
        }
        $null = $floorMetrics.Add([PSCustomObject]@{
            FloorId      = [string]$fl.id
            IsGround     = $isGf
            IsBasement   = $isBase
            TypicalCount = $typMult
            BuiltArea    = [Math]::Round($fArea, 2)
            TotalBuilt   = [Math]::Round($effArea, 2)
            NetRoomArea  = [Math]::Round($netRoomArea, 2)
            CoveragePct  = [Math]::Round((100.0 * $fArea / $plotArea), 1)
        })
    }
    $gfFront = [Math]::Max(0.0, [Math]::Round(($gfBuilt - $whBuilt), 2))
    $gfFloorObj = @($floors | Where-Object { [string]$_.id -eq $gfId } | Select-Object -First 1)
    $gfRef = if ($gfFloorObj.Count -gt 0) { $gfFloorObj[0] } else { $floors[0] }
    $coreRects = New-Object System.Collections.ArrayList
    foreach ($rm in @($gfRef.rooms)) {
        $rmNm = if ($null -ne $rm.PSObject.Properties['name']) { [string]$rm.name } else { "" }
        $rmId = if ($null -ne $rm.PSObject.Properties['id'])   { [string]$rm.id }   else { "" }
        $rn = ($rmNm + " " + $rmId)
        if ($rn -match "LOBBY|STAIR|ELEV|LIFT|PASSAGE|CORE|CORRIDOR|PUMP|ELECTRICAL") {
            foreach ($rr in @($rm.rects)) { if ($null -ne $rr) { $null = $coreRects.Add($rr) } }
        }
    }
    if ($null -ne $gfRef.PSObject.Properties['stairs'] -and $null -ne $gfRef.stairs) {
        foreach ($st in @($gfRef.stairs)) { if ($null -ne $st -and $null -ne $st.PSObject.Properties['enclosure_clear'] -and $null -ne $st.enclosure_clear) { $null = $coreRects.Add($st.enclosure_clear) } }
    }
    if ($null -ne $gfRef.PSObject.Properties['elevator'] -and $null -ne $gfRef.elevator -and $null -ne $gfRef.elevator.cab) { $null = $coreRects.Add($gfRef.elevator.cab) }
    $gfCoreArea = [Math]::Min($gfFront, (Get-RectUnionArea -Rects ($coreRects.ToArray())))
    $gfRetailArea = [Math]::Max(0.0, [Math]::Round(($gfFront - $gfCoreArea), 2))
    $openSite = [Math]::Max(0.0, [Math]::Round(($plotArea - $gfBuilt), 2))
    $ffFirst = @($floorMetrics | Where-Object { -not $_.IsGround -and -not $_.IsBasement } | Select-Object -First 1)
    $ffArea  = if ($ffFirst.Count -gt 0) { [double]$ffFirst[0].BuiltArea } else { 0.0 }

    $progSlices = New-Object System.Collections.ArrayList
    if ($profile.Typology -eq "mixed_use" -or $whBuilt -gt 0.5) {
        if ($whBuilt -gt 0.5)      { $null = $progSlices.Add([PSCustomObject]@{ Name = "REAR WAREHOUSE (GF)";     Val = [Math]::Round($whBuilt, 2);      Lay = "A-GRAPH-ORG" }) }
        if ($upperBuilt -gt 0.5)   { $null = $progSlices.Add([PSCustomObject]@{ Name = "UPPER FLOOR OFFICE HQ";   Val = [Math]::Round($upperBuilt, 2);   Lay = "A-GRAPH-GRN" }) }
        if ($gfRetailArea -gt 0.5) { $null = $progSlices.Add([PSCustomObject]@{ Name = "COMMERCIAL SHOPS (GF)";   Val = [Math]::Round($gfRetailArea, 2); Lay = "A-GRAPH-BLU" }) }
        if ($gfCoreArea -gt 0.5)   { $null = $progSlices.Add([PSCustomObject]@{ Name = "CORE, LOBBY & MEP ROOMS"; Val = [Math]::Round($gfCoreArea, 2);   Lay = "A-GRAPH-PUR" }) }
    } else {
        $netSum = $catSocial + $catPrivate + $catService + $catCore
        if ($netSum -gt 1.0) {
            $scale = $totBua / $netSum
            $vPriv = [Math]::Round($catPrivate * $scale, 2)
            $vSoc  = [Math]::Round($catSocial  * $scale, 2)
            $vSvc  = [Math]::Round($catService * $scale, 2)
            $vCor  = [Math]::Max(0.0, [Math]::Round($totBua - $vPriv - $vSoc - $vSvc, 2))
            if ($profile.Typology -eq "villa" -or $profile.Typology -eq "residential") {
                if ($vPriv -gt 0.5) { $null = $progSlices.Add([PSCustomObject]@{ Name = "BEDROOMS & PRIVATE SUITES";   Val = $vPriv; Lay = "A-GRAPH-GRN" }) }
                if ($vSoc  -gt 0.5) { $null = $progSlices.Add([PSCustomObject]@{ Name = "LIVING, RECEPTION & DINING";  Val = $vSoc;  Lay = "A-GRAPH-BLU" }) }
                if ($vSvc  -gt 0.5) { $null = $progSlices.Add([PSCustomObject]@{ Name = "KITCHEN, BATHS & SERVICES";   Val = $vSvc;  Lay = "A-GRAPH-ORG" }) }
                if ($vCor  -gt 0.5) { $null = $progSlices.Add([PSCustomObject]@{ Name = "STAIRS, HALLS & CIRCULATION"; Val = $vCor;  Lay = "A-GRAPH-PUR" }) }
            } else {
                if ($vSoc  -gt 0.5) { $null = $progSlices.Add([PSCustomObject]@{ Name = "PRIMARY FUNCTIONAL SPACES"; Val = $vSoc;  Lay = "A-GRAPH-BLU" }) }
                if ($vPriv -gt 0.5) { $null = $progSlices.Add([PSCustomObject]@{ Name = "OFFICES / PRIVATE ROOMS";   Val = $vPriv; Lay = "A-GRAPH-GRN" }) }
                if ($vSvc  -gt 0.5) { $null = $progSlices.Add([PSCustomObject]@{ Name = "WET ZONES & SUPPORT";       Val = $vSvc;  Lay = "A-GRAPH-ORG" }) }
                if ($vCor  -gt 0.5) { $null = $progSlices.Add([PSCustomObject]@{ Name = "CIRCULATION & CORE";        Val = $vCor;  Lay = "A-GRAPH-PUR" }) }
            }
        } else {
            if ($gfBuilt -gt 0.5)    { $null = $progSlices.Add([PSCustomObject]@{ Name = "GROUND FLOOR BUA"; Val = [Math]::Round($gfBuilt, 2);    Lay = "A-GRAPH-BLU" }) }
            if ($upperBuilt -gt 0.5) { $null = $progSlices.Add([PSCustomObject]@{ Name = "UPPER FLOORS BUA"; Val = [Math]::Round($upperBuilt, 2); Lay = "A-GRAPH-GRN" }) }
        }
    }

    return [PSCustomObject]@{
        PlotArea       = [Math]::Round($plotArea, 2)
        BasementArea   = [Math]::Round($baseBuilt, 2)
        GfBuiltArea    = [Math]::Round($gfBuilt, 2)
        GfFrontArea    = $gfFront
        GfRetailArea   = $gfRetailArea
        GfCoreArea     = [Math]::Round($gfCoreArea, 2)
        WarehouseArea  = [Math]::Round($whBuilt, 2)
        FfBuiltArea    = [Math]::Round($ffArea, 2)
        UpperTotalArea = [Math]::Round($upperBuilt, 2)
        TotalBua       = [Math]::Round($totBua, 2)
        OpenSiteArea   = $openSite
        GfCoveragePct  = [Math]::Round((100.0 * $gfBuilt / $plotArea), 1)
        FfCoveragePct  = [Math]::Round((100.0 * $ffArea / $plotArea), 1)
        OpenSitePct    = [Math]::Round((100.0 * $openSite / $plotArea), 1)
        Far            = [Math]::Round(($totBua / $plotArea), 2)
        Floors         = $floorMetrics.ToArray()
        ProgramSlices  = $progSlices.ToArray()
    }
}

function Get-PointToSegmentDist {
    param([double]$px, [double]$py, [double]$x1, [double]$y1, [double]$x2, [double]$y2)
    $dx = $x2 - $x1; $dy = $y2 - $y1
    $lenSq = $dx * $dx + $dy * $dy
    if ($lenSq -lt 1e-9) { return [Math]::Sqrt([Math]::Pow($px - $x1, 2) + [Math]::Pow($py - $y1, 2)) }
    $t = [Math]::Max(0.0, [Math]::Min(1.0, (($px - $x1) * $dx + ($py - $y1) * $dy) / $lenSq))
    $projX = $x1 + $t * $dx; $projY = $y1 + $t * $dy
    return [Math]::Sqrt([Math]::Pow($px - $projX, 2) + [Math]::Pow($py - $projY, 2))
}

function Get-DoorSwingRect {
    param($Door)
    if ($null -eq $Door) { return $null }
    $tp = ([string]$Door.type).ToLower()
    if ($tp -eq "portal" -or $tp -eq "sliding" -or $tp -eq "gate") { return $null }
    $x1 = [double]$Door.x1; $y1 = [double]$Door.y1; $x2 = [double]$Door.x2; $y2 = [double]$Door.y2
    $ori = [string]$Door.orientation
    $sw  = if ($null -ne $Door.PSObject.Properties['swing']) { [string]$Door.swing } else { "" }
    $leaf = if ($ori -eq "H") { $x2 - $x1 } else { $y2 - $y1 }
    if ($tp -eq "double") { $leaf = $leaf * 0.5 }
    if ($ori -eq "H") {
        if ($sw -eq "UP") { return [PSCustomObject]@{ x1 = $x1; y1 = $y2; x2 = $x2; y2 = ($y2 + $leaf) } }
        else              { return [PSCustomObject]@{ x1 = $x1; y1 = ($y1 - $leaf); x2 = $x2; y2 = $y1 } }
    } else {
        if ($sw -eq "RIGHT") { return [PSCustomObject]@{ x1 = $x2; y1 = $y1; x2 = ($x2 + $leaf); y2 = $y2 } }
        else                 { return [PSCustomObject]@{ x1 = ($x1 - $leaf); y1 = $y1; x2 = $x1; y2 = $y2 } }
    }
}

function Find-ClearRoomLabelPos {
    param(
        [double]$rx1, [double]$ry1, [double]$rx2, [double]$ry2,
        [double]$ox, [double]$oy,
        $Floor,
        $PlacedBadges,
        $PlacedLabels,
        [double]$EstW = 1.6, [double]$EstH = 0.75
    )
    $rw = $rx2 - $rx1; $rh = $ry2 - $ry1
    $mx = ($rx1 + $rx2) * 0.5; $my = ($ry1 + $ry2) * 0.5
    $cands = @(
        @($mx, $my),
        @($mx, ($ry1 + $rh * 0.36)),
        @($mx, ($ry1 + $rh * 0.64)),
        @(($rx1 + $rw * 0.35), $my),
        @(($rx1 + $rw * 0.65), $my),
        @(($rx1 + $rw * 0.35), ($ry1 + $rh * 0.36)),
        @(($rx1 + $rw * 0.65), ($ry1 + $rh * 0.36)),
        @(($rx1 + $rw * 0.35), ($ry1 + $rh * 0.64)),
        @(($rx1 + $rw * 0.65), ($ry1 + $rh * 0.64)),
        @($mx, ($ry1 + $rh * 0.25)),
        @($mx, ($ry1 + $rh * 0.75)),
        @(($rx1 + $rw * 0.26), $my),
        @(($rx1 + $rw * 0.74), $my)
    )
    $swings = New-Object System.Collections.ArrayList
    foreach ($d in @($Floor.doors)) {
        $sr = Get-DoorSwingRect -Door $d
        if ($null -ne $sr) { $null = $swings.Add($sr) }
    }

    $effEstH = if ($script:ArchLang -eq "bilingual") { [Math]::Max($EstH, 1.45) } else { $EstH }
    $hw = [Math]::Min($rw * 0.38, $EstW * 0.5)
    $hh = [Math]::Min($rh * 0.35, $effEstH * 0.5)
    $bestX = $mx; $bestY = $my; $bestScore = [double]::PositiveInfinity
    $idx = 0
    foreach ($cd in $cands) {
        $cx = [double]$cd[0]; $cy = [double]$cd[1]
        $pen = $idx * 0.04
        $idx++
        $bx1 = $cx - $hw; $bx2 = $cx + $hw; $by1 = $cy - $hh; $by2 = $cy + $hh

        if ($null -ne $Floor.PSObject.Properties['fixtures'] -and $null -ne $Floor.fixtures) {
            foreach ($fx in @($Floor.fixtures)) {
                if ($null -eq $fx -or $null -eq $fx.body_rect) { continue }
                $fb = $fx.body_rect
                if ($bx1 -lt ([double]$fb.x2 + 0.15) -and $bx2 -gt ([double]$fb.x1 - 0.15) -and $by1 -lt ([double]$fb.y2 + 0.15) -and $by2 -gt ([double]$fb.y1 - 0.15)) { $pen += 8.0 }
            }
        }
        if ($null -ne $Floor.PSObject.Properties['shafts'] -and $null -ne $Floor.shafts) {
            foreach ($sh in @($Floor.shafts)) {
                if ($null -eq $sh) { continue }
                if ($bx1 -lt ([double]$sh.x2 + 0.15) -and $bx2 -gt ([double]$sh.x1 - 0.15) -and $by1 -lt ([double]$sh.y2 + 0.15) -and $by2 -gt ([double]$sh.y1 - 0.15)) { $pen += 9.0 }
            }
        }
        if ($null -ne $Floor.PSObject.Properties['ada_circles'] -and $null -ne $Floor.ada_circles) {
            foreach ($ac in @($Floor.ada_circles)) {
                if ($null -eq $ac) { continue }
                $acR = if ($null -ne $ac.PSObject.Properties['radius_m']) { [double]$ac.radius_m } else { 0.75 }
                if ($bx1 -lt ([double]$ac.cx + $acR + 0.22) -and $bx2 -gt ([double]$ac.cx - $acR - 0.22) -and $by1 -lt ([double]$ac.cy + $acR + 0.22) -and $by2 -gt ([double]$ac.cy - $acR - 0.22)) { $pen += 8.5 }
            }
        }
        foreach ($sr in $swings) {
            if ($bx1 -lt $sr.x2 -and $bx2 -gt $sr.x1 -and $by1 -lt $sr.y2 -and $by2 -gt $sr.y1) { $pen += 4.5 }
        }
        if ($null -ne $Floor.PSObject.Properties['egress_paths'] -and $null -ne $Floor.egress_paths) {
            foreach ($ep in @($Floor.egress_paths)) {
                if ($null -eq $ep -or $null -eq $ep.points -or @($ep.points).Count -lt 2) { continue }
                $pts = @($ep.points)
                for ($k = 0; $k -lt ($pts.Count - 1); $k++) {
                    $dist = Get-PointToSegmentDist $cx $cy ([double]$pts[$k][0]) ([double]$pts[$k][1]) ([double]$pts[$k+1][0]) ([double]$pts[$k+1][1])
                    if ($dist -lt 0.55) { $pen += 3.5 }
                }
            }
        }
        foreach ($pbItem in @($PlacedBadges)) {
            $bdx = ($ox + $cx) - [double]$pbItem.x; $bdy = ($oy + $cy) - [double]$pbItem.y
            if ([Math]::Sqrt($bdx * $bdx + $bdy * $bdy) -lt ($hw + [double]$pbItem.r + 0.35)) { $pen += 14.0 }
        }
        foreach ($pl in @($PlacedLabels)) {
            if ($bx1 -lt $pl.x2 -and $bx2 -gt $pl.x1 -and $by1 -lt $pl.y2 -and $by2 -gt $pl.y1) { $pen += 10.0 }
        }
        if ($pen -lt $bestScore) { $bestScore = $pen; $bestX = $cx; $bestY = $cy }
        if ($pen -lt 0.05) { break }
    }
    if ($null -ne $PlacedLabels) {
        $null = $PlacedLabels.Add([PSCustomObject]@{ x1 = ($bestX - $hw); y1 = ($bestY - $hh); x2 = ($bestX + $hw); y2 = ($bestY + $hh) })
    }
    return [PSCustomObject]@{ x = $bestX; y = $bestY; score = $bestScore }
}

function Get-SpecSectionSpans {
    param($Floor, [double]$CutCoord, [string]$CutAxis = "X")
    # Returns merged [start, end] spans where TRUE built rooms/walls intersect the section cut line!
    # Prevents drawing cut floor slabs across open maneuvering courtyards or setbacks!
    $builtRects = Get-SpecFloorBuiltRects -Floor $Floor
    $rawSpans = New-Object System.Collections.ArrayList
    foreach ($r in $builtRects) {
        if ($CutAxis -eq "X") {
            if ([double]$r.x1 -le ($CutCoord + 0.05) -and [double]$r.x2 -ge ($CutCoord - 0.05)) {
                $null = $rawSpans.Add([PSCustomObject]@{ a = [Math]::Min([double]$r.y1, [double]$r.y2); b = [Math]::Max([double]$r.y1, [double]$r.y2) })
            }
        } else {
            if ([double]$r.y1 -le ($CutCoord + 0.05) -and [double]$r.y2 -ge ($CutCoord - 0.05)) {
                $null = $rawSpans.Add([PSCustomObject]@{ a = [Math]::Min([double]$r.x1, [double]$r.x2); b = [Math]::Max([double]$r.x1, [double]$r.x2) })
            }
        }
    }
    if ($rawSpans.Count -eq 0) { return @() }
    $sorted = @($rawSpans | Sort-Object a, b)
    $merged = New-Object System.Collections.ArrayList
    $curA = [double]$sorted[0].a; $curB = [double]$sorted[0].b
    for ($i = 1; $i -lt $sorted.Count; $i++) {
        if ([double]$sorted[$i].a -le ($curB + 0.35)) {
            if ([double]$sorted[$i].b -gt $curB) { $curB = [double]$sorted[$i].b }
        } else {
            $null = $merged.Add([PSCustomObject]@{ a = $curA; b = $curB })
            $curA = [double]$sorted[$i].a; $curB = [double]$sorted[$i].b
        }
    }
    $null = $merged.Add([PSCustomObject]@{ a = $curA; b = $curB })
    # Filter out standalone thin yard/parapet wall slices (< 0.45m) so open terraces/courtyards never draw solid upper slabs
    $filtered = @($merged | Where-Object { ($_.b - $_.a) -ge 0.45 })
    if ($filtered.Count -gt 0) { return $filtered }
    return $merged.ToArray()
}

function Get-TankRect {
    param($Tank)
    # Normalizes tank geometry across { rect: {x1,y1,x2,y2} }, { x1,y1,x2,y2 }, or { cx,cy,w,d }
    if ($null -eq $Tank) { return $null }
    if ($null -ne $Tank.PSObject.Properties['rect'] -and $null -ne $Tank.rect) {
        $r = $Tank.rect
        return [PSCustomObject]@{ x1 = [double]$r.x1; y1 = [double]$r.y1; x2 = [double]$r.x2; y2 = [double]$r.y2 }
    }
    if ($null -ne $Tank.PSObject.Properties['x1'] -and $null -ne $Tank.PSObject.Properties['x2']) {
        return [PSCustomObject]@{ x1 = [double]$Tank.x1; y1 = [double]$Tank.y1; x2 = [double]$Tank.x2; y2 = [double]$Tank.y2 }
    }
    if ($null -ne $Tank.PSObject.Properties['cx'] -and $null -ne $Tank.PSObject.Properties['w']) {
        $hw = [double]$Tank.w * 0.5; $hd = [double]$Tank.d * 0.5
        return [PSCustomObject]@{ x1 = ([double]$Tank.cx - $hw); y1 = ([double]$Tank.cy - $hd); x2 = ([double]$Tank.cx + $hw); y2 = ([double]$Tank.cy + $hd) }
    }
    return $null
}

function Get-SpecStreetSide {
    param($Spec)
    # Detects main street side ("S", "N", "W", "E") from project.main_street_side, _site.neighbors, or setbacks
    if ($null -ne $Spec.project -and $null -ne $Spec.project.PSObject.Properties['main_street_side'] -and -not [string]::IsNullOrWhiteSpace([string]$Spec.project.main_street_side)) {
        return ([string]$Spec.project.main_street_side).ToUpper().Substring(0, 1)
    }
    $siteObj = if ($null -ne $Spec.PSObject.Properties['site']) { $Spec.site } elseif ($null -ne $Spec.PSObject.Properties['_site']) { $Spec._site } else { $null }
    if ($null -ne $siteObj -and $null -ne $siteObj.PSObject.Properties['neighbors'] -and $null -ne $siteObj.neighbors) {
        $nKeys = @($siteObj.neighbors.PSObject.Properties.Name | ForEach-Object { $_.ToUpper().Substring(0, 1) })
        foreach ($cand in @("S", "W", "E", "N")) {
            if ($nKeys -notcontains $cand) { return $cand }
        }
    }
    if ($null -ne $Spec.project -and $null -ne $Spec.project.PSObject.Properties['front_setback_x'] -and [double]$Spec.project.front_setback_x -gt 0.1) {
        return "W"
    }
    return "S"
}

function Add-NorthArrow {
    param($MS, [double]$cx, [double]$cy, [double]$Radius = 0.85, [double]$AzimuthDeg = 0.0)
    # AzimuthDeg = 0 -> North points straight UP (+Y, 90 deg math); positive clockwise from +Y
    $angRad = (90.0 - $AzimuthDeg) * [Math]::PI / 180.0
    $perpRad = $angRad + [Math]::PI / 2.0
    Add-Circle $MS $cx $cy $Radius "A-TITLE" | Out-Null
    Add-Circle $MS $cx $cy ($Radius * 0.84) "A-TITLE-SUB" | Out-Null
    $tipX = $cx + ($Radius * 1.12) * [Math]::Cos($angRad); $tipY = $cy + ($Radius * 1.12) * [Math]::Sin($angRad)
    $tailX = $cx - ($Radius * 0.84) * [Math]::Cos($angRad); $tailY = $cy - ($Radius * 0.84) * [Math]::Sin($angRad)
    $sLX = $cx + ($Radius * 0.34) * [Math]::Cos($perpRad); $sLY = $cy + ($Radius * 0.34) * [Math]::Sin($perpRad)
    $sRX = $cx - ($Radius * 0.34) * [Math]::Cos($perpRad); $sRY = $cy - ($Radius * 0.34) * [Math]::Sin($perpRad)
    Add-Poly $MS @($tipX, $tipY, $sLX, $sLY, $cx, $cy) "A-TITLE" $true 0.05 | Out-Null
    Add-Poly $MS @($tipX, $tipY, $sRX, $sRY, $cx, $cy) "A-TITLE" $true 0.02 | Out-Null
    Add-Line $MS $tailX $tailY $tipX $tipY "A-TITLE" | Out-Null
    Add-Label $MS ($cx + ($Radius * 1.48) * [Math]::Cos($angRad)) ($cy + ($Radius * 1.48) * [Math]::Sin($angRad)) "N" ($Radius * 0.42) ($Radius * 1.2) "A-SITE-BNDY" "ARCH_BOLD" 5 | Out-Null
}

function Add-SectionCutLine {
    param($MS, [double]$x1, [double]$y1, [double]$x2, [double]$y2, [string]$Tag = "A", [double]$LookDir = 1.0)
    # Draws standard architectural section cut line (dashed heavy line + end circles + look-direction arrows)
    Add-Line $MS $x1 $y1 $x2 $y2 "A-SITE-BNDY" 1.2 | Out-Null
    $dx = $x2 - $x1; $dy = $y2 - $y1
    $len = [Math]::Sqrt($dx * $dx + $dy * $dy)
    if ($len -lt 0.1) { return }
    # Perpendicular unit vector for look direction
    $px = (-$dy / $len) * $LookDir; $py = ($dx / $len) * $LookDir
    foreach ($pt in @(@($x1, $y1), @($x2, $y2))) {
        $bx = [double]$pt[0]; $by = [double]$pt[1]
        Add-Circle $MS $bx $by 0.45 "A-SITE-BNDY" | Out-Null
        Add-Label  $MS $bx $by $Tag 0.32 1.0 "A-SITE-BNDY" "ARCH_BOLD" 5 | Out-Null
        # Look arrow perpendicular to cut line
        $ax = $bx + $px * 0.95; $ay = $by + $py * 0.95
        Add-Line $MS ($bx + $px * 0.45) ($by + $py * 0.45) $ax $ay "A-SITE-BNDY" | Out-Null
    }
}


