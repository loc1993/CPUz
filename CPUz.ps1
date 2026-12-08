<#
.SYNOPSIS
    Tu dong tai va cai dat CPU-Z tu Google Drive.
    Ho tro chay truc tiep file .ps1 hoac qua lenh: irm <URL> | iex
#>

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# Tu dong yeu cau quyen Administrator
$currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
$isAdmin = $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    if ($PSCommandPath) {
        Write-Host "Dang yeu cau quyen Administrator..." -ForegroundColor Yellow
        Start-Process -FilePath "powershell.exe" -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
        exit
    } else {
        Write-Error "Vui long mo Windows PowerShell bang quyen Administrator (Run as Administrator) roi chay lai lenh nay."
        return
    }
}

$AppName     = "CPU-Z"
$FileId      = "1C9QCnyO203t2aBbomAmQihj928okdmZI"
$DownloadUrl = "https://drive.usercontent.google.com/download?id=$FileId&export=download&confirm=t"
$FileName    = "cpu-z_3.02.1-en.exe"
$SilentArgs  = "/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP-"

$TempDir     = Join-Path $env:TEMP "AutoInstaller_CPUZ"
$Installer   = Join-Path $TempDir $FileName

try {
    New-Item -ItemType Directory -Path $TempDir -Force | Out-Null

    Write-Host "[$AppName] Dang tai bo cai tu Google Drive..." -ForegroundColor Cyan
    Invoke-WebRequest -Uri $DownloadUrl -OutFile $Installer -UseBasicParsing

    if (-not (Test-Path $Installer)) {
        throw "Khong tim thay file sau khi tai."
    }

    # Kiem tra magic bytes 'MZ' de dam bao khong tai nham trang HTML bao loi cua Google Drive
    $headerBytes = [System.IO.File]::ReadAllBytes($Installer) | Select-Object -First 2
    if ($headerBytes.Count -lt 2 -or $headerBytes[0] -ne 0x4D -or $headerBytes[1] -ne 0x5A) {
        throw "File tai ve khong phai file cai dat .exe hop le (co the link Google Drive bi gioi han quyen hoac vuot han muc)."
    }

    $sizeMB = [Math]::Round((Get-Item $Installer).Length / 1MB, 2)
    Write-Host "[$AppName] Da tai xong ($sizeMB MB). Dang cai dat ngam..." -ForegroundColor Yellow

    $process = Start-Process -FilePath $Installer -ArgumentList $SilentArgs -Wait -PassThru

    if ($process.ExitCode -eq 0 -or $process.ExitCode -eq 3010) {
        Write-Host "[$AppName] Cai dat thanh cong! (ExitCode: $($process.ExitCode))" -ForegroundColor Green
    } else {
        Write-Warning "[$AppName] Trinh cai dat ket thuc voi ma: $($process.ExitCode)"
    }
}
catch {
    Write-Error "[$AppName] Loi trong qua trinh tai/cai dat: $_"
}
finally {
    if (Test-Path $TempDir) {
        Remove-Item -Path $TempDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}
