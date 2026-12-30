#requires -RunAsAdministrator
param(
    [string]$LgpoPath = "C:\Temp\LGPO.exe",
    [ValidateSet("Enable", "NotConfigured")]
    [string]$Mode = "Enable"
)

if (-not (Test-Path $LgpoPath)) {
    throw "LGPO.exe not found at $LgpoPath. Place LGPO.exe there (from Microsoft Security Compliance Toolkit) or pass -LgpoPath."
}

$workDir = "C:\Temp\AppInstallerPolicy"
New-Item -ItemType Directory -Path $workDir -Force | Out-Null

# 1) Back up existing Local Group Policy
$backupDir = Join-Path $workDir ("GPBackup_" + (Get-Date -Format "yyyyMMdd_HHmmss"))
Copy-Item "C:\Windows\System32\GroupPolicy" -Destination $backupDir -Recurse -Force -ErrorAction SilentlyContinue

# 2) Build LGPO text definition
$lgpoTxt = Join-Path $workDir "appinstaller.txt"
$action  = if ($Mode -eq "Enable") { "DWORD:1" } else { "DELETE" }

@"
Computer
SOFTWARE\Policies\Microsoft\Windows\AppInstaller
EnableAppInstaller
$action
"@ | Set-Content -Path $lgpoTxt -Encoding Ascii

# 3) Apply directly to Local GPO (Registry.pol) and refresh
& $LgpoPath /t $lgpoTxt | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw "LGPO.exe exited with code $LASTEXITCODE"
}

gpupdate /target:computer /force | Out-Null

# 4) Verify final registry state
$regPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppInstaller"
$val = (Get-ItemProperty -Path $regPath -Name "EnableAppInstaller" -ErrorAction SilentlyContinue).EnableAppInstaller

[PSCustomObject]@{
    Computer           = $env:COMPUTERNAME
    Mode               = $Mode
    EnableAppInstaller = if ($null -eq $val) { "<Not Configured / Absent>" } else { $val }
    BackupPath         = $backupDir
}
