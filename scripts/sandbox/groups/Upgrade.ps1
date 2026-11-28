# Needs: previous release
# Upgrade: an upgrade from the previous release, whose installer sandbox-test.ps1 puts in
# C:\Test\previous. First the two installers' files, by their place in the install folder: none may
# have a lower version than in the previous release, or lose its version, unless it's a companion
# file, which Windows Installer installs whenever it installs the file it's the companion of. An
# upgrade doesn't install a file over one with a higher version, and removing the previous release
# then deletes it. Then, just for you and for all users: the previous release installed, with
# settings, its settings app and its host running; the upgrade while they run; every file there with
# this installer's version; the new version starting with the settings it kept; and an uninstall
# removing it all. It starts and ends with PC Companion not installed.

$previousMsi = (Get-ChildItem 'C:\Test\previous' -Filter 'PCCompanion-*.msi' -ErrorAction SilentlyContinue | Select-Object -First 1).FullName
if (-not $previousMsi) {
    Test-Check 'the previous release''s installer is in C:\Test\previous' $false 'sandbox-test.ps1 puts it there for a group with a "# Needs: previous release" line'
    return
}

function Invoke-Installer([object] $Target, [string] $Name, [System.Reflection.BindingFlags] $Kind, [object[]] $Arguments) {
    return $Target.GetType().InvokeMember($Name, $Kind, $null, $Target, $Arguments)
}

# The rows of a query on an installer's tables, each an array of strings.
function Get-InstallerRows([object] $Database, [string] $Query) {
    $view = Invoke-Installer $Database 'OpenView' 'InvokeMethod' @($Query)
    [void] (Invoke-Installer $view 'Execute' 'InvokeMethod' $null)
    while ($null -ne ($record = Invoke-Installer $view 'Fetch' 'InvokeMethod' $null)) {
        $count = [int] (Invoke-Installer $record 'FieldCount' 'GetProperty' $null)
        Write-Output -NoEnumerate @(for ($field = 1; $field -le $count; $field++) { [string] (Invoke-Installer $record 'StringData' 'GetProperty' @($field)) })
    }
    [void] (Invoke-Installer $view 'Close' 'InvokeMethod' $null)
}

# A version with all four parts, as Windows compares file versions, or $null for text that isn't one.
function ConvertTo-FileVersion([string] $Text) {
    $version = $null
    if (-not [version]::TryParse($Text, [ref] $version)) { return $null }
    return [version]::new($version.Major, $version.Minor, [math]::Max($version.Build, 0), [math]::Max($version.Revision, 0))
}

# What an installer installs: its version and product code, and its files by their path in the
# install folder, with the version its File table holds. A companion file's Version column holds
# the key of the file it's the companion of instead. Files outside the install folder start with
# the ID of their folder in angle brackets, and the files of a component with a condition, which
# needn't be installed, are left out.
function Read-Installer([string] $Path) {
    $installer = New-Object -ComObject WindowsInstaller.Installer
    # A plain string: the COM object refuses a path that PowerShell wrapped.
    $database = Invoke-Installer $installer 'OpenDatabase' 'InvokeMethod' @([string] $Path, [int] 0)
    $properties = @{}
    foreach ($row in Get-InstallerRows $database "SELECT ``Property``, ``Value`` FROM ``Property`` WHERE ``Property``='ProductVersion' OR ``Property``='ProductCode'") {
        $properties[$row[0]] = $row[1]
    }
    # A folder's name can come as "short|long", or with ":source" after it; "." keeps its parent's.
    $folders = @{}
    foreach ($row in Get-InstallerRows $database 'SELECT `Directory`, `Directory_Parent`, `DefaultDir` FROM `Directory`') {
        $folders[$row[0]] = @{ Parent = $row[1]; Name = (($row[2] -split ':')[0] -split '\|')[-1] }
    }
    $components = @{}
    foreach ($row in Get-InstallerRows $database 'SELECT `Component`, `Directory_`, `Condition` FROM `Component`') {
        $components[$row[0]] = @{ Folder = $row[1]; Conditional = [bool] $row[2] }
    }
    $rows = @(Get-InstallerRows $database 'SELECT `File`, `Component_`, `FileName`, `Version` FROM `File`')
    foreach ($object in $database, $installer) { [void] [Runtime.InteropServices.Marshal]::ReleaseComObject($object) }

    function Get-FolderPath([string] $Id) {
        if ($Id -eq 'APPLICATIONFOLDER') { return '' }
        $folder = $folders[$Id]
        if (-not $folder -or -not $folder.Parent) { return "<$Id>" }
        $parent = Get-FolderPath $folder.Parent
        if ($folder.Name -eq '.') { return $parent }
        if ($parent) { return "$parent\$($folder.Name)" }
        return $folder.Name
    }

    $keys = @{}
    foreach ($row in $rows) { $keys[$row[0]] = $true }
    $files = @{}
    foreach ($row in $rows) {
        $component = $components[$row[1]]
        if ($component.Conditional) { continue }
        $folder = Get-FolderPath $component.Folder
        $name = ($row[2] -split '\|')[-1]
        $files[$(if ($folder) { "$folder\$name" } else { $name })] = [pscustomobject] @{ Version = $row[3]; Companion = $keys.ContainsKey($row[3]) }
    }
    return [pscustomobject] @{ Version = $properties['ProductVersion']; ProductCode = $properties['ProductCode']; Files = $files }
}

function Invoke-Setup([string[]] $Arguments, [string] $Log) {
    (Start-Process msiexec.exe -ArgumentList ($Arguments + @('/qn', '/l*v', "`"$results\$Log`"")) -Wait -PassThru).ExitCode
}

# Why the settings app didn't open: its exit code, and the Application log's crash events, saved
# whole to $File. An app that can't load one of its files ends before it logs anything.
function Get-CrashDetail([System.Diagnostics.Process] $Process, [datetime] $Since, [string] $File) {
    $Process.Refresh()
    $exit = if ($Process.HasExited) { 'it exited with 0x{0:X8}' -f $Process.ExitCode } else { 'it runs without a window' }
    $events = @(Get-WinEvent -FilterHashtable @{ LogName = 'Application'; ProviderName = '.NET Runtime', 'Application Error'; StartTime = $Since } -ErrorAction SilentlyContinue)
    $events | ForEach-Object { "==== $($_.TimeCreated.ToString('o')) $($_.ProviderName) $($_.Id)`r`n$($_.Message)" } | Set-Content -Path $File -Encoding utf8
    # The .NET Runtime event's Exception Info line says what failed, such as a file it couldn't load.
    $lines = @($events | ForEach-Object { $_.Message -split "`r?`n" } | Where-Object { $_.Trim() })
    $reason = @(@($lines | Where-Object { $_ -like 'Exception Info:*' }) + $lines) | Select-Object -First 1
    return "$exit; crash events: $($events.Count)$(if ($reason) { "; $reason" })"
}

# The files, compared before anything is installed.
$previous = Read-Installer $previousMsi
$current = Read-Installer $msi
Write-Report "upgrading from PC Companion $($previous.Version) ($(Split-Path -Leaf $previousMsi)) to $($current.Version)"
$lower = @()
$compared = 0
$companions = 0
foreach ($path in @($current.Files.Keys | Sort-Object)) {
    $was = if ($previous.Files.ContainsKey($path)) { ConvertTo-FileVersion $previous.Files[$path].Version }
    if (-not $was) { continue }
    $compared++
    $file = $current.Files[$path]
    if ($file.Companion) {
        $companions++
        continue
    }
    $now = ConvertTo-FileVersion $file.Version
    if (-not $now -or $now -lt $was) { $lower += "$path $was -> $(if ($now) { $now } else { 'no version' })" }
}
if ($lower) { $lower | Set-Content -Path (Join-Path $results 'lower-versions.txt') -Encoding utf8 }
Test-Check 'no file has a lower version than in the previous release, unless it''s a companion file' (($compared -gt 0) -and ($lower.Count -eq 0)) "lower: $($lower.Count) of $compared files with a version in both$(if ($lower) { ', ' + (($lower | Select-Object -First 5) -join ', ') }); companion files: $companions"

# Settings the previous release reads, with Lock Keys on, so its host runs a feature, and the dark
# theme, which shows that the new version reads them.
$settings = '{ "schemaVersion": 1, "general": { "theme": "Dark" }, "features": { "lockKeys": { "enabled": true } } }'
$scopes = @(
    @{
        Name = 'just for you'; Key = 'user'; Arguments = @('ALLUSERS=2', 'MSIINSTALLPERUSER=1')
        Folder = (Join-Path $env:LOCALAPPDATA 'Programs\PCCompanion'); OtherFolder = (Join-Path $env:ProgramW6432 'PCCompanion')
        RunKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
        Shortcut = (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\PC Companion.lnk')
    },
    @{
        Name = 'all users'; Key = 'machine'; Arguments = @('ALLUSERS=1')
        Folder = (Join-Path $env:ProgramW6432 'PCCompanion'); OtherFolder = (Join-Path $env:LOCALAPPDATA 'Programs\PCCompanion')
        RunKey = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run'
        Shortcut = (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\PC Companion.lnk')
    }
)

foreach ($scope in $scopes) {
    $name = $scope.Name
    $folder = $scope.Folder
    $app = Join-Path $folder 'PCCompanion.exe'
    $hostFile = Join-Path $folder 'PCCompanion.Host.exe'
    $scopeResults = (New-Item -ItemType Directory -Force -Path (Join-Path $results $scope.Key)).FullName
    # What an earlier scope left when its checks failed.
    if (@(Get-InstalledProducts).Count -gt 0) { Reset-PCCompanion 'NotInstalled' $scopeResults }
    Remove-Item $dataFolder -Recurse -Force -ErrorAction SilentlyContinue

    # The previous release, with its settings app and its host running.
    $code = Invoke-Setup (@('/i', "`"$previousMsi`"") + $scope.Arguments) "install-previous-$($scope.Key).log"
    Test-Check "${name}: install PC Companion $($previous.Version)" ($code -eq 0) "exit code $code"
    $products = @(Get-InstalledProducts)
    Test-Check "${name}: one PC Companion $($previous.Version) in Settings > Apps" (($products.Count -eq 1) -and ($products[0].DisplayVersion -eq $previous.Version) -and (Test-Path $app)) "entries: $(($products | ForEach-Object { $_.DisplayVersion }) -join ', ')"
    Write-Settings $settings
    Start-Process $app
    Test-Check "${name}: the previous release's settings app and host run" (Wait-Until { (Get-AppWindow) -and ((Get-Processes 'PCCompanion.Host').Count -eq 1) } 30)
    Start-Sleep -Seconds 3
    $settingsBefore = Get-Content (Join-Path $dataFolder 'settings.json') -Raw
    $logsBefore = @(Get-ChildItem $logs -File -ErrorAction SilentlyContinue).Count
    $pendingBefore = @(Get-PendingRenames).Count

    # The upgrade, while they run.
    $code = Invoke-Setup (@('/i', "`"$msi`"") + $scope.Arguments) "upgrade-$($scope.Key).log"
    Test-Check "${name}: upgrade to $($current.Version) while the previous release runs" ($code -eq 0) "exit code $code"
    $running = Get-RunningApp
    Test-Check "${name}: the upgrade closes the previous release's settings app and host" ($running.Count -eq 0) "running: $(($running | ForEach-Object { $_.ProcessName }) -join ', ')"
    $pending = @(Get-PendingRenames)
    Test-Check "${name}: the upgrade leaves no files for a restart" ($pending.Count -le $pendingBefore) "pending: $($pending -join ', ')"
    $products = @(Get-InstalledProducts)
    Test-Check "${name}: one PC Companion $($current.Version) in Settings > Apps, from this installer"(($products.Count -eq 1) -and ($products[0].PSChildName -eq $current.ProductCode)) "entries: $(($products | ForEach-Object { "$($_.DisplayVersion) $($_.PSChildName)" }) -join ', ')"
    $missing = @()
    $wrong = @()
    $paths = @($current.Files.Keys | Where-Object { -not $_.StartsWith('<') } | Sort-Object)
    foreach ($path in $paths) {
        $file = Join-Path $folder $path
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) {
            $missing += $path
            continue
        }
        $expected = ConvertTo-FileVersion $current.Files[$path].Version
        if ($expected) {
            $info = (Get-Item -LiteralPath $file).VersionInfo
            $actual = [version]::new($info.FileMajorPart, $info.FileMinorPart, $info.FileBuildPart, $info.FilePrivatePart)
            if ($actual -ne $expected) { $wrong += "$path $actual, not $expected" }
        }
    }
    Test-Check "${name}: every file of the installer is in the install folder" ($missing.Count -eq 0) "missing: $($missing.Count) of $($paths.Count)$(if ($missing) { ', ' + (($missing | Select-Object -First 5) -join ', ') })"
    Test-Check "${name}: the files have the installer's versions" ($wrong.Count -eq 0) (($wrong | Select-Object -First 5) -join ', ')
    Test-Check "${name}: nothing is installed in the other scope's folder" (-not (Test-Path (Join-Path $scope.OtherFolder 'PCCompanion.exe')))
    Test-Check "${name}: the upgrade keeps the settings" ((Get-Content (Join-Path $dataFolder 'settings.json') -Raw -ErrorAction SilentlyContinue) -eq $settingsBefore)
    $logsAfter = @(Get-ChildItem $logs -File -ErrorAction SilentlyContinue).Count
    Test-Check "${name}: the upgrade keeps the logs" (($logsBefore -gt 0) -and ($logsAfter -ge $logsBefore)) "before: $logsBefore; after: $logsAfter"
    $run = (Get-ItemProperty $scope.RunKey -Name PCCompanion -ErrorAction SilentlyContinue).PCCompanion
    Test-Check "${name}: the startup entry starts the host" ($run -eq "`"$hostFile`" --startup") "value: $run"
    Test-Check "${name}: the Start menu shortcut is there" (Test-Path $scope.Shortcut)

    # The new version starts with the settings it kept.
    $started = Get-Date
    $process = Start-Process $app -PassThru
    [void] $process.Handle
    $opened = Wait-Until { Get-AppWindow } 30
    $detail = if ($opened) { '' } else { Get-CrashDetail $process $started (Join-Path $scopeResults 'crash-events.txt') }
    Test-Check "${name}: $($current.Version)'s settings app opens" $opened $detail
    Test-Check "${name}: it starts $($current.Version)'s host" (Wait-Until { @(Get-Processes 'PCCompanion.Host' | Where-Object { $_.Path -eq $hostFile }).Count -eq 1 } 15)
    Start-Sleep -Seconds 3
    Save-Screenshot "upgrade-$($scope.Key)"
    if ($opened) {
        $brightness = Get-AppWindowBrightness
        Test-Check "${name}: it shows the dark theme of the settings it kept" (($brightness -ge 0) -and ($brightness -lt 100)) "brightness $brightness"
    }
    Test-Check "${name}: it reads the settings it kept" ((-not (Test-Path (Join-Path $dataFolder 'settings.corrupt.json'))) -and ((Get-HostLog) -notmatch "settings file can't be read"))
    # The checks run-checks.ps1 makes after each group, before the uninstall removes the logs.
    Test-GroupLogs "Upgrade, $name" $scopeResults

    # The uninstall removes it all.
    $code = Invoke-Setup @('/x', "`"$msi`"") "uninstall-$($scope.Key).log"
    Test-Check "${name}: uninstall" ($code -eq 0) "exit code $code"
    Test-Check "${name}: no entry in Settings > Apps" (@(Get-InstalledProducts).Count -eq 0)
    $left = @(Get-ChildItem $folder -Recurse -File -Force -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName.Substring($folder.Length + 1) })
    Test-Check "${name}: no files left in the install folder" ($left.Count -eq 0) "left: $($left.Count)$(if ($left) { ', ' + (($left | Select-Object -First 5) -join ', ') })"
    Test-Check "${name}: the settings and logs are removed" (-not (Test-Path $dataFolder)) "left: $((Get-ChildItem $dataFolder -Force -Recurse -Name -ErrorAction SilentlyContinue) -join ', ')"
    Test-Check "${name}: the startup entry is removed" (-not (Get-ItemProperty $scope.RunKey -Name PCCompanion -ErrorAction SilentlyContinue))
    Test-Check "${name}: the Start menu shortcut is removed" (-not (Test-Path $scope.Shortcut))
    if ($scope.Key -eq 'machine') {
        Test-Check "${name}: %ProgramData%\PCCompanion is removed" (-not (Test-Path (Join-Path $env:ProgramData 'PCCompanion')))
    }
}
