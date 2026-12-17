<#
Lovers in a Dangerous Spacetime: makes one save slot a "prepared save".

A prepared save is exactly what the game writes for a brand-new save once the intro
cutscene has finished: intro watched, and nothing else (tutorial not done, no levels,
no friends, no upgrades, no resume point). The other two slots are left byte for byte
as they were, and save.dat is backed up first (to the "backups" folder next to this file).

Use it while the game is closed, or while it sits on the title screen before you press
start: the game reads save.dat at that press. If you are in a run, quit to the title
screen first.

  Reset run slot.bat                 shows the slots and asks which one
  reset-run-slot.ps1 -Slot 1 -Yes    no questions (for a hotkey or Stream Deck)
  reset-run-slot.ps1 -Check          only shows what is in each slot
#>
param(
    [ValidateSet(1, 2, 3)][int]$Slot = 0,
    [switch]$Yes,
    [switch]$Check,
    [string]$SavePath
)

$ErrorActionPreference = 'Stop'

# What the game itself serializes for that slot (checked with the game's own SaveSlot and MiniJSON code).
$Prepared = '{"globalData":{"introCutsceneComplete":true,"tutorialComplete":false,"totalNumberOfMacGuffinsAcquired":0,' +
    '"selectedUpgrades":{"turrets":false,"shield":false,"engine":false,"yamato":false,"divorcedShip":false,' +
    '"rotatingShip":false,"powerShip":false,"metalShip":false,"beamShip":false},"resumeData":null},' +
    '"campaignData":{"worldDataMap":{}}}'
$EmptyFile = '{"version":1,"saveSlot1":null,"saveSlot2":null,"saveSlot3":null}'
$KeepBackups = 30

if (-not $SavePath) {
    # Same folder the game uses: Documents\LoversInADangerousSpacetime
    $SavePath = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'LoversInADangerousSpacetime\save.dat'
}
$Utf8 = New-Object System.Text.UTF8Encoding($false)   # the game writes UTF-8 without a BOM

function Skip-Ws([string]$t, [int]$i) {
    while ($i -lt $t.Length -and " `t`r`n".IndexOf($t[$i]) -ge 0) { $i++ }
    return $i
}

function Skip-String([string]$t, [int]$i) {
    # $t[$i] is the opening quote; returns the index after the closing quote.
    $j = $i + 1
    while ($true) {
        $k = $t.IndexOfAny([char[]]@('"', '\'), $j)
        if ($k -lt 0) { throw 'save.dat ends inside a string' }
        if ($t[$k] -eq '\') { $j = $k + 2; continue }
        return $k + 1
    }
}

function Skip-Value([string]$t, [int]$i) {
    $c = $t[$i]
    if ($c -eq '"') { return Skip-String $t $i }
    if ($c -eq '{' -or $c -eq '[') {
        $depth = 0
        while ($true) {
            $j = $t.IndexOfAny([char[]]@('{', '}', '[', ']', '"'), $i)
            if ($j -lt 0) { throw 'save.dat ends inside an object' }
            $ch = $t[$j]
            if ($ch -eq '"') { $i = Skip-String $t $j; continue }
            if ($ch -eq '{' -or $ch -eq '[') { $depth++ } else { $depth-- }
            $i = $j + 1
            if ($depth -eq 0) { return $i }
        }
    }
    $j = $t.IndexOfAny([char[]]@(',', '}', ']', ' ', "`t", "`r", "`n"), $i)
    if ($j -lt 0) { throw 'save.dat ends inside a value' }
    return $j
}

function Get-TopLevel([string]$t) {
    # Start and length of each top-level value ("version", "saveSlot1", ...), without touching anything else.
    $spans = @{}
    $i = Skip-Ws $t 0
    if ($i -ge $t.Length -or $t[$i] -ne '{') { throw 'save.dat does not start with {' }
    $i++
    while ($true) {
        $i = Skip-Ws $t $i
        if ($t[$i] -eq '}') { break }
        if ($t[$i] -ne '"') { throw "unexpected character at $i" }
        $e = Skip-String $t $i
        $key = $t.Substring($i + 1, $e - $i - 2)
        $i = Skip-Ws $t $e
        if ($t[$i] -ne ':') { throw "missing : after $key" }
        $i = Skip-Ws $t ($i + 1)
        $start = $i
        $i = Skip-Value $t $i
        $spans[$key] = @{ Start = $start; Length = $i - $start }
        $i = Skip-Ws $t $i
        if ($t[$i] -eq ',') { $i++ } elseif ($t[$i] -eq '}') { break } else { throw "unexpected character at $i" }
    }
    foreach ($k in 'saveSlot1', 'saveSlot2', 'saveSlot3') {
        if (-not $spans.ContainsKey($k)) { throw "save.dat has no $k" }
    }
    return $spans
}

function Get-SlotText([string]$t, $spans, [int]$n) {
    $s = $spans["saveSlot$n"]
    return $t.Substring($s.Start, $s.Length)
}

function Describe-Slot([string]$v) {
    if ($v -eq 'null') { return 'empty' }
    if ($v -eq $Prepared) { return 'PREPARED (intro watched, nothing else)' }
    $intro = $v -match '"introCutsceneComplete":true'
    $tut = $v -match '"tutorialComplete":true'
    $gems = 0
    if ($v -match '"totalNumberOfMacGuffinsAcquired":(\d+)') { $gems = [int]$Matches[1] }
    $bosses = ([regex]::Matches($v, '"completed":true')).Count
    if (-not $intro) { return 'in use: intro not finished yet' }
    if (-not $tut -and $gems -eq 0 -and $v -match '"worldDataMap":\{\}') { return 'in use: intro watched, but other data differs from a prepared save' }
    return "in use: $gems friends, $bosses boss clears on any difficulty, tutorial " + $(if ($tut) { 'done' } else { 'not done' })
}

function Read-Save {
    if (-not (Test-Path -LiteralPath $SavePath)) { return $null }
    return $Utf8.GetString([IO.File]::ReadAllBytes($SavePath))
}

# --- show the slots ---------------------------------------------------------------------------------
Write-Host "Save file: $SavePath"
$text = Read-Save
if ($null -eq $text) {
    Write-Host 'No save.dat yet (the game makes one the first time you press start). A new one will be made.'
    $text = $EmptyFile
}
if ($text.Length -gt 0 -and $text[0] -eq [char]0xFEFF) { throw 'save.dat starts with a byte-order mark; the game cannot read it. Restore a backup.' }
$spans = Get-TopLevel $text
foreach ($n in 1, 2, 3) { Write-Host ("  Slot {0}: {1}" -f $n, (Describe-Slot (Get-SlotText $text $spans $n))) }
if ($Check) { return }

if (Get-Process -Name 'LoversInADangerousSpacetime' -ErrorAction SilentlyContinue) {
    Write-Host ''
    Write-Host 'The game is open. This only works if it is on the title screen and you have not pressed start yet.'
    Write-Host 'In a run or a menu? Quit to the title screen first, run this again, then press start.'
}

if ($Slot -eq 0) {
    Write-Host ''
    $answer = Read-Host 'Which slot should become the prepared save? (1, 2 or 3; Enter cancels)'
    if ($answer -notmatch '^[123]$') { Write-Host 'Nothing changed.'; return }
    $Slot = [int]$answer
}

$old = Get-SlotText $text $spans $Slot
if ($old -eq $Prepared) { Write-Host "Slot $Slot is already a prepared save. Nothing changed."; return }
if (-not $Yes -and $old -ne 'null') {
    $answer = Read-Host "Slot $Slot is $(Describe-Slot $old). Replace it? (Y to replace)"
    if ($answer -notmatch '^[yY]') { Write-Host 'Nothing changed.'; return }
}

# --- back up, write, check ----------------------------------------------------------------------------
$dir = Split-Path -Parent $SavePath
if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
if (Test-Path -LiteralPath $SavePath) {
    $backupDir = Join-Path $PSScriptRoot 'backups'
    if (-not (Test-Path -LiteralPath $backupDir)) { New-Item -ItemType Directory -Path $backupDir | Out-Null }
    $backup = Join-Path $backupDir ('save-{0}.dat' -f (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
    Copy-Item -LiteralPath $SavePath -Destination $backup
    Get-ChildItem -LiteralPath $backupDir -Filter 'save-*.dat' | Sort-Object Name -Descending |
        Select-Object -Skip $KeepBackups | Remove-Item -Force
    Write-Host "Backup: $backup"
}

$s = $spans["saveSlot$Slot"]
$new = $text.Substring(0, $s.Start) + $Prepared + $text.Substring($s.Start + $s.Length)
$tmp = "$SavePath.tmp"
[IO.File]::WriteAllBytes($tmp, $Utf8.GetBytes($new))
# [NullString]::Value: a plain $null would reach .NET as "" here.
if (Test-Path -LiteralPath $SavePath) { [IO.File]::Replace($tmp, $SavePath, [NullString]::Value) } else { [IO.File]::Move($tmp, $SavePath) }

$after = Read-Save
$afterSpans = Get-TopLevel $after
foreach ($n in 1, 2, 3) {
    $want = if ($n -eq $Slot) { $Prepared } else { Get-SlotText $text $spans $n }
    if ((Get-SlotText $after $afterSpans $n) -ne $want) { throw "Check failed on slot $n. Restore the backup above." }
}
Write-Host "Done: slot $Slot is a prepared save. The other slots are unchanged."
