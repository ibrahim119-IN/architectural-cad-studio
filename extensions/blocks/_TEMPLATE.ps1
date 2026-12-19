# ==============================================================================
# _TEMPLATE.ps1 — Custom AutoCAD COM Primitive / Block Extension Template
# ==============================================================================
# HOW TO ACTIVATE:
#   1. Copy this file to extensions/blocks/<your_pack_name>.ps1 (DO NOT start
#      the filename with an underscore `_` — files starting with `_` are skipped!).
#   2. Implement Windows PowerShell 5.1 compatible drawing functions using
#      existing helpers from cad_helpers.ps1 (Add-Line, Add-Rect, Add-Poly,
#      Add-Arc, Add-Circle, Add-Text, Ensure-Layer).
#   3. Run `Get-ArchBlockExtensionPaths | ForEach-Object { . $_ }` in your
#      drafting script after sourcing `cad_helpers.ps1`, and every active pack
#      in extensions/blocks/ loads into the caller scope automatically!
#   4. Remember PS 5.1 guardrails:
#      - Never shadow `$host` or alias `R`
#      - Always cast `[double]` in `[Math]::Min` / `[Math]::Max`
#      - Pass `0 0.6` (`Width=0, LtScale=0.6`) to `Add-Rect` for dashed hairlines
#      - Never call `exit` inside an extension script
# ==============================================================================

function Draw-ExampleCustomFixture {
    param(
        $MS,
        [double]$X,
        [double]$Y,
        [double]$Width  = 1.20,
        [double]$Depth  = 0.60,
        [string]$Layer  = "A-FURN"
    )
    # Example placeholder: draws a clean rectangle + label
    # Add-Rect $MS $X $Y ($X + $Width) ($Y + $Depth) $Layer 0 1.0
    # Add-Text $MS "CUSTOM" ($X + $Width*0.5) ($Y + $Depth*0.5) 0.12 $Layer 1
}
