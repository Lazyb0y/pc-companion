<#
.SYNOPSIS
Keeps OpenSSH for Windows for this PC's architecture in a folder, for a test SFTP server in Windows
Sandbox, and returns the zip's path.

.DESCRIPTION
Used by sandbox-test.ps1, for the groups with a "# Needs: OpenSSH" line, and by
website-screenshots.ps1, for Remote Folders' page. They map the folder into the Sandbox as
C:\Test\openssh, read-only, and the Sandbox still has no networking.

The release is pinned here. The zip is downloaded from GitHub the first time, and kept and used only
if its SHA-256 is the one expected.

.PARAMETER Folder
The folder that keeps the zip, such as TestResults\openssh.

.PARAMETER Platform
The architecture of this PC and so of the Sandbox: x64 or ARM64.

.PARAMETER For
What needs it, for the message while it's downloaded.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $Folder,
    [Parameter(Mandatory)] [ValidateSet('x64', 'ARM64')] [string] $Platform,
    [string] $For = 'the test SFTP server'
)

$ErrorActionPreference = 'Stop'
$release = 'https://github.com/PowerShell/Win32-OpenSSH/releases/download/10.4.0.0p1-Preview'
$zip = if ($Platform -eq 'ARM64') {
    @{ Name = 'OpenSSH-ARM64.zip'; Sha256 = 'D2B1928225479FEC9E0C938F527FDB5ED676446CCA1BBCC5AF84ACA1F272842E' }
} else {
    @{ Name = 'OpenSSH-Win64.zip'; Sha256 = 'B67FF8BECD203502190EC42AC7787C24C2CD3325ED7700485FE7A1C83D2A7957' }
}

$path = Join-Path $Folder $zip.Name
if (-not ((Test-Path $path) -and ((Get-FileHash $path -Algorithm SHA256).Hash -eq $zip.Sha256))) {
    Write-Host "Downloading $($zip.Name) for $For..."
    New-Item -ItemType Directory -Force -Path $Folder | Out-Null
    # Beside the folder, so the Sandbox never sees a part of it.
    $download = "$($Folder.TrimEnd('\')).download"
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $progress = $ProgressPreference
    $ProgressPreference = 'SilentlyContinue'
    try {
        Invoke-WebRequest -Uri "$release/$($zip.Name)" -OutFile $download -UseBasicParsing
    } finally {
        $ProgressPreference = $progress
    }
    $hash = (Get-FileHash $download -Algorithm SHA256).Hash
    if ($hash -ne $zip.Sha256) {
        Remove-Item $download -Force
        throw "The downloaded $($zip.Name) isn't the file expected: its SHA-256 is $hash, not $($zip.Sha256)."
    }
    Move-Item $download $path -Force
}
$path
