# ==============================================================================
# event_log.ps1 — Data-Driven Build Event Logger (schema: build-events/1)
# Pure Windows PowerShell 5.1 | Zero External Dependencies | Crash-Safe
# Records every real Gate 0 check, clash, fix, and AutoCAD entity at the exact
# moment it executes — powering automated data-driven replay videos & audits.
# ==============================================================================

$script:ArchEvState = @{
    Active     = $false
    Path       = ""
    Run        = ""
    Proposal   = ""
    Seq        = 0
    StartUtc   = $null
    Phase      = ""
    PhaseStart = $null
    PhaseCount = 0
    PhaseFails = 0
    TotalCount = 0
    TotalFails = 0
    Buffer     = $null
}

function ConvertTo-ArchJsonLine {
    param([hashtable]$Obj)
    # Remove null values cleanly for compact JSONL lines
    $clean = [ordered]@{}
    foreach ($k in $Obj.Keys) {
        if ($null -ne $Obj[$k]) { $clean[$k] = $Obj[$k] }
    }
    return ($clean | ConvertTo-Json -Depth 8 -Compress)
}

function Append-ArchEvRaw {
    param([hashtable]$Payload)
    if (-not $script:ArchEvState.Active) { return }
    try {
        $script:ArchEvState.Seq++
        $now = [DateTime]::UtcNow
        $tRel = if ($script:ArchEvState.StartUtc) { [Math]::Round(($now - $script:ArchEvState.StartUtc).TotalSeconds, 4) } else { 0.0 }
        $rec = [ordered]@{
            seq   = $script:ArchEvState.Seq
            t     = $now.ToString("yyyy-MM-ddTHH:mm:ss.fffZ")
            t_rel = $tRel
            run   = $script:ArchEvState.Run
        }
        if (-not [string]::IsNullOrWhiteSpace($script:ArchEvState.Proposal)) {
            $rec["proposal"] = $script:ArchEvState.Proposal
        }
        foreach ($k in $Payload.Keys) {
            if ($null -ne $Payload[$k]) { $rec[$k] = $Payload[$k] }
        }
        $line = $rec | ConvertTo-Json -Depth 8 -Compress
        if ($null -ne $script:ArchEvState.Buffer) {
            $null = $script:ArchEvState.Buffer.Add($line)
        } else {
            [System.IO.File]::AppendAllText($script:ArchEvState.Path, ($line + "`n"), (New-Object System.Text.UTF8Encoding($false)))
        }
    } catch {
        # Event logger MUST NEVER break CAD drafting or Gate 0 execution
    }
}

function Flush-ArchEventLog {
    if (-not $script:ArchEvState.Active) { return }
    try {
        if ($null -ne $script:ArchEvState.Buffer -and $script:ArchEvState.Buffer.Count -gt 0) {
            $chunk = ($script:ArchEvState.Buffer -join "`n") + "`n"
            [System.IO.File]::AppendAllText($script:ArchEvState.Path, $chunk, (New-Object System.Text.UTF8Encoding($false)))
            $script:ArchEvState.Buffer.Clear()
        }
    } catch {}
}

function Start-ArchEventLog {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,
        [string]$Run = "arch-cad-studio-run",
        [string]$Proposal = "",
        [string]$SpecPath = "",
        [string]$TargetDwg = "",
        [string]$CadVersion = "Autodesk AutoCAD",
        [switch]$Append
    )
    try {
        $dir = Split-Path -Parent $Path
        if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }

        $startSeq = 0
        $startUtc = [DateTime]::UtcNow
        if ($Append -and (Test-Path $Path)) {
            $existing = Get-Content -Path $Path -Encoding UTF8 -ErrorAction SilentlyContinue
            if ($existing) {
                $startSeq = $existing.Count
                try {
                    $first = $existing[0] | ConvertFrom-Json
                    if ($first.t) { $startUtc = [DateTime]::Parse($first.t).ToUniversalTime() }
                } catch {}
            }
        } else {
            if (Test-Path $Path) { Remove-Item -Path $Path -Force }
        }

        $script:ArchEvState.Active     = $true
        $script:ArchEvState.Path       = $Path
        $script:ArchEvState.Run        = $Run
        $script:ArchEvState.Proposal   = $Proposal
        $script:ArchEvState.Seq        = $startSeq
        $script:ArchEvState.StartUtc   = $startUtc
        $script:ArchEvState.Phase      = ""
        $script:ArchEvState.PhaseStart = $null
        $script:ArchEvState.PhaseCount = 0
        $script:ArchEvState.PhaseFails = 0
        $script:ArchEvState.TotalCount = 0
        $script:ArchEvState.TotalFails = 0
        $script:ArchEvState.Buffer     = New-Object System.Collections.ArrayList

        if (-not $Append -or $startSeq -eq 0) {
            Append-ArchEvRaw @{
                action  = "run_start"
                schema  = "build-events/1"
                units   = "m"
                spec    = if ($SpecPath) { Split-Path -Leaf $SpecPath } else { "" }
                target  = if ($TargetDwg) { Split-Path -Leaf $TargetDwg } else { "" }
                cad     = $CadVersion
            }
            Flush-ArchEventLog
        }
    } catch {}
}

function Enter-ArchPhase {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Phase,
        [string]$Actor = "AUTOCAD",
        [string]$Level = ""
    )
    if (-not $script:ArchEvState.Active) { return }
    $script:ArchEvState.Phase      = $Phase
    $script:ArchEvState.PhaseStart = [DateTime]::UtcNow
    $script:ArchEvState.PhaseCount = 0
    $script:ArchEvState.PhaseFails = 0
    Append-ArchEvRaw @{
        action = "phase_start"
        phase  = $Phase
        actor  = $Actor
        level  = if ($Level) { $Level } else { $null }
    }
}

function Exit-ArchPhase {
    param(
        [string]$Status = "Committed",
        [string]$Note = ""
    )
    if (-not $script:ArchEvState.Active) { return }
    $secs = if ($script:ArchEvState.PhaseStart) {
        [Math]::Round(([DateTime]::UtcNow - $script:ArchEvState.PhaseStart).TotalSeconds, 4)
    } else { 0.0 }
    Append-ArchEvRaw @{
        action  = "phase_end"
        phase   = $script:ArchEvState.Phase
        status  = $Status
        created = $script:ArchEvState.PhaseCount
        failed  = $script:ArchEvState.PhaseFails
        seconds = $secs
        note    = if ($Note) { $Note } else { $null }
    }
    Flush-ArchEventLog
}

function New-ArchGeomLine {
    param([double]$x1, [double]$y1, [double]$x2, [double]$y2, [double]$t = 0.0)
    $g = [ordered]@{ type = "line"; p0 = @([Math]::Round($x1, 4), [Math]::Round($y1, 4)); p1 = @([Math]::Round($x2, 4), [Math]::Round($y2, 4)) }
    if ($t -gt 0) { $g["t"] = [Math]::Round($t, 4) }
    return $g
}

function New-ArchGeomRect {
    param([double]$x1, [double]$y1, [double]$x2, [double]$y2)
    $lx = [Math]::Min($x1, $x2); $rx = [Math]::Max($x1, $x2)
    $by = [Math]::Min($y1, $y2); $ty = [Math]::Max($y1, $y2)
    return [ordered]@{
        type = "rect"
        x1   = [Math]::Round($lx, 4); y1 = [Math]::Round($by, 4)
        x2   = [Math]::Round($rx, 4); y2 = [Math]::Round($ty, 4)
    }
}

function New-ArchGeomCircle {
    param([double]$cx, [double]$cy, [double]$r)
    return [ordered]@{
        type = "circle"
        c    = @([Math]::Round($cx, 4), [Math]::Round($cy, 4))
        r    = [Math]::Round($r, 4)
    }
}

function New-ArchGeomArc {
    param([double]$cx, [double]$cy, [double]$r, [double]$a0Deg, [double]$a1Deg)
    return [ordered]@{
        type = "arc"
        c    = @([Math]::Round($cx, 4), [Math]::Round($cy, 4))
        r    = [Math]::Round($r, 4)
        a0   = [Math]::Round($a0Deg, 2)
        a1   = [Math]::Round($a1Deg, 2)
    }
}

function New-ArchGeomPath {
    param($Points)
    $pts = @()
    foreach ($pt in $Points) {
        $pts += ,@([Math]::Round([double]$pt[0], 4), [Math]::Round([double]$pt[1], 4))
    }
    return [ordered]@{ type = "path"; pts = $pts }
}

function New-ArchGeomPoint {
    param([double]$x, [double]$y, [double]$w = 0.0, [double]$d = 0.0)
    $g = [ordered]@{ type = "point"; p = @([Math]::Round($x, 4), [Math]::Round($y, 4)) }
    if ($w -gt 0) { $g["w"] = [Math]::Round($w, 4) }
    if ($d -gt 0) { $g["d"] = [Math]::Round($d, 4) }
    return $g
}

function Log-ArchEntity {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Kind,
        [string]$Actor = "AUTOCAD",
        [string]$Level = "GF",
        [string]$Id = "",
        [string]$Name = "",
        [string]$Layer = "",
        $Geom = $null,
        [double[]]$BBox = $null,
        $ComObj = $null,
        [hashtable]$Meta = $null
    )
    if (-not $script:ArchEvState.Active) { return }
    $handle = $null
    if ($null -ne $ComObj) {
        try { $handle = [string]$ComObj.Handle } catch {}
    }
    $script:ArchEvState.PhaseCount++
    $script:ArchEvState.TotalCount++
    $payload = @{
        action = "created"
        phase  = $script:ArchEvState.Phase
        actor  = $Actor
        kind   = $Kind
        level  = $Level
        id     = if ($Id) { $Id } else { $null }
        name   = if ($Name) { $Name } else { $null }
        layer  = if ($Layer) { $Layer } else { $null }
        handle = $handle
        geom   = $Geom
        bbox   = $BBox
        alive  = $true
    }
    if ($null -ne $Meta) {
        foreach ($mk in $Meta.Keys) { $payload[$mk] = $Meta[$mk] }
    }
    Append-ArchEvRaw $payload
}

function Log-ArchCheck {
    param(
        [Parameter(Mandatory = $true)]
        [string]$CheckId,
        [ValidateSet("pass","fail","warn","fix")]
        [string]$Result = "pass",
        [string]$Actor = "CLASH-QA",
        [string]$Level = "ALL",
        [string]$Entities = "",
        [string]$Message = "",
        $Geom = $null
    )
    if (-not $script:ArchEvState.Active) { return }
    $actionMap = @{
        "pass" = "check_pass"
        "fail" = "check_fail"
        "warn" = "check_warn"
        "fix"  = "check_fix"
    }
    if ($Result -eq "fail") {
        $script:ArchEvState.PhaseFails++
        $script:ArchEvState.TotalFails++
    }
    Append-ArchEvRaw @{
        action   = $actionMap[$Result]
        phase    = $script:ArchEvState.Phase
        actor    = $Actor
        kind     = "check"
        level    = $Level
        check_id = $CheckId
        entities = if ($Entities) { $Entities } else { $null }
        message  = $Message
        geom     = $Geom
    }
}

function Log-ArchMessage {
    param(
        [string]$From = "PLANNER",
        [string]$To = "ALL",
        [string]$Text = "",
        [string]$Tag = "",
        [string]$Level = ""
    )
    if (-not $script:ArchEvState.Active) { return }
    Append-ArchEvRaw @{
        action = "note"
        phase  = $script:ArchEvState.Phase
        actor  = $From
        to     = $To
        kind   = "chat"
        level  = if ($Level) { $Level } else { $null }
        tag    = if ($Tag) { $Tag } else { $null }
        text   = $Text
    }
}

function Close-ArchEventLog {
    param(
        [string]$SavedDwg = "",
        [string]$Status = "PASS",
        [hashtable]$Summary = $null
    )
    if (-not $script:ArchEvState.Active) { return }
    Flush-ArchEventLog
    $payload = @{
        action       = "run_end"
        status       = $Status
        total_events = $script:ArchEvState.Seq + 1
        created      = $script:ArchEvState.TotalCount
        failed       = $script:ArchEvState.TotalFails
        saved        = if ($SavedDwg) { Split-Path -Leaf $SavedDwg } else { $null }
    }
    if ($null -ne $Summary) {
        foreach ($sk in $Summary.Keys) { $payload[$sk] = $Summary[$sk] }
    }
    Append-ArchEvRaw $payload
    Flush-ArchEventLog
    $script:ArchEvState.Active = $false
}
