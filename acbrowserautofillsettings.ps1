Set-ExecutionPolicy Unrestricted -Scope process

# ===== EDGE CONFIGURATION =====
$edgePolicyPath = "HKLM:\SOFTWARE\Policies\Microsoft\Edge"
if (-not (Test-Path $edgePolicyPath)) {
    New-Item -Path $edgePolicyPath -Force | Out-Null
}

# Enable Edge password manager and autofill features
Set-ItemProperty -Path $edgePolicyPath -Name "PasswordManagerEnabled" -Value 1 -Type DWord
Set-ItemProperty -Path $edgePolicyPath -Name "AutofillEnabled" -Value 1 -Type DWord
Set-ItemProperty -Path $edgePolicyPath -Name "AutofillAddressEnabled" -Value 1 -Type DWord
Set-ItemProperty -Path $edgePolicyPath -Name "AutofillCreditCardEnabled" -Value 1 -Type DWord
Set-ItemProperty -Path $edgePolicyPath -Name "PasswordAutoFillEnabled" -Value 1 -Type DWord
Set-ItemProperty -Path $edgePolicyPath -Name "PasswordRevealEnabled" -Value 1 -Type DWord
Set-ItemProperty -Path $edgePolicyPath -Name "PasswordGeneratorEnabled" -Value 0 -Type DWord

Write-Host "Edge policies configured successfully." -ForegroundColor Green

# ===== CHROME CONFIGURATION =====
# Complete Chrome autofill configuration
$chromePolicyPath = "HKLM:\SOFTWARE\Policies\Google\Chrome"
if (-not (Test-Path $chromePolicyPath)) {
    New-Item -Path $chromePolicyPath -Force | Out-Null
}

# Enable Password Manager
Set-ItemProperty -Path $chromePolicyPath -Name "PasswordManagerEnabled" -Value 1 -Type DWord

# Enable general Autofill (this enables the autofill system)
Set-ItemProperty -Path $chromePolicyPath -Name "AutoFillEnabled" -Value 1 -Type DWord

# Optionally control specific autofill types:
Set-ItemProperty -Path $chromePolicyPath -Name "AutofillAddressEnabled" -Value 1 -Type DWord
Set-ItemProperty -Path $chromePolicyPath -Name "AutofillCreditCardEnabled" -Value 1 -Type DWord

# Enable automatic sign-in (no confirmation prompt)
Set-ItemProperty -Path $chromePolicyPath -Name "CredentialsEnableService" -Value 1 -Type DWord


# disable google acct sign in stuff
reg add "HKCU\SOFTWARE\Policies\Google\Chrome" /v BrowserSignin /t REG_DWORD /d 0 /f
reg add "HKCU\SOFTWARE\Policies\Google\Chrome" /v BlockThirdPartySignIn /t REG_DWORD /d 1 /f

Write-Host "Chrome autofill fully configured." -ForegroundColor Green
Write-Host "Restart Chrome for changes to take effect." -ForegroundColor Yellow

Write-Host "Chrome policies configured successfully." -ForegroundColor Green

# ===== SQLITE INSTALLATION =====
Set-PSRepository -Name "PSGallery" -InstallationPolicy Trusted
Install-Module -Name Microsoft.WinGet.Client -Force
Import-Module -Name Microsoft.WinGet.Client
Repair-WinGetPackageManager -Force -Latest
winget install SQLite.SQLite --accept-source-agreements --accept-package-agreements --silent --disable-interactivity --force

$userDataPath = "$env:LOCALAPPDATA"
$sqlite = $userDataPath + "\Microsoft\WinGet\Links\sqlite3.exe"

# ===== EDGE ZOHO CLEANUP =====
$edgeUserDataPath = "$env:LOCALAPPDATA\Microsoft\Edge\User Data"
if (Test-Path $edgeUserDataPath) {
    $profiles = Get-ChildItem -Path $edgeUserDataPath -Directory | Where-Object { $_.Name -match "^(Default|Profile)" }
    
    if ($profiles) {
        foreach ($profile in $profiles) {
            $dbPath = Join-Path $profile.FullName "Login Data"
            if (Test-Path $dbPath) {
                Write-Host "Cleaning Zoho from declined sites in Edge profile: $($profile.Name)" -ForegroundColor Cyan
                taskkill /IM msedge.exe /F /T 2>$null
                Start-Sleep -Seconds 1
                
                $sql = "DELETE FROM logins WHERE origin_url LIKE '%zoho.com%' AND blacklisted_by_user=1;"
                & $sqlite $dbPath $sql
            }
        }
        Write-Host "Edge Zoho cleanup completed." -ForegroundColor Green
    }
} else {
    Write-Host "Edge User Data path not found. Skipping Edge Zoho cleanup." -ForegroundColor Yellow
}

# ===== CHROME ZOHO CLEANUP =====
$chromeUserDataPath = "$env:LOCALAPPDATA\Google\Chrome\User Data"
if (Test-Path $chromeUserDataPath) {
    $profiles = Get-ChildItem -Path $chromeUserDataPath -Directory | Where-Object { $_.Name -match "^(Default|Profile)" }
    
    if ($profiles) {
        foreach ($profile in $profiles) {
            $dbPath = Join-Path $profile.FullName "Login Data"
            if (Test-Path $dbPath) {
                Write-Host "Cleaning Zoho from declined sites in Chrome profile: $($profile.Name)" -ForegroundColor Cyan
                taskkill /IM chrome.exe /F /T 2>$null
                Start-Sleep -Seconds 1
                
                $sql = "DELETE FROM logins WHERE origin_url LIKE '%zoho.com%' AND blacklisted_by_user=1;"
                & $sqlite $dbPath $sql
            }
        }
        Write-Host "Chrome Zoho cleanup completed." -ForegroundColor Green
    }
} else {
    Write-Host "Chrome User Data path not found. Skipping Chrome Zoho cleanup." -ForegroundColor Yellow
}

Write-Host "`n==================================================" -ForegroundColor Green
Write-Host "Configuration complete!" -ForegroundColor Green
Write-Host "Please restart Edge and Chrome for changes to take effect." -ForegroundColor Green
Write-Host "==================================================" -ForegroundColor Green
