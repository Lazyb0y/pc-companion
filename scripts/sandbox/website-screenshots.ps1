<#
.SYNOPSIS
Takes the website's screenshots of the settings app inside Windows Sandbox. Started by
scripts\website-screenshots.ps1; don't run it on your own PC: it installs PC Companion, changes its
settings and shuts Windows down at the end.

.DESCRIPTION
Inputs:  C:\Test\msi\PCCompanion-*.msi and C:\Test\openssh\OpenSSH-*.zip (read-only).
Outputs: C:\Test\results: <page>-light.png and <page>-dark.png for each page in $pages, report.txt
         with a PASS or FAIL line per step, and done.txt when finished.

Installs PC Companion just for the current user, turns its features on, and saves each page of the
settings app in the light and dark themes, on a plain desktop: Home as the whole window, the other
pages cropped to the page itself. When a release adds a feature, add its page to $pages and turn it
on in $features. Display Profiles isn't among them: Windows Sandbox is a remote session, where its
page says profiles aren't available, so its screenshot is taken on a PC; see
docs\development\website.md.
#>

$ErrorActionPreference = 'Continue'
. (Join-Path $PSScriptRoot 'common.ps1')
New-Item -ItemType Directory -Force -Path $results | Out-Null
Set-Content -Path $report -Value "PC Companion website screenshots - $(Get-Date -Format o)" -Encoding utf8

# The pages, by their names in the navigation pane, and the features' settings: an action for each
# corner and two edges, with a key and a wheel action for one corner, apps with a language, a
# shortcut or the tray, shortcuts and mouse buttons, title-bar clicks, window rules, a picture for
# each part of the day, rules, profiles, drives and two servers, so the pages show what the features
# can do. %USERPROFILE% stands for the user's folder, and %HOSTKEY% for the test SFTP server's key.
$pages = 'Home', 'Hot Corners & Edges', 'Lock Keys', 'Input Language per App', 'Shortcuts & Mouse Buttons', 'Launcher Actions', 'App Windows', 'Minimize to Tray', 'Hide Apps', 'Drop-down Apps', 'Window Tabs', 'Window Rules', 'Window Shading', 'Title Bar Actions', 'End App', 'System Meters', 'Dynamic Wallpaper', 'Clipboard Actions', 'Middle-Click Paste', 'Network Profiles', 'Folder Rules', 'Drive Actions', 'Remote Folders', 'General'
$features = @'
"hotCorners": {
    "enabled": true,
    "topLeft": { "action": "TaskView", "key": "None", "wheel": "Volume" },
    "topRight": { "action": "KeepDisplaysOn", "key": "None" },
    "bottomLeft": { "action": "ShowDesktop", "key": "None" },
    "bottomRight": { "action": "Lock", "key": "Control" },
    "top": { "action": "Search", "key": "None" },
    "left": { "action": "PreviousDesktop", "key": "None" },
    "right": { "action": "NextDesktop", "key": "None" },
    "activationDelayMilliseconds": 150,
    "ignoreFullScreenApps": true
},
"lockKeys": { "enabled": true },
"shortcutsAndMouseButtons": {
    "enabled": true,
    "triggers": [
        { "action": { "feature": "hideApps", "id": "hideOthers" }, "shortcut": { "modifiers": [ "Control", "Alt" ], "key": "KeyH" } },
        { "action": { "feature": "windowShading", "id": "rollUp" }, "shortcut": { "modifiers": [ "Control", "Alt" ], "key": "KeyR" } },
        { "action": { "feature": "windowTabs", "id": "nextTab" }, "mouseButton": { "button": "Forward", "modifiers": [] } },
        { "action": { "feature": "endApp", "id": "chooseApp" }, "mouseButton": { "button": "Middle", "modifiers": [ "Windows" ] } }
    ]
},
"launcherActions": { "enabled": true },
"inputLanguagePerApp": {
    "enabled": true,
    "apps": [
        { "name": "Microsoft Edge", "program": "C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe", "inputMethod": "0407:00000407" },
        { "name": "Windows PowerShell", "program": "C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe", "inputMethod": "0409:00000409" }
    ]
},
"appWindows": { "enabled": true, "shortcut": "AltAboveTab", "includeMinimized": false },
"minimizeToTray": {
    "enabled": true,
    "minimizedApps": [ { "name": "Task Manager", "program": "C:\\Windows\\System32\\Taskmgr.exe" } ]
},
"hideApps": { "enabled": true },
"dropDownApps": {
    "enabled": true,
    "apps": [
        { "name": "Windows PowerShell", "program": "C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe", "shortcut": "WindowsControlAboveTab" },
        { "name": "Microsoft Edge", "program": "C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe", "shortcut": "WindowsControlAlt1" }
    ]
},
"windowTabs": { "enabled": true },
"windowRules": {
    "enabled": true,
    "rules": [
        { "name": "PowerShell on the right", "app": { "name": "Windows PowerShell", "program": "C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe" }, "place": { "which": "RightHalf" } },
        { "name": "Edge maximized", "app": { "name": "Microsoft Edge", "program": "C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe" }, "open": "Maximized" },
        { "name": "Task Manager on top", "app": { "name": "Task Manager", "program": "C:\\Windows\\System32\\Taskmgr.exe" }, "onTop": true, "opacity": { "percent": 90 } }
    ]
},
"windowShading": { "enabled": true, "hover": { "enabled": true } },
"titleBarActions": {
    "enabled": true,
    "middleClick": "Minimize",
    "shiftMiddleClick": "MinimizeToTray",
    "controlMiddleClick": "SendToBack",
    "wheel": "None",
    "controlWheel": "Opacity",
    "excludedApps": [ { "name": "Firefox", "program": "C:\\Program Files\\Mozilla Firefox\\firefox.exe" } ]
},
"endApp": { "enabled": true, "shortcut": "ControlAltEscape" },
"systemMeters": { "enabled": true },
"dynamicWallpaper": {
    "enabled": true,
    "changeWith": "Sun",
    "location": "TimeZone",
    "fit": "Fill",
    "eachDisplay": false,
    "displays": [],
    "sun": {
        "sunrise": { "picture": "%USERPROFILE%\\Pictures\\Wallpapers\\Sunrise.jpg" },
        "day": { "picture": "%USERPROFILE%\\Pictures\\Wallpapers\\Day.jpg" },
        "sunset": { "picture": "%USERPROFILE%\\Pictures\\Wallpapers\\Sunset.jpg" },
        "night": { "picture": "%USERPROFILE%\\Pictures\\Wallpapers\\Night.jpg" }
    }
},
"clipboardActions": {
    "enabled": true,
    "selectedText": true,
    "openLinks": true,
    "rules": [
        { "name": "Track the parcel", "pattern": "1Z[0-9A-Z]{16}", "matchCase": false, "action": "OpenAddress", "address": "https://tracking.example.com/?number={text}" },
        { "name": "Open in a private window", "pattern": "https?://\\S+", "matchCase": false, "action": "RunProgram", "program": "C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe", "arguments": "--inprivate {text}" }
    ]
},
"middleClickPaste": {
    "enabled": true,
    "excludedApps": [ { "name": "Firefox", "program": "C:\\Program Files\\Mozilla Firefox\\firefox.exe" } ]
},
"networkProfiles": {
    "enabled": true,
    "profiles": [
        { "name": "Office", "proxy": { "autoDetect": false, "useScript": false, "scriptAddress": "", "useServer": true, "server": "proxy.example.com:8080", "exceptions": ["*.example.com", "10.*"], "bypassLocal": true } },
        { "name": "Home", "proxy": { "autoDetect": true, "useScript": false, "scriptAddress": "", "useServer": false, "server": "", "exceptions": [], "bypassLocal": false } }
    ]
},
"folderRules": {
    "enabled": true,
    "folders": [
        {
            "path": "%USERPROFILE%\\Downloads",
            "rules": [
                { "name": "Installers", "extensions": ["exe", "msi"], "action": "Move", "destination": "%USERPROFILE%\\Downloads\\Installers", "ifExists": "AddNumber" },
                { "name": "Invoices", "names": ["invoice*"], "extensions": ["pdf"], "action": "Move", "destination": "%USERPROFILE%\\Documents\\Invoices\\{year}", "ifExists": "AddNumber" },
                { "name": "Photos", "extensions": ["jpg", "png"], "action": "Copy", "destination": "%USERPROFILE%\\Pictures\\Downloaded", "ifExists": "Skip" }
            ]
        }
    ]
},
"driveActions": {
    "enabled": true,
    "drives": [
        {
            "name": "Camera cards",
            "kind": "CameraCards",
            "whenConnected": "Act",
            "ejectWhenDone": true,
            "actions": [
                { "action": "Import", "from": "DCIM", "extensions": ["jpg", "jpeg", "heic", "heif", "png", "dng", "cr2", "cr3", "crw", "nef", "nrw", "arw", "srf", "sr2", "raf", "orf", "rw2", "pef", "srw", "x3f", "3fr", "iiq", "mp4", "mov", "m4v", "avi", "mts", "m2ts", "3gp", "mpg"], "destination": "%USERPROFILE%\\Pictures\\{year}\\{month}", "ifExists": "AddNumber" }
            ]
        },
        {
            "name": "Backup drive",
            "kind": "Drive",
            "id": "5f0c9a0e3b1d4c7e9a2f6b8d1c3e5a7f",
            "volumeSerial": "3f9a1c0e7b2d4a6c",
            "hardwareSerial": "a1b2c3d4e5f60718",
            "whenConnected": "Ask",
            "ejectWhenDone": true,
            "actions": [
                { "action": "BackUp", "folders": ["%USERPROFILE%\\Documents", "%USERPROFILE%\\Pictures"], "destination": "Backup" }
            ]
        }
    ]
},
"remoteFolders": {
    "enabled": true,
    "servers": [
        { "id": "7d3f0c2a9b4e4f1a8c6d2e5b1a9f0c31", "name": "Projects", "protocol": "Sftp", "host": "files.example.com", "port": 22, "userName": "sam", "signIn": "Key", "keyFile": "%USERPROFILE%\\.ssh\\id_ed25519", "remoteFolder": "/projects", "folder": "%USERPROFILE%\\Remote Folders\\Projects", "hostKey": { "type": "ssh-ed25519", "sha256": "%HOSTKEY%" } },
        { "id": "2b8e6f1d4c7a4e9b9f3a5c0d8e1b7a62", "name": "Photos", "protocol": "Sftp", "host": "files.example.com", "port": 22, "userName": "sam", "signIn": "Key", "keyFile": "%USERPROFILE%\\.ssh\\id_ed25519", "remoteFolder": "/photos", "folder": "%USERPROFILE%\\Remote Folders\\Photos", "hostKey": { "type": "ssh-ed25519", "sha256": "%HOSTKEY%" } }
    ]
}
'@
$features = $features.Replace('%USERPROFILE%', $env:USERPROFILE.Replace('\', '\\'))

# The desktop's gray, from 0 to 255: the window's Mica backdrop takes its tint from the desktop
# behind it, so a plain gray one leaves it neutral in both themes, without the colors of the
# Sandbox's wallpaper.
$desktopGray = 128

# Below the last part of a page that's in view whole, a feature's screenshot keeps the page's own
# margin, so it ends between parts rather than cutting one off.
$pageMargin = 24

# The size of the window without its invisible resize borders, as on the website, and how far from
# the screen's top and left it goes, so that the taskbar doesn't cover its bottom.
$width = 1086
$height = 736
$windowTop = 20
$windowLeft = 40

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class Frame {
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
    [DllImport("dwmapi.dll")] private static extern int DwmGetWindowAttribute(IntPtr window, int attribute, out RECT value, int size);

    // The window's visible bounds, without its invisible resize borders (DWMWA_EXTENDED_FRAME_BOUNDS).
    public static RECT Bounds(IntPtr window) {
        RECT rect;
        DwmGetWindowAttribute(window, 9, out rect, Marshal.SizeOf(typeof(RECT)));
        return rect;
    }
}
public static class Desktop {
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern bool SystemParametersInfo(uint action, uint param, string value, uint flags);
    [DllImport("user32.dll")] public static extern bool SetSysColors(int count, int[] elements, int[] colors);
}
'@

# Takes the Sandbox's wallpaper away and makes the desktop plain gray (COLOR_DESKTOP), saved for the
# user and announced to open windows (SPI_SETDESKWALLPAPER with SPIF_UPDATEINIFILE and
# SPIF_SENDCHANGE).
function Set-PlainDesktop {
    Set-ItemProperty 'HKCU:\Control Panel\Colors' -Name Background -Value "$desktopGray $desktopGray $desktopGray"
    $colored = [Desktop]::SetSysColors(1, @(1), @($desktopGray * 0x010101))
    $cleared = [Desktop]::SystemParametersInfo(0x0014, 0, '', 3)
    Test-Check "the desktop is plain gray ($desktopGray)" ($colored -and $cleared)
}

# Sizes the settings window so that it's $width x $height without its borders: the borders' size
# is known only once the window is shown.
function Set-WindowSize {
    $handle = [IntPtr] (Get-AppWindow).Current.NativeWindowHandle
    $outerWidth = $width
    $outerHeight = $height
    for ($attempt = 0; $attempt -lt 2; $attempt++) {
        [void] [Win32]::MoveWindow($handle, $windowLeft, $windowTop, $outerWidth, $outerHeight, $true)
        Start-Sleep -Milliseconds 800
        $frame = [Frame]::Bounds($handle)
        $outerWidth += $width - ($frame.Right - $frame.Left)
        $outerHeight += $height - ($frame.Bottom - $frame.Top)
    }
    [void] [Win32]::SetForegroundWindow($handle)
}

# Saves the settings window, without its borders, to $Name.png.
function Save-Window([string] $Name) {
    $frame = [Frame]::Bounds([IntPtr] (Get-AppWindow).Current.NativeWindowHandle)
    $frameWidth = $frame.Right - $frame.Left
    $frameHeight = $frame.Bottom - $frame.Top
    $bitmap = New-Object System.Drawing.Bitmap $frameWidth, $frameHeight
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.CopyFromScreen($frame.Left, $frame.Top, 0, 0, (New-Object System.Drawing.Size $frameWidth, $frameHeight))
    $bitmap.Save((Join-Path $results "$Name.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    Test-Check "$Name isn't blank" (Test-Drawn $bitmap) 'keep the Sandbox window visible until it closes'
    $graphics.Dispose()
    $bitmap.Dispose()
    Test-Check "$Name is $width x $height" (($frameWidth -eq $width) -and ($frameHeight -eq $height)) "$frameWidth x $frameHeight"
}

# Whether a screenshot shows something: the Sandbox draws nothing while its window is minimized or
# hidden on the PC, so its screenshots come out one plain color.
function Test-Drawn($Bitmap) {
    $first = $Bitmap.GetPixel(0, 0)
    for ($x = 0; $x -lt $Bitmap.Width; $x += 20) {
        for ($y = 0; $y -lt $Bitmap.Height; $y += 20) {
            if ($Bitmap.GetPixel($x, $y) -ne $first) { return $true }
        }
    }
    return $false
}

# Adds the top and bottom of each element inside $Element that has none of its own, such as a text or
# a box, and starts above $Bottom, to $List.
function Add-Leaves($Element, [System.Collections.ArrayList] $List, [int] $Bottom, [int] $Depth = 0) {
    $walker = [System.Windows.Automation.TreeWalker]::ControlViewWalker
    $child = $walker.GetFirstChild($Element)
    if (-not $child -or $Depth -ge 10) {
        $rect = $Element.Current.BoundingRectangle
        if (-not $rect.IsEmpty -and $rect.Top -lt $Bottom) { [void] $List.Add(@([int] $rect.Top, [int] $rect.Bottom)) }
        return
    }
    while ($child) {
        Add-Leaves $child $List $Bottom ($Depth + 1)
        $child = $walker.GetNextSibling($child)
    }
}

# Saves the page itself, right of the navigation pane and below the title bar, to $Name.png: down to
# the last part of the page that's in view whole, such as a card, and $pageMargin of background
# below it. Where the next part starts sooner, the margin repeats the last row of background before
# it. The page is the window's largest scroll viewer, and its parts are its children.
function Save-Page([string] $Name) {
    $window = Get-AppWindow
    $condition = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ClassNameProperty, 'ScrollViewer')
    $viewer = @($window.FindAll([System.Windows.Automation.TreeScope]::Descendants, $condition)) |
        Where-Object { -not $_.Current.BoundingRectangle.IsEmpty } |
        Sort-Object { $_.Current.BoundingRectangle.Width * $_.Current.BoundingRectangle.Height } -Descending |
        Select-Object -First 1
    if (-not $viewer) {
        Test-Check "$Name`: the page is found" $false
        return
    }
    # The page as far as it's on screen: its scroll viewer can reach below the window, and the
    # taskbar covers the bottom of the screen.
    $area = $viewer.Current.BoundingRectangle
    $frame = [Frame]::Bounds([IntPtr] $window.Current.NativeWindowHandle)
    $left = [int] $area.Left
    $top = [int] $area.Top
    $right = [int] $area.Right
    $bottom = [int] (@($area.Bottom, $frame.Bottom, $workArea.Bottom) | Measure-Object -Minimum).Minimum

    $parts = @()
    $runsOn = $null
    $walker = [System.Windows.Automation.TreeWalker]::ControlViewWalker
    $child = $walker.GetFirstChild($viewer)
    while ($child) {
        $rect = $child.Current.BoundingRectangle
        if (-not $rect.IsEmpty -and $rect.Top -lt $bottom -and $child.Current.ControlType -ne [System.Windows.Automation.ControlType]::ScrollBar) {
            $parts += , @([int] $rect.Top, [int] $rect.Bottom)
            if (-not $runsOn -and $rect.Bottom -ge $bottom - 1) { $runsOn = $child }
        }
        $child = $walker.GetNextSibling($child)
    }
    # A part that goes on below the page's view reports only what's in view, so it seems to end at
    # the view's last row: only a part that ends above that is whole.
    $whole = @($parts | Where-Object { $_[1] -lt $bottom - 1 } | ForEach-Object { $_[1] })
    # Where the whole parts end in the top half of the view, as when a card of settings is taller
    # than the view, the screenshot goes down to the last whole element of the part that goes on,
    # such as a box, instead.
    if ($runsOn -and (($whole.Count -eq 0) -or (($whole | Measure-Object -Maximum).Maximum - $top -lt ($bottom - $top) / 2))) {
        $inside = New-Object System.Collections.ArrayList
        foreach ($part in $parts) { if ($part[1] -lt $bottom - 1) { [void] $inside.Add($part) } }
        Add-Leaves $runsOn $inside $bottom
        $parts = $inside.ToArray()
        $whole = @($parts | Where-Object { $_[1] -lt $bottom - 1 } | ForEach-Object { $_[1] })
        Write-Report "[NOTE] $Name`: a part is taller than the view, so the screenshot ends inside it."
    }
    if ($whole.Count -eq 0) {
        Test-Check "$Name`: a part of the page is in view whole" $false "$($parts.Count) parts"
        return
    }
    $end = [int] ($whole | Measure-Object -Maximum).Maximum
    $cut = @($parts | Where-Object { ($_[0] -lt $end) -and ($_[1] -gt $end) })
    Test-Check "$Name`: the screenshot ends between parts" ($cut.Count -eq 0) "$($parts.Count) parts, the last whole one ends at $($end - $top)"
    if ($cut.Count -gt 0) { return }
    $next = [int] (@($parts | Where-Object { $_[0] -ge $end } | ForEach-Object { $_[0] }) + $bottom | Measure-Object -Minimum).Minimum
    $background = [math]::Min($pageMargin, $next - $end)

    $shotWidth = $right - $left
    $shotHeight = $end - $top + $pageMargin
    $copied = $end - $top + $background
    $bitmap = New-Object System.Drawing.Bitmap $shotWidth, $shotHeight
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.CopyFromScreen($left, $top, 0, 0, (New-Object System.Drawing.Size $shotWidth, $copied))
    for ($y = $copied; $y -lt $shotHeight; $y++) {
        $graphics.CopyFromScreen($left, $top + $copied - 1, 0, $y, (New-Object System.Drawing.Size $shotWidth, 1))
    }
    # Inside a part, the next element can start right below the last whole one: then the margin
    # repeats that element's last row, which must be plain background, as its edge often is.
    $plain = (Get-Difference $bitmap 40 ($shotWidth - 41) ($copied - 1) ($copied - 1) -Reference 40) -lt 0.05
    $bitmap.Save((Join-Path $results "$Name.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    Test-Check "$Name isn't blank" (Test-Drawn $bitmap) 'keep the Sandbox window visible until it closes'
    $graphics.Dispose()
    $bitmap.Dispose()
    Test-Check "$Name is the page, $shotWidth x $shotHeight" ((($background -ge 1) -or $plain) -and ($shotWidth -ge 700) -and ($shotHeight -ge 300)) "$background rows of background below the last part, then a plain row: $plain"
}

# Keeps the pointer off the window, so nothing shows as hovered, and out of the corners.
function Move-PointerAside { [void] (Move-Pointer ($screen.Width - 20) ([int] ($screen.Height / 2))) }

# The settings window as it is on screen, without its borders, for the checks of Home below.
function Get-WindowPicture {
    $frame = [Frame]::Bounds([IntPtr] (Get-AppWindow).Current.NativeWindowHandle)
    $bitmap = New-Object System.Drawing.Bitmap ($frame.Right - $frame.Left), ($frame.Bottom - $frame.Top)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.CopyFromScreen($frame.Left, $frame.Top, 0, 0, $bitmap.Size)
    $graphics.Dispose()
    return $bitmap
}

# How much a picture's pixels differ, from 0 to 1 in brightness, at most: those of columns $From to
# $To from column $Reference's in each row, or with $Row, from row $Row's in each column.
function Get-Difference($Bitmap, [int] $From, [int] $To, [int] $Top, [int] $Bottom, [int] $Reference = -1, [int] $Row = -1) {
    $most = 0.0
    for ($x = $From; $x -le $To; $x++) {
        for ($y = $Top; $y -le $Bottom; $y++) {
            $other = if ($Row -ge 0) { $Bitmap.GetPixel($x, $Row) } else { $Bitmap.GetPixel($Reference, $y) }
            $most = [math]::Max($most, [math]::Abs([double] $Bitmap.GetPixel($x, $y).GetBrightness() - [double] $other.GetBrightness()))
        }
    }
    return $most
}

# After a key press, such as the Num Lock the Sandbox takes from the PC, WinUI outlines the focused
# item, Home in the navigation pane, in the window's screenshot. A click takes the outline away but
# leaves the page's scroll bar showing, so instead the settings app starts again, whose new window
# hasn't seen the key. Left of the item, the outline's edge is the only thing that differs from the
# pane below the item, column by column, since the window's border runs down the first column.
function Test-FocusOutline {
    $bitmap = Get-WindowPicture
    $edge = Get-Difference $bitmap 0 4 80 109 -Row 130
    $bitmap.Dispose()
    return $edge -gt 0.25
}

# WinUI shows thin scroll bars for a few seconds at times, such as after the window opens: the
# page's at its right edge and the pane's at its own. They show when their columns differ from the
# background beside them.
function Test-ScrollBars {
    $bitmap = Get-WindowPicture
    $page = Get-Difference $bitmap ($bitmap.Width - 8) ($bitmap.Width - 4) 50 300 -Reference ($bitmap.Width - 16)
    $pane = Get-Difference $bitmap 314 317 50 300 -Reference 310
    $bitmap.Dispose()
    return [math]::Max($page, $pane) -gt 0.15
}
function Restart-SettingsApp {
    Get-Process -Name 'PCCompanion' -ErrorAction SilentlyContinue | Stop-Process -Force
    [void] (Wait-Until { -not (Get-AppWindow) } 10)
    Start-Process $appExe
    [void] (Wait-Until { Get-AppWindow })
    Start-Sleep -Seconds 4
    Set-WindowSize
    [void] (Show-Page 'Home')
    Move-PointerAside
    Start-Sleep -Seconds 3
}

# Waits until no Lock Keys or Input Language per App notice is on screen, such as one for Num Lock,
# which the Sandbox can turn on to match the PC, so none shows in a screenshot.
function Wait-NoNotice {
    $gone = Wait-Until {
        $notice = [Win32]::FindWindow('PCCompanion.LockKeys', [NullString]::Value)
        ($notice -eq [IntPtr]::Zero) -or -not [Win32]::IsWindowVisible($notice)
    } 10
    if (-not $gone) { Test-Check 'no notice is on screen' $false }
}

Write-Report (& (Join-Path $PSScriptRoot 'smart-app-control.ps1') Off)
$graphics = [System.Drawing.Graphics]::FromHwnd([IntPtr]::Zero)
$scale = $graphics.DpiX / 96
$graphics.Dispose()
Test-Check 'the display is at 100% scaling' ($scale -eq 1) "$($screen.Width) x $($screen.Height) at $($scale * 100)%"
$workArea = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
Test-Check 'the window fits on the display, above the taskbar' (($workArea.Right -ge $windowLeft + $width + 40) -and ($workArea.Bottom -ge $windowTop + $height)) "$($screen.Width) x $($screen.Height), the taskbar from $($workArea.Bottom)"

Set-PlainDesktop

# English and German input methods, for Input Language per App's apps, and the folders Folder
# Rules' destinations name, so its page shows no warnings.
$languages = New-WinUserLanguageList en-US
$languages.Add('de-DE')
Set-WinUserLanguageList $languages -Force
$tags = @(Get-WinUserLanguageList | ForEach-Object { $_.LanguageTag })
Test-Check 'the user has English and German input methods' (($tags -contains 'en-US') -and ($tags -contains 'de-DE')) ($tags -join ', ')
foreach ($folder in 'Downloads\Installers', 'Documents\Invoices', 'Pictures\Downloaded') {
    New-Item -ItemType Directory -Force -Path (Join-Path $env:USERPROFILE $folder) | Out-Null
}

# Dynamic Wallpaper's pictures: a sky, hills and the sun or the moon, in grays only, since the
# desktop shows the one in use and a colored one would tint the window's backdrop. Day's averages
# about the desktop's gray, and its sun is where the window covers it, since the window's thin
# border shows the desktop behind it. The Sandbox takes the PC's time zone, which Dynamic
# Wallpaper's page names, so it's set to London's first.
& tzutil.exe /s 'GMT Standard Time'
Test-Check 'the time zone is London''s' ((& tzutil.exe /g) -eq 'GMT Standard Time') (& tzutil.exe /g)
function New-Wallpaper([string] $Name, [int] $SkyTop, [int] $SkyBottom, [int] $Hills, [int] $Light, [double] $X, [double] $Y, [int] $Radius, [switch] $Night) {
    $pictureWidth = 1600
    $pictureHeight = 900
    $bitmap = New-Object System.Drawing.Bitmap $pictureWidth, $pictureHeight
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $gray = { param([int] $Value) [System.Drawing.Color]::FromArgb($Value, $Value, $Value) }
    $sky = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.Point 0, 0), (New-Object System.Drawing.Point 0, $pictureHeight), (& $gray $SkyTop), (& $gray $SkyBottom)
    $graphics.FillRectangle($sky, 0, 0, $pictureWidth, $pictureHeight)
    $bright = New-Object System.Drawing.SolidBrush (& $gray $Light)
    if ($Night) {
        foreach ($star in @(@(180, 120), @(420, 70), @(640, 190), @(860, 90), @(1340, 160), @(1480, 60), @(300, 300), @(1000, 260))) {
            $graphics.FillEllipse($bright, $star[0], $star[1], 5, 5)
        }
    }
    $graphics.FillEllipse($bright, [int] ($X * $pictureWidth - $Radius), [int] ($Y * $pictureHeight - $Radius), 2 * $Radius, 2 * $Radius)
    if ($Night) {
        $shade = New-Object System.Drawing.SolidBrush (& $gray ([int] ($SkyTop + ($SkyBottom - $SkyTop) * $Y)))
        $graphics.FillEllipse($shade, [int] ($X * $pictureWidth - $Radius + 0.45 * $Radius), [int] ($Y * $pictureHeight - $Radius - 0.2 * $Radius), 2 * $Radius, 2 * $Radius)
        $shade.Dispose()
    }
    $far = New-Object System.Drawing.SolidBrush (& $gray ([math]::Min(255, $Hills + 25)))
    $near = New-Object System.Drawing.SolidBrush (& $gray $Hills)
    $graphics.FillEllipse($far, 700, 560, 1300, 700)
    $graphics.FillEllipse($near, -300, 620, 1400, 700)
    $path = Join-Path $env:USERPROFILE "Pictures\Wallpapers\$Name.jpg"
    $bitmap.Save($path, [System.Drawing.Imaging.ImageFormat]::Jpeg)
    foreach ($item in $sky, $bright, $far, $near, $graphics, $bitmap) { $item.Dispose() }
    return $path
}
New-Item -ItemType Directory -Force -Path (Join-Path $env:USERPROFILE 'Pictures\Wallpapers') | Out-Null
$wallpapers = @(
    (New-Wallpaper 'Sunrise' 95 165 80 225 0.3 0.66 80),
    (New-Wallpaper 'Day' 120 150 100 235 0.25 0.22 70),
    (New-Wallpaper 'Sunset' 100 170 75 215 0.76 0.64 85),
    (New-Wallpaper 'Night' 45 80 30 215 0.7 0.26 60 -Night)
)
Test-Check 'Dynamic Wallpaper''s pictures are made' (@($wallpapers | Where-Object { Test-Path $_ }).Count -eq 4) ($wallpapers -join ', ')

# Remote Folders' servers: a test SFTP server in this Sandbox, OpenSSH for Windows from
# C:\Test\openssh, as files.example.com. Its user signs in with a key, and sees only C:\SFTP, with
# a projects and a photos folder. Windows Sandbox can't register Remote Folders' folders on its own
# C: drive, so they're on a virtual disk, as in the RemoteFolders checks.
$sftpWork = 'C:\SftpServer'
New-Item -ItemType Directory $sftpWork -Force | Out-Null
$zip = Get-ChildItem 'C:\Test\openssh' -Filter 'OpenSSH-*.zip' -ErrorAction SilentlyContinue | Select-Object -First 1
if ($zip) {
    Expand-Archive $zip.FullName 'C:\OpenSSH' -Force
    $openSsh = (Get-ChildItem 'C:\OpenSSH' -Filter 'install-sshd.ps1' -Recurse | Select-Object -First 1).DirectoryName
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $openSsh 'install-sshd.ps1') | Out-Null
    $keygen = Join-Path $openSsh 'ssh-keygen.exe'
    net user sam ('Sf1!' + [guid]::NewGuid().ToString('N').Substring(0, 10)) /add | Out-Null
    foreach ($folder in 'projects\Website', 'projects\Budget', 'photos\2026') {
        New-Item -ItemType Directory -Force -Path (Join-Path 'C:\SFTP' $folder) | Out-Null
    }
    [IO.File]::WriteAllText('C:\SFTP\projects\Plan.txt', "Plan`r`n")
    [IO.File]::WriteAllText('C:\SFTP\projects\Budget\Budget.csv', "Item,Cost`r`n")
    icacls 'C:\SFTP' /grant 'sam:(OI)(CI)M' /T | Out-Null
    $sshFolder = Join-Path $env:USERPROFILE '.ssh'
    New-Item -ItemType Directory -Force -Path $sshFolder | Out-Null
    & $keygen -t ed25519 -f (Join-Path $sshFolder 'id_ed25519') -N '""' -q
    Start-Service sshd
    $authorized = 'C:\ProgramData\ssh\sam_authorized_keys'
    Get-Content (Join-Path $sshFolder 'id_ed25519.pub') | Set-Content $authorized -Encoding ascii
    icacls $authorized /inheritance:r /grant 'SYSTEM:F' /grant 'Administrators:F' /grant 'sam:R' | Out-Null
    $sshdConfig = 'C:\ProgramData\ssh\sshd_config'
    Set-Content $sshdConfig ("PerSourcePenaltyExemptList 127.0.0.1,::1`r`n" + (Get-Content $sshdConfig -Raw)) -Encoding ascii
    Add-Content $sshdConfig "`r`nMatch User sam`r`n    AuthorizedKeysFile __PROGRAMDATA__/ssh/sam_authorized_keys`r`n    ChrootDirectory C:\SFTP`r`n    ForceCommand internal-sftp`r`n"
    Restart-Service sshd
    Add-Content (Join-Path $env:WINDIR 'System32\drivers\etc\hosts') "`r`n127.0.0.1 files.example.com`r`n" -Encoding ascii
    $line = & $keygen -lf 'C:\ProgramData\ssh\ssh_host_ed25519_key.pub' -E sha256
    $fingerprint = if ($line -match 'SHA256:(\S+)') { $Matches[1] } else { '' }
}
Test-Check 'the test SFTP server runs' ($zip -and ((Get-Service sshd -ErrorAction SilentlyContinue).Status -eq 'Running') -and $fingerprint) "OpenSSH from $($zip.Name)"
$features = $features.Replace('%HOSTKEY%', $fingerprint)
$remoteFolders = Join-Path $env:USERPROFILE 'Remote Folders'
New-Item -ItemType Directory $remoteFolders -Force | Out-Null
Set-Content "$sftpWork\disk.txt" "create vdisk file=$sftpWork\remote-folders.vhdx maximum=1024 type=expandable`r`nselect vdisk file=$sftpWork\remote-folders.vhdx`r`nattach vdisk`r`ncreate partition primary`r`nformat fs=ntfs quick label=RemoteFolders`r`nassign mount=`"$remoteFolders`"`r`n" -Encoding ascii
$diskpart = diskpart /s "$sftpWork\disk.txt" | Out-String
Test-Check 'Remote Folders is on an NTFS virtual disk' ($diskpart -match 'successfully assigned') ($diskpart -replace '\s+', ' ')

$code = (Start-Process msiexec.exe -ArgumentList @('/i', "`"$msi`"", '/qn', 'ALLUSERS=2', 'MSIINSTALLPERUSER=1', '/l*v', "`"$results\install.log`"") -Wait -PassThru).ExitCode
Test-Check 'install for the current user' ($code -eq 0) "exit code $code"

foreach ($theme in 'Light', 'Dark') {
    Stop-All
    Write-Settings "{ ""schemaVersion"": 1, ""general"": { ""theme"": ""$theme"" }, ""features"": { $features } }"
    Start-Sleep -Seconds 2
    # The pointer stays off the window from the start: once it has crossed the page, the page keeps
    # showing its scroll bar.
    Move-PointerAside
    Start-Process $appExe
    Test-Check "$theme`: the settings window opens" ([bool] (Wait-Until { Get-AppWindow }))
    Start-Sleep -Seconds 4
    Set-WindowSize
    # Home shows the whole window, with the navigation pane; the other pages show only the page,
    # which stays the same when a release adds a feature to the pane.
    foreach ($page in $pages) {
        Test-Check "$theme`: show $page" (Show-Page $page)
        Move-PointerAside
        Start-Sleep -Seconds 3
        Wait-NoNotice
        # Named as scripts\website-screenshots.ps1 expects: Hot Corners & Edges is hot-corners-edges.
        $name = "$($page.ToLowerInvariant() -replace '[^a-z0-9]+', '-')-$($theme.ToLowerInvariant())"
        if ($page -eq 'Remote Folders') {
            # Once the folders are registered, as when the settings app starts again for the next
            # theme, a server connects only when its folder is opened.
            foreach ($server in 'Projects', 'Photos') { [void] (Get-ChildItem (Join-Path $remoteFolders $server) -ErrorAction SilentlyContinue) }
            $connected = Wait-Until {
                $text = @(Get-WindowText | ForEach-Object { $_ -replace "[‎‏‪-‮]", '' })
                ($text -contains 'Projects, Connected') -and ($text -contains 'Photos, Connected')
            } 60
            Test-Check "$theme`: Remote Folders' servers are connected" $connected
        }
        if ($page -eq 'Home') {
            for ($try = 1; ($try -le 3) -and (Test-FocusOutline); $try++) {
                Write-Report "[NOTE] $theme`: the settings window outlines Home after a key press, so the settings app starts again."
                Restart-SettingsApp
            }
            Test-Check "$theme`: Home has no focus outline" (-not (Test-FocusOutline))
            Test-Check "$theme`: Home shows no scroll bars" (Wait-Until { -not (Test-ScrollBars) } 15)
            Save-Window $name
        } else {
            Save-Page $name
        }
    }
}

Stop-All
Write-Report "finished $(Get-Date -Format o)"
Set-Content -Path (Join-Path $results 'done.txt') -Value 'done'
shutdown.exe /s /t 5
