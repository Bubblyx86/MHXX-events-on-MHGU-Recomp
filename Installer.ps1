[CmdletBinding()]
param([string]$GameDirectory, [string]$SaveDirectory, [switch]$DefinitionsOnly)
$ErrorActionPreference = 'Stop'
$script:PackRoot = $PSScriptRoot

function Get-BytesHash([byte[]]$Data) {
    $algorithm = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($algorithm.ComputeHash($Data))).Replace('-', '').ToLowerInvariant() }
    finally { $algorithm.Dispose() }
}
function Read-U32([byte[]]$Data, [int]$Offset) { return [BitConverter]::ToUInt32($Data, $Offset) }
function Get-ChildPath([string]$Root, [string]$Relative) {
    $basePath = [IO.Path]::GetFullPath($Root).TrimEnd('\') + '\'
    $fullPath = [IO.Path]::GetFullPath((Join-Path $Root $Relative))
    if (-not $fullPath.StartsWith($basePath, [StringComparison]::OrdinalIgnoreCase)) { throw 'Invalid package path.' }
    return $fullPath
}
function Resolve-SaveRoot([string]$GamePath, [string]$Override) {
    if ($Override) { return [IO.Path]::GetFullPath($Override) }
    $configFile = Join-Path $GamePath 'mhgurecomp.ini'
    $configured = ''
    $section = ''
    if (Test-Path -LiteralPath $configFile) {
        foreach ($line in [IO.File]::ReadAllLines($configFile)) {
            if ($line -match '^\s*\[([^\]]+)\]') { $section = $matches[1].Trim(); continue }
            if ($section -ieq 'Application' -and $line -match '^\s*SaveLocation\s*=(.*)$') { $configured = $matches[1].Trim().Trim('"') }
        }
    }
    if ($configured) {
        $configured = [Environment]::ExpandEnvironmentVariables($configured)
        if (-not [IO.Path]::IsPathRooted($configured)) { $configured = Join-Path $GamePath $configured }
        return [IO.Path]::GetFullPath($configured)
    }
    return Join-Path ([Environment]::GetFolderPath('ApplicationData')) 'MHGURecomp\save'
}
function New-SavePlan([byte[]]$Data, $QuestRecords, [string]$PreviousTwinHash) {
    if ($Data.Length -ne 0x4eb8bc -or (Read-U32 $Data 0x1c) + 0x24 -ne $Data.Length) { throw 'Incompatible save file: MHGU 1.4.0 is required.' }
    $next = [byte[]]$Data.Clone()
    $eventIds = New-Object 'uint32[]' 160
    $unique = New-Object 'Collections.Generic.HashSet[uint32]'
    for ($slotIndex = 0; $slotIndex -lt 160; $slotIndex++) {
        $eventIds[$slotIndex] = Read-U32 $Data (0xf899 + $slotIndex * 0x1c00)
        if ($eventIds[$slotIndex] -ne 0 -and -not $unique.Add($eventIds[$slotIndex])) { throw 'The save file contains duplicate quest IDs.' }
    }
    $changes = New-Object 'Collections.Generic.List[object]'
    foreach ($questEntry in $QuestRecords) {
        $quest = $questEntry.Meta
        $record = [byte[]]$questEntry.Bytes
        $slotIndex = [Array]::IndexOf($eventIds, [uint32]$quest.id)
        if ($slotIndex -ge 0) {
            $slotAt = 0xf899 + $slotIndex * 0x1c00
            $length = Read-U32 $Data ($slotAt + 4)
            if ($length -lt 12 -or $length -gt 0x1af8) { throw "Invalid existing quest: $($quest.id)." }
            $oldRecord = New-Object byte[] ($length + 8)
            [Array]::Copy($Data, $slotAt, $oldRecord, 0, $oldRecord.Length)
            $oldHash = Get-BytesHash $oldRecord
            if ($oldHash -ne $quest.sha256 -and -not ($quest.id -eq 1010115 -and $oldHash -eq $PreviousTwinHash)) {
                throw "Quest $($quest.id) already exists with data from another mod. It will not be overwritten automatically."
            }
            if ($oldHash -eq $quest.sha256 -and ($Data[$quest.flag_offset] -band $quest.flag_mask)) { continue }
        } else {
            $slotIndex = -1
            for ($candidate = 0; $candidate -lt 160; $candidate++) {
                if ($eventIds[$candidate] -ne 0) { continue }
                $candidateAt = 0xf899 + $candidate * 0x1c00
                $empty = $true
                for ($j = 0; $j -lt 0x1c00; $j++) { if ($Data[$candidateAt + $j] -ne 0) { $empty = $false; break } }
                if ($empty) { $slotIndex = $candidate; break }
            }
            if ($slotIndex -lt 0) { throw 'Not enough free event quest slots. No existing quests will be deleted.' }
            $eventIds[$slotIndex] = [uint32]$quest.id
            $slotAt = 0xf899 + $slotIndex * 0x1c00
        }
        [Array]::Clear($next, $slotAt, 0x1b00)
        [Array]::Copy($record, 0, $next, $slotAt, $record.Length)
        $next[$quest.flag_offset] = $next[$quest.flag_offset] -bor $quest.flag_mask
        $changes.Add([pscustomobject]@{ Quest = $quest.id; Slot = $slotIndex })
    }
    return [pscustomobject]@{ Before = $Data; After = $next; Changes = @($changes.ToArray()) }
}
function Write-Synced([string]$Path, [byte[]]$Data, [switch]$CreateNew) {
    $mode = [IO.FileMode]::Create
    if ($CreateNew) { $mode = [IO.FileMode]::CreateNew }
    $stream = New-Object IO.FileStream($Path, $mode, [IO.FileAccess]::Write, [IO.FileShare]::None)
    try { $stream.Write($Data, 0, $Data.Length); $stream.Flush($true) } finally { $stream.Dispose() }
    if ((Get-BytesHash ([IO.File]::ReadAllBytes($Path))) -ne (Get-BytesHash $Data)) { throw "File write verification failed: $Path" }
}
if ($DefinitionsOnly) { return }

try {
    if (Get-Process -Name mhgurecomp -ErrorAction SilentlyContinue) { throw 'Close MHGURecomp, then run this installer again.' }
    $payload = Get-Content -LiteralPath (Join-Path $script:PackRoot 'payload.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    if (-not $GameDirectory) {
        Add-Type -AssemblyName System.Windows.Forms
        $picker = New-Object Windows.Forms.OpenFileDialog
        $picker.Title = 'Select mhgurecomp.exe in your game installation'
        $picker.Filter = 'MHGURecomp|mhgurecomp.exe'
        $usual = Join-Path $env:LOCALAPPDATA 'Programs\MHGUU\Windows-MHGURecomp'
        if (Test-Path -LiteralPath $usual) { $picker.InitialDirectory = $usual }
        if ($picker.ShowDialog() -ne [Windows.Forms.DialogResult]::OK) { throw 'Installation canceled.' }
        $GameDirectory = [IO.Path]::GetDirectoryName($picker.FileName)
        $picker.Dispose()
    }
    $GameDirectory = [IO.Path]::GetFullPath($GameDirectory)
    if (-not (Test-Path -LiteralPath (Join-Path $GameDirectory 'mhgurecomp.exe'))) { throw 'mhgurecomp.exe was not found in the selected folder.' }
    $mainFile = Join-Path $GameDirectory 'data\exefs\main'
    $stream = [IO.File]::OpenRead($mainFile)
    try {
        $header = New-Object byte[] 0x60
        if ($stream.Read($header, 0, $header.Length) -ne $header.Length) { throw 'The game executable is incomplete.' }
    } finally { $stream.Dispose() }
    $buildId = ([BitConverter]::ToString($header, 0x40, 0x20)).Replace('-', '').ToLowerInvariant().TrimEnd('0')
    if ($buildId -ne $payload.build_id -or [Text.Encoding]::ASCII.GetString($header, 0, 4) -ne 'NSO0') { throw 'Incompatible game version: MHGU 1.4.0 is required.' }
    $saveRoot = Resolve-SaveRoot $GameDirectory $SaveDirectory
    $nested = Join-Path $saveRoot 'save_0\system'
    $direct = Join-Path $saveRoot 'system'
    if ((Test-Path -LiteralPath $nested) -and -not (Test-Path -LiteralPath $direct)) { $saveFolder = [IO.Path]::GetDirectoryName($nested) }
    elseif ((Test-Path -LiteralPath $direct) -and -not (Test-Path -LiteralPath $nested)) { $saveFolder = $saveRoot }
    else {
        Add-Type -AssemblyName System.Windows.Forms
        $picker = New-Object Windows.Forms.OpenFileDialog
        $picker.Title = 'Select the system file from your MHGU save folder'
        $picker.Filter = 'MHGU save file|system'
        if (Test-Path -LiteralPath $saveRoot) { $picker.InitialDirectory = $saveRoot }
        if ($picker.ShowDialog() -ne [Windows.Forms.DialogResult]::OK) { throw 'No save file selected.' }
        $saveFolder = [IO.Path]::GetDirectoryName($picker.FileName)
        $picker.Dispose()
    }
    Write-Host "Game: $GameDirectory"
    Write-Host "Save folder: $saveFolder"
    $questRecords = @()
    foreach ($quest in $payload.quests) {
        $data = [IO.File]::ReadAllBytes((Get-ChildPath $script:PackRoot $quest.path))
        if ((Get-BytesHash $data) -ne $quest.sha256 -or (Read-U32 $data 0) -ne $quest.id -or (Read-U32 $data 4) + 8 -ne $data.Length -or $data.Length -gt 0x1b00) { throw "Invalid quest record: $($quest.id)." }
        if ($quest.flag_offset -ne 0xb2f9 + [Math]::Floor(($quest.catalog - 637) / 8) -or $quest.flag_mask -ne (1 -shl (($quest.catalog - 637) % 8))) { throw 'Invalid quest catalog entry.' }
        $questRecords += [pscustomobject]@{ Meta = $quest; Bytes = $data }
    }
    if ($questRecords.Count -ne 15 -or $payload.mod_folder -notmatch '^[a-zA-Z0-9_-]+$') { throw 'The package is incomplete.' }
    $targetMod = Get-ChildPath (Join-Path $GameDirectory 'mods') $payload.mod_folder
    $sourceMod = Get-ChildPath (Join-Path $script:PackRoot 'mods') $payload.mod_folder
    $modData = @{}
    $oldMod = @{}
    foreach ($property in $payload.files.PSObject.Properties) {
        $relative = $property.Name
        $data = [IO.File]::ReadAllBytes((Get-ChildPath $sourceMod $relative))
        if ((Get-BytesHash $data) -ne $property.Value.sha256 -or $data.Length -ne $property.Value.bytes) { throw "Invalid mod file: $relative" }
        $modData[$relative] = $data
    }
    if (Test-Path -LiteralPath $targetMod) {
        foreach ($file in Get-ChildItem -LiteralPath $targetMod -File -Recurse) {
            $relative = $file.FullName.Substring($targetMod.TrimEnd('\').Length + 1).Replace('\', '/')
            if (-not $modData.ContainsKey($relative)) { throw "Unrecognized file in the existing mod: $relative" }
            $data = [IO.File]::ReadAllBytes($file.FullName)
            $digest = Get-BytesHash $data
            if ($digest -ne $payload.files.$relative.sha256 -and $digest -ne $payload.previous_files.$relative.sha256 -and $digest -ne $payload.older_files.$relative.sha256) { throw "The existing mod has been modified: $relative" }
            $oldMod[$relative] = $data
        }
    }
    $plans = @()
    foreach ($name in @('system', 'system_backup')) {
        $path = Join-Path $saveFolder $name
        if (-not (Test-Path -LiteralPath $path)) { if ($name -eq 'system') { throw 'The system save file is missing.' }; continue }
        $plan = New-SavePlan ([IO.File]::ReadAllBytes($path)) $questRecords $payload.known_previous_twin_record_sha256
        $plans += [pscustomobject]@{ Path = $path; Plan = $plan }
    }
    $hasChanges = @($plans | Where-Object { $_.Plan.Changes.Count -gt 0 }).Count -gt 0
    if ($hasChanges) {
        $backup = Join-Path $saveFolder "system.before-mhxx-events-$($payload.version).bak"
        $original = [byte[]]$plans[0].Plan.Before
        if (Test-Path -LiteralPath $backup) {
            if ((Get-BytesHash ([IO.File]::ReadAllBytes($backup))) -ne (Get-BytesHash $original)) { throw "A different pre-installation backup already exists: $backup. Preserve it elsewhere before trying again." }
        } else { Write-Synced $backup $original -CreateNew }
        Write-Host "Save backup verified: $backup"
    }
    if (Get-Process -Name mhgurecomp -ErrorAction SilentlyContinue) { throw 'The game was started: installation aborted.' }
    foreach ($entry in $plans) {
        if ((Get-BytesHash ([IO.File]::ReadAllBytes($entry.Path))) -ne (Get-BytesHash $entry.Plan.Before)) { throw 'The save file changed during preparation.' }
    }
    $writtenSaves = @()
    try {
        foreach ($relative in $modData.Keys) {
            $path = Get-ChildPath $targetMod $relative
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
            if (-not $oldMod.ContainsKey($relative) -or (Get-BytesHash $oldMod[$relative]) -ne (Get-BytesHash $modData[$relative])) { Write-Synced $path $modData[$relative] }
        }
        foreach ($entry in $plans) {
            if ($entry.Plan.Changes.Count -eq 0) { continue }
            $writtenSaves += $entry
            Write-Synced $entry.Path $entry.Plan.After
        }
    } catch {
        foreach ($entry in $writtenSaves) { Write-Synced $entry.Path $entry.Plan.Before }
        foreach ($relative in $modData.Keys) {
            $path = Get-ChildPath $targetMod $relative
            if ($oldMod.ContainsKey($relative)) { Write-Synced $path $oldMod[$relative] }
            elseif ([IO.File]::Exists($path)) { [IO.File]::Delete($path) }
        }
        throw
    }
    Write-Host 'Installation complete: one mod, 15 MHXX quests. You can now start the game.' -ForegroundColor Green
} catch {
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}