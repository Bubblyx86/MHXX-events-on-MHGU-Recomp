[CmdletBinding()]
param([switch]$DefinitionsOnly)
$ErrorActionPreference = 'Stop'
$script:PackRoot = $PSScriptRoot

function Get-BytesHash([byte[]]$Data) {
    $a = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($a.ComputeHash($Data))).Replace('-', '').ToLowerInvariant() }
    finally { $a.Dispose() }
}
function Read-U32([byte[]]$Data, [int]$At) { return [BitConverter]::ToUInt32($Data, $At) }
function Assert-GameClosed {
    if (Get-Process -Name mhgurecomp -ErrorAction SilentlyContinue) {
        throw 'Close MHGURecomp before managing permanent quests. Save your progress first.'
    }
}
function Get-PackagePath([string]$Relative) {
    $base = [IO.Path]::GetFullPath($script:PackRoot).TrimEnd('\') + '\'
    $path = [IO.Path]::GetFullPath((Join-Path $script:PackRoot $Relative))
    if (-not $path.StartsWith($base, [StringComparison]::OrdinalIgnoreCase)) { throw 'Invalid package path.' }
    return $path
}
function Read-QuestPackage {
    $p = Get-Content -LiteralPath (Join-Path $script:PackRoot 'permanent-quests.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($p.format -ne 'mhxx-permanent-quests-v1' -or @($p.quests).Count -ne 15) { throw 'Invalid quest manifest.' }
    $ids = New-Object 'Collections.Generic.HashSet[uint32]'
    foreach ($q in $p.quests) {
        if (-not $ids.Add([uint32]$q.id) -or $q.catalog -lt 637 -or $q.catalog -ge 797) { throw 'Invalid quest catalogue.' }
        if ($q.flag_offset -ne (0xb2f9 + [Math]::Floor(($q.catalog - 637) / 8)) -or
            $q.flag_mask -ne (1 -shl (($q.catalog - 637) % 8))) { throw 'Invalid quest unlock flag.' }
        $d = [IO.File]::ReadAllBytes((Get-PackagePath $q.path))
        if ($d.Length -lt 20 -or $d.Length -gt 0x1b00 -or (Read-U32 $d 0) -ne $q.id -or
            (Read-U32 $d 4) + 8 -ne $d.Length -or (Read-U32 $d 8) -ne 0x00435241 -or
            (Get-BytesHash $d) -ne $q.sha256) { throw "Invalid quest record: $($q.id)." }
        $q | Add-Member -NotePropertyName Bytes -NotePropertyValue $d
    }
    return $p
}
function New-QuestPlan([byte[]]$Data, $Package, [ValidateSet('Install','Remove')][string]$Action) {
    if ($Data.Length -ne 0x4eb8bc -or (Read-U32 $Data 0x1c) + 0x24 -ne $Data.Length) {
        throw 'Incompatible save file. An unencrypted MHGU 1.4.0 system file is required.'
    }
    $next = [byte[]]$Data.Clone()
    $ids = New-Object 'uint32[]' 160
    $unique = New-Object 'Collections.Generic.HashSet[uint32]'
    for ($i=0; $i -lt 160; $i++) {
        $ids[$i] = Read-U32 $Data (0xf899 + $i * 0x1c00)
        if ($ids[$i] -ne 0 -and -not $unique.Add($ids[$i])) { throw 'Duplicate quest IDs detected. No changes were made.' }
    }
    foreach ($q in $Package.quests) {
        $slot = [Array]::IndexOf($ids, [uint32]$q.id)
        if ($slot -ge 0) {
            $at = 0xf899 + $slot * 0x1c00
            $n = Read-U32 $Data ($at + 4)
            if ($n -lt 12 -or $n -gt 0x1af8) { throw "Invalid existing event record: $($q.id)." }
            $old = New-Object byte[] ($n + 8)
            [Array]::Copy($Data, $at, $old, 0, $old.Length)
            $allowed = @($q.sha256) + @($q.legacy_sha256)
            if ((Get-BytesHash $old) -notin $allowed) { throw "Quest $($q.id) was modified by another mod. No automatic replacement is allowed." }
            [Array]::Clear($next, $at, 0x1b00)
        } elseif ($Action -eq 'Install') {
            for ($slot=0; $slot -lt 160; $slot++) {
                if ($ids[$slot] -ne 0) { continue }
                $at = 0xf899 + $slot * 0x1c00
                $empty = $true
                for ($j=0; $j -lt 0x1c00; $j++) { if ($next[$at+$j] -ne 0) { $empty=$false; break } }
                if ($empty) { break }
            }
            if ($slot -ge 160) { throw 'Not enough empty event slots. No existing quests will be deleted.' }
        }
        if ($Action -eq 'Install') {
            $ids[$slot] = [uint32]$q.id
            [Array]::Copy([byte[]]$q.Bytes, 0, $next, $at, $q.Bytes.Length)
            $next[$q.flag_offset] = $next[$q.flag_offset] -bor $q.flag_mask
        } else {
            $next[$q.flag_offset] = $next[$q.flag_offset] -band (255 -bxor $q.flag_mask)
        }
    }
    $beforeHash = Get-BytesHash $Data
    $afterHash = Get-BytesHash $next
    return [pscustomobject]@{ Before=$Data; After=$next; BeforeHash=$beforeHash; AfterHash=$afterHash; Changed=($beforeHash -ne $afterHash) }
}
function Write-VerifiedFile([string]$Path, [byte[]]$Data) {
    $stream = New-Object IO.FileStream($Path, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
    try { $stream.Write($Data, 0, $Data.Length); $stream.Flush($true) } finally { $stream.Dispose() }
    if ((Get-BytesHash ([IO.File]::ReadAllBytes($Path))) -ne (Get-BytesHash $Data)) { throw "File verification failed: $Path" }
}
function Invoke-QuestUpdate([string]$SystemPath, $Package, [ValidateSet('Install','Remove')][string]$Action,
                            [switch]$SimulateFailureAfterFirstWrite) {
    Assert-GameClosed
    $SystemPath = [IO.Path]::GetFullPath($SystemPath)
    if ([IO.Path]::GetFileName($SystemPath) -cne 'system') { throw 'Select the save file named system.' }
    $folder = [IO.Path]::GetDirectoryName($SystemPath)
    $plans = @()
    foreach ($name in @('system','system_backup')) {
        $path = Join-Path $folder $name
        if (-not [IO.File]::Exists($path)) { if ($name -eq 'system') { throw 'The system file is missing.' }; continue }
        $plan = New-QuestPlan ([IO.File]::ReadAllBytes($path)) $Package $Action
        if ($plan.Changed) { $plans += [pscustomobject]@{ Path=$path; Name=$name; Plan=$plan; Stage=''; Backup='' } }
    }
    if ($plans.Count -eq 0) { return 'No changes were needed. The selected quests already match your choice.' }
    $stamp = [DateTime]::Now.ToString('yyyyMMdd-HHmmss') + '-' + [Guid]::NewGuid().ToString('N').Substring(0,8)
    $backupFolder = Join-Path $folder "MHXXEventRestorationBackups\$stamp"
    [void][IO.Directory]::CreateDirectory($backupFolder)
    $done = @()
    try {
        foreach ($entry in $plans) {
            $entry.Backup = Join-Path $backupFolder $entry.Name
            Write-VerifiedFile $entry.Backup $entry.Plan.Before
            $entry.Stage = Join-Path $folder ($entry.Name + '.mhxx-' + $stamp + '.tmp')
            Write-VerifiedFile $entry.Stage $entry.Plan.After
        }
        Assert-GameClosed
        foreach ($entry in $plans) {
            if ((Get-BytesHash ([IO.File]::ReadAllBytes($entry.Path))) -ne $entry.Plan.BeforeHash) { throw 'A save file changed during preparation. Update canceled.' }
        }
        foreach ($entry in $plans) {
            [IO.File]::Replace($entry.Stage, $entry.Path, [System.Management.Automation.Language.NullString]::Value)
            $done += $entry
            if ((Get-BytesHash ([IO.File]::ReadAllBytes($entry.Path))) -ne $entry.Plan.AfterHash) { throw 'Save replacement verification failed.' }
            if ($SimulateFailureAfterFirstWrite -and $done.Count -eq 1) { throw 'Simulated test failure after the first replacement.' }
        }
    } catch {
        $failure = $_.Exception.Message
        foreach ($entry in $done) {
            try {
                $rollback = $entry.Path + '.rollback-' + $stamp
                Write-VerifiedFile $rollback $entry.Plan.Before
                [IO.File]::Replace($rollback, $entry.Path, [System.Management.Automation.Language.NullString]::Value)
                if ((Get-BytesHash ([IO.File]::ReadAllBytes($entry.Path))) -ne $entry.Plan.BeforeHash) { throw 'Rollback verification failed.' }
            } catch { $failure += " Rollback failed for $($entry.Name). Restore its verified backup from $backupFolder." }
        }
        throw "$failure Verified original backups: $backupFolder"
    } finally {
        foreach ($entry in $plans) { if ($entry.Stage -and [IO.File]::Exists($entry.Stage)) { [IO.File]::Delete($entry.Stage) } }
    }
    return "$Action completed. Your original saves are backed up in:`r`n$backupFolder`r`n`r`nOther quests, characters and crafted equipment were kept."
}
if ($DefinitionsOnly) { return }

try {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    $package = Read-QuestPackage
    $form = New-Object Windows.Forms.Form
    $form.Text = 'MHXX Event Restoration - Permanent Quest Manager'
    $form.ClientSize = New-Object Drawing.Size(680,330)
    $form.StartPosition = 'CenterScreen'
    $form.FormBorderStyle = 'FixedDialog'
    $form.MaximizeBox = $false
    $form.Font = New-Object Drawing.Font('Segoe UI',10)
    $intro = New-Object Windows.Forms.Label
    $intro.Text = "Optional tool. You do not need it to use the standard mod.`r`nClose MHGURecomp before changing permanent quests."
    $intro.Location = New-Object Drawing.Point(18,18)
    $intro.Size = New-Object Drawing.Size(644,52)
    $form.Controls.Add($intro)
    $saveBox = New-Object Windows.Forms.TextBox
    $saveBox.Location = New-Object Drawing.Point(18,88)
    $saveBox.Size = New-Object Drawing.Size(530,27)
    $saveBox.ReadOnly = $true
    $form.Controls.Add($saveBox)
    $browse = New-Object Windows.Forms.Button
    $browse.Text = 'Select save...'
    $browse.Location = New-Object Drawing.Point(555,86)
    $browse.Size = New-Object Drawing.Size(108,30)
    $browse.Add_Click({
        $picker = New-Object Windows.Forms.OpenFileDialog
        $picker.Title = 'Select your MHGU save file named system'
        $picker.Filter = 'MHGU save file (system)|system'
        $default = Join-Path ([Environment]::GetFolderPath('ApplicationData')) 'MHGURecomp\save\save_0'
        if (Test-Path -LiteralPath $default) { $picker.InitialDirectory = $default }
        if ($picker.ShowDialog() -eq [Windows.Forms.DialogResult]::OK) { $saveBox.Text = $picker.FileName }
        $picker.Dispose()
    })
    $form.Controls.Add($browse)
    $note = New-Object Windows.Forms.Label
    $note.Text = "Install: keep the 15 event quests even when the mod is disabled.`r`nRemove: clear only these 15 events, including records from the old installer.`r`nCrafted equipment stays. Its restored names and models still require the mod."
    $note.Location = New-Object Drawing.Point(18,135)
    $note.Size = New-Object Drawing.Size(644,83)
    $form.Controls.Add($note)
    foreach ($action in @('Install','Remove')) {
        $button = New-Object Windows.Forms.Button
        $button.Text = if ($action -eq 'Install') { 'Install 15 quests permanently' } else { 'Remove the 15 permanent quests' }
        $button.Tag = $action
        $button.Location = New-Object Drawing.Point($(if ($action -eq 'Install') {18} else {345}),235)
        $button.Size = New-Object Drawing.Size(318,42)
        $button.Add_Click({
            param($sender,$eventArgs)
            try {
                Assert-GameClosed
                if (-not $saveBox.Text) { throw 'Select your system save file first.' }
                $choice = [string]$sender.Tag
                $answer = [Windows.Forms.MessageBox]::Show("$choice the 15 MHXX event quests in this save?`r`n`r`n$($saveBox.Text)`r`n`r`nVerified original backups will be kept before any change.",
                    'Confirm permanent quest change',[Windows.Forms.MessageBoxButtons]::YesNo,[Windows.Forms.MessageBoxIcon]::Question)
                if ($answer -ne [Windows.Forms.DialogResult]::Yes) { return }
                $form.UseWaitCursor = $true
                $message = Invoke-QuestUpdate $saveBox.Text $package $choice
                [void][Windows.Forms.MessageBox]::Show($message,'Quest update complete',[Windows.Forms.MessageBoxButtons]::OK,[Windows.Forms.MessageBoxIcon]::Information)
            } catch {
                [void][Windows.Forms.MessageBox]::Show($_.Exception.Message,'Quest update failed',[Windows.Forms.MessageBoxButtons]::OK,[Windows.Forms.MessageBoxIcon]::Error)
            } finally { $form.UseWaitCursor = $false }
        })
        $form.Controls.Add($button)
    }
    [void]$form.ShowDialog()
    $form.Dispose()
} catch {
    Write-Error $_.Exception.Message
    exit 1
}
