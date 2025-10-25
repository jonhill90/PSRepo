# Silent Uninstall Manager - Terminal UI
# For remote/headless uninstallation without GUI popups

function Get-InstalledApps {
    $apps = @()
    
    # Get 64-bit apps
    $apps += Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*" -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName } |
        Select-Object DisplayName, DisplayVersion, Publisher, UninstallString, QuietUninstallString, @{Name='Architecture';Expression={'x64'}}
    
    # Get 32-bit apps
    $apps += Get-ItemProperty "HKLM:\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*" -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName } |
        Select-Object DisplayName, DisplayVersion, Publisher, UninstallString, QuietUninstallString, @{Name='Architecture';Expression={'x86'}}
    
    # Get user apps
    $apps += Get-ItemProperty "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*" -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName } |
        Select-Object DisplayName, DisplayVersion, Publisher, UninstallString, QuietUninstallString, @{Name='Architecture';Expression={'User'}}
    
    return $apps | Sort-Object DisplayName -Unique
}

function Get-SilentUninstallCommand {
    param($App)
    
    # Check if QuietUninstallString exists
    if ($App.QuietUninstallString) {
        return $App.QuietUninstallString
    }
    
    $cmd = $App.UninstallString
    
    # Steam games - extract AppID and use steamcmd or direct registry removal
    if ($cmd -match 'steam://uninstall/(\d+)') {
        $appId = $matches[1]
        # For Steam, we'll need to use steamcmd or warn user
        return @{
            Type = 'Steam'
            AppId = $appId
            Warning = 'Steam games require Steam client or steamcmd for silent uninstall'
        }
    }
    
    # MSI installers
    if ($cmd -match 'MsiExec\.exe\s*/[IX](\{[^}]+\})') {
        $guid = $matches[1]
        return "msiexec.exe /X$guid /qn /norestart"
    }
    
    # Try to add silent flags for common installers
    if ($cmd -match '\.exe') {
        # Remove any existing quotes around the path
        $exePath = $cmd -replace '"',''
        
        # Try to detect installer type and add appropriate flags
        if ($cmd -match 'unins\d+\.exe') {
            # Inno Setup
            return "`"$exePath`" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART"
        }
        elseif ($cmd -match 'uninst\.exe') {
            # Generic uninstaller
            return "`"$exePath`" /S"
        }
        else {
            # Try common silent flags
            return "`"$exePath`" /S /silent /quiet /qn /norestart"
        }
    }
    
    return $cmd
}

function Show-Menu {
    param (
        [string]$Title = 'Silent Uninstall Manager',
        [array]$Apps,
        [int]$CurrentSelection = 0,
        [int]$PageSize = 20,
        [int]$PageStart = 0
    )
    
    Clear-Host
    
    Write-Host ("=" * 75) -ForegroundColor Cyan
    Write-Host " $Title (Remote/Headless Mode)" -ForegroundColor Yellow
    Write-Host ("=" * 75) -ForegroundColor Cyan
    Write-Host ""
    Write-Host " Total Apps: $($Apps.Count) | Showing: $($PageStart + 1)-$([Math]::Min($PageStart + $PageSize, $Apps.Count))" -ForegroundColor DarkGray
    Write-Host ""
    
    $pageEnd = [Math]::Min($PageStart + $PageSize, $Apps.Count)
    for ($i = $PageStart; $i -lt $pageEnd; $i++) {
        $app = $Apps[$i]
        $prefix = if ($i -eq $CurrentSelection) { " > " } else { "   " }
        $color = if ($i -eq $CurrentSelection) { "Green" } else { "White" }
        
        $name = $app.DisplayName
        if ($name.Length -gt 50) { $name = $name.Substring(0, 47) + "..." }
        
        $version = if ($app.DisplayVersion) { $app.DisplayVersion } else { "N/A" }
        if ($version.Length -gt 15) { $version = $version.Substring(0, 12) + "..." }
        
        Write-Host $prefix -NoNewline -ForegroundColor $color
        Write-Host ("{0,-50} {1,-15} {2,-5}" -f $name, $version, $app.Architecture) -ForegroundColor $color
    }
    
    Write-Host ""
    Write-Host ("-" * 75) -ForegroundColor DarkGray
    Write-Host " Up/Down: Nav | Enter: Details | U: Uninstall | D: Delete Files | S: Search | Q: Quit" -ForegroundColor DarkCyan
    Write-Host ("=" * 75) -ForegroundColor Cyan
}

function Show-AppDetails {
    param($App)
    
    Clear-Host
    Write-Host ("=" * 75) -ForegroundColor Cyan
    Write-Host " Application Details" -ForegroundColor Yellow
    Write-Host ("=" * 75) -ForegroundColor Cyan
    Write-Host ""
    Write-Host " Name:         " -NoNewline -ForegroundColor DarkCyan
    Write-Host $App.DisplayName
    Write-Host " Version:      " -NoNewline -ForegroundColor DarkCyan
    Write-Host $(if ($App.DisplayVersion) { $App.DisplayVersion } else { "N/A" })
    Write-Host " Publisher:    " -NoNewline -ForegroundColor DarkCyan
    Write-Host $(if ($App.Publisher) { $App.Publisher } else { "N/A" })
    Write-Host " Architecture: " -NoNewline -ForegroundColor DarkCyan
    Write-Host $App.Architecture
    Write-Host ""
    Write-Host " Original Uninstall Command:" -ForegroundColor DarkCyan
    Write-Host " $(if ($App.UninstallString) { $App.UninstallString } else { 'N/A' })" -ForegroundColor Gray
    Write-Host ""
    
    $silentCmd = Get-SilentUninstallCommand -App $App
    if ($silentCmd -is [hashtable]) {
        Write-Host " Silent Uninstall:" -ForegroundColor Yellow
        Write-Host " WARNING: $($silentCmd.Warning)" -ForegroundColor Red
        Write-Host " Steam AppID: $($silentCmd.AppId)" -ForegroundColor Gray
    } else {
        Write-Host " Silent Uninstall Command:" -ForegroundColor Yellow
        Write-Host " $silentCmd" -ForegroundColor Gray
    }
    
    Write-Host ""
    Write-Host ("-" * 75) -ForegroundColor DarkGray
    Write-Host " Press any key to return..." -ForegroundColor DarkCyan
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

function Invoke-SilentUninstall {
    param($App)
    
    Clear-Host
    Write-Host ("=" * 75) -ForegroundColor Cyan
    Write-Host " Silent Uninstall" -ForegroundColor Yellow
    Write-Host ("=" * 75) -ForegroundColor Cyan
    Write-Host ""
    Write-Host " Uninstalling: $($App.DisplayName)" -ForegroundColor White
    Write-Host ""
    
    $silentCmd = Get-SilentUninstallCommand -App $App
    
    if ($silentCmd -is [hashtable] -and $silentCmd.Type -eq 'Steam') {
        Write-Host " STEAM GAME DETECTED" -ForegroundColor Yellow
        Write-Host " AppID: $($silentCmd.AppId)" -ForegroundColor Gray
        Write-Host ""
        Write-Host " Options:" -ForegroundColor Cyan
        Write-Host "  1) Delete game files directly (fast, leaves Steam registry)" -ForegroundColor White
        Write-Host "  2) Skip (requires Steam client)" -ForegroundColor White
        Write-Host ""
        Write-Host " Choice (1/2): " -ForegroundColor Yellow -NoNewline
        
        $choice = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
        
        if ($choice.Character -eq '1') {
            # Try to find and delete Steam game files
            $steamPaths = @(
                "C:\Program Files (x86)\Steam\steamapps\common",
                "C:\Program Files\Steam\steamapps\common"
            )
            
            foreach ($path in $steamPaths) {
                if (Test-Path $path) {
                    $appManifest = Get-ChildItem "$($path -replace 'common','')appmanifest_$($silentCmd.AppId).acf" -ErrorAction SilentlyContinue
                    if ($appManifest) {
                        # Parse manifest to get install dir
                        $content = Get-Content $appManifest.FullName
                        $installDir = ($content | Select-String '"installdir"\s+"([^"]+)"').Matches.Groups[1].Value
                        
                        if ($installDir) {
                            $gamePath = Join-Path $path $installDir
                            if (Test-Path $gamePath) {
                                Write-Host ""
                                Write-Host " Found game at: $gamePath" -ForegroundColor Green
                                Write-Host " Deleting..." -ForegroundColor Yellow
                                Remove-Item -Path $gamePath -Recurse -Force
                                Remove-Item -Path $appManifest.FullName -Force
                                Write-Host " Game files deleted!" -ForegroundColor Green
                            }
                        }
                    }
                }
            }
        }
    }
    else {
        Write-Host " Command: $silentCmd" -ForegroundColor Gray
        Write-Host ""
        Write-Host " Execute? (Y/N): " -ForegroundColor Yellow -NoNewline
        
        $confirm = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
        
        if ($confirm.Character -eq 'y' -or $confirm.Character -eq 'Y') {
            Write-Host ""
            Write-Host ""
            Write-Host " Executing..." -ForegroundColor Green
            
            try {
                Start-Process cmd.exe -ArgumentList "/c $silentCmd" -Wait -NoNewWindow
                Write-Host " Uninstall completed!" -ForegroundColor Green
            }
            catch {
                Write-Host " ERROR: $($_.Exception.Message)" -ForegroundColor Red
            }
        }
    }
    
    Write-Host ""
    Write-Host " Press any key to continue..." -ForegroundColor DarkCyan
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

function Search-Apps {
    param([array]$AllApps)
    
    Clear-Host
    Write-Host ("=" * 75) -ForegroundColor Cyan
    Write-Host " Search Applications" -ForegroundColor Yellow
    Write-Host ("=" * 75) -ForegroundColor Cyan
    Write-Host ""
    Write-Host " Enter search term: " -ForegroundColor DarkCyan -NoNewline
    
    $searchTerm = Read-Host
    
    if ([string]::IsNullOrWhiteSpace($searchTerm)) {
        return $AllApps
    }
    
    $filtered = $AllApps | Where-Object { $_.DisplayName -like "*$searchTerm*" }
    
    Write-Host ""
    Write-Host " Found $($filtered.Count) matching application(s)" -ForegroundColor Green
    Start-Sleep -Seconds 1
    
    return $filtered
}

function Start-UninstallManager {
    Write-Host "Loading installed applications..." -ForegroundColor Yellow
    $allApps = Get-InstalledApps
    $displayedApps = $allApps
    
    $currentSelection = 0
    $pageStart = 0
    $pageSize = 20
    $running = $true
    
    while ($running) {
        Show-Menu -Apps $displayedApps -CurrentSelection $currentSelection -PageStart $pageStart -PageSize $pageSize
        
        $key = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
        
        switch ($key.VirtualKeyCode) {
            38 { 
                if ($currentSelection -gt 0) {
                    $currentSelection--
                    if ($currentSelection -lt $pageStart) {
                        $pageStart = [Math]::Max(0, $pageStart - $pageSize)
                    }
                }
            }
            40 { 
                if ($currentSelection -lt ($displayedApps.Count - 1)) {
                    $currentSelection++
                    if ($currentSelection -ge ($pageStart + $pageSize)) {
                        $pageStart = [Math]::Min($displayedApps.Count - $pageSize, $pageStart + $pageSize)
                    }
                }
            }
            33 { 
                $pageStart = [Math]::Max(0, $pageStart - $pageSize)
                $currentSelection = $pageStart
            }
            34 { 
                $pageStart = [Math]::Min($displayedApps.Count - $pageSize, $pageStart + $pageSize)
                $currentSelection = $pageStart
            }
            13 { 
                if ($displayedApps.Count -gt 0) {
                    Show-AppDetails -App $displayedApps[$currentSelection]
                }
            }
            default {
                $char = $key.Character
                if ($char -eq 'q' -or $char -eq 'Q') {
                    $running = $false
                }
                elseif ($char -eq 'u' -or $char -eq 'U') {
                    if ($displayedApps.Count -gt 0) {
                        Invoke-SilentUninstall -App $displayedApps[$currentSelection]
                        $allApps = Get-InstalledApps
                        $displayedApps = $allApps
                        $currentSelection = [Math]::Min($currentSelection, $displayedApps.Count - 1)
                    }
                }
                elseif ($char -eq 's' -or $char -eq 'S') {
                    $displayedApps = Search-Apps -AllApps $allApps
                    $currentSelection = 0
                    $pageStart = 0
                }
            }
        }
    }
    
    Clear-Host
    Write-Host "Goodbye!" -ForegroundColor Green
}

Start-UninstallManager

