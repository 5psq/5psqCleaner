function Show-Banner {
    $banner = @"

  ███████╗██████╗ ███████╗ ██████╗ 
  ██╔════╝██╔══██╗██╔════╝██╔═══██╗
  ███████╗██████╔╝███████╗██║   ██║
  ╚════██║██╔═══╝ ╚════██║██║▄▄ ██║
  ███████║██║     ███████║╚██████╔╝
  ╚══════╝╚═╝     ╚══════╝ ╚══▀▀═╝ 
"@
    Write-Host $banner -ForegroundColor Cyan
    Write-Host "  ========================================" -ForegroundColor DarkCyan
    Write-Host "   File & Log Cleaner  |  by 5psq        " -ForegroundColor White
    Write-Host "  ========================================`n" -ForegroundColor DarkCyan
}

function 5psq {
    param(
        [string]$caminho = "C:\"
    )

    Clear-Host
    Show-Banner

    Write-Host "  Enter the name/term to search for (e.g., powershell): " -NoNewline -ForegroundColor White
    $termo = Read-Host

    if ([string]::IsNullOrWhiteSpace($termo)) {
        Write-Host "  [!] Nenhum termo digitado." -ForegroundColor Yellow
        return
    }

    $deletados = 0
    $erros = 0

    # ── Arquivos e pastas ──────────────────────────────────────────
    Write-Host "`n  [5psq] Procurando arquivos relacionados a '$termo'..." -ForegroundColor Cyan
    $itens = Get-ChildItem -Path $caminho -Recurse -Force -ErrorAction SilentlyContinue |
             Where-Object { $_.Name -like "*$termo*" }

    foreach ($item in $itens) {
        try {
            Remove-Item -Path $item.FullName -Recurse -Force -ErrorAction Stop
            Write-Host "    [OK] $($item.FullName)" -ForegroundColor Green
            $deletados++
        } catch {
            Write-Host "    [ERRO] $($item.FullName)" -ForegroundColor Red
            $erros++
        }
    }

    # ── Logs do Event Viewer ───────────────────────────────────────
    Write-Host "`n  [5psq] Limpando Event Viewer..." -ForegroundColor Cyan
    $logs = Get-WinEvent -ListLog * -ErrorAction SilentlyContinue
    foreach ($log in $logs) {
        try {
            $eventos = Get-WinEvent -LogName $log.LogName -ErrorAction SilentlyContinue |
                       Where-Object { $_.Message -like "*$termo*" -or $_.ProviderName -like "*$termo*" }
            if ($eventos) {
                [System.Diagnostics.Eventing.Reader.EventLogSession]::GlobalSession.ClearLog($log.LogName)
                Write-Host "    [LOG OK] $($log.LogName)" -ForegroundColor Green
                $deletados++
            }
        } catch {
            $erros++
        }
    }

    # ── Prefetch ───────────────────────────────────────────────────
    Write-Host "`n  [5psq] Limpando Prefetch..." -ForegroundColor Cyan
    Get-ChildItem "C:\Windows\Prefetch" -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like "*$termo*" } | ForEach-Object {
            try {
                Remove-Item $_.FullName -Force
                Write-Host "    [PREFETCH OK] $($_.Name)" -ForegroundColor Green
                $deletados++
            } catch { $erros++ }
        }

    # ── Temp ───────────────────────────────────────────────────────
    Write-Host "`n  [5psq] Limpando Temp..." -ForegroundColor Cyan
    @("$env:TEMP", "$env:SystemRoot\Temp") | ForEach-Object {
        Get-ChildItem $_ -Recurse -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -like "*$termo*" } | ForEach-Object {
                try {
                    Remove-Item $_.FullName -Recurse -Force
                    Write-Host "    [TEMP OK] $($_.FullName)" -ForegroundColor Green
                    $deletados++
                } catch { $erros++ }
            }
    }

    # ── AppData ────────────────────────────────────────────────────
    Write-Host "`n  [5psq] Limpando AppData..." -ForegroundColor Cyan
    @("$env:APPDATA", "$env:LOCALAPPDATA", "$env:LOCALAPPDATA\..\LocalLow") | ForEach-Object {
        Get-ChildItem $_ -Recurse -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -like "*$termo*" } | ForEach-Object {
                try {
                    Remove-Item $_.FullName -Recurse -Force
                    Write-Host "    [APPDATA OK] $($_.FullName)" -ForegroundColor Green
                    $deletados++
                } catch { $erros++ }
            }
    }

    # ── Recent ─────────────────────────────────────────────────────
    Write-Host "`n  [5psq] Limpando Recent..." -ForegroundColor Cyan
    Get-ChildItem "$env:APPDATA\Microsoft\Windows\Recent" -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like "*$termo*" } | ForEach-Object {
            try {
                Remove-Item $_.FullName -Force
                Write-Host "    [RECENT OK] $($_.Name)" -ForegroundColor Green
                $deletados++
            } catch { $erros++ }
        }

    # ── Windows Logs ───────────────────────────────────────────────
    Write-Host "`n  [5psq] Procurando em Windows\Logs..." -ForegroundColor Cyan
    Get-ChildItem "C:\Windows\Logs" -Recurse -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like "*$termo*" } | ForEach-Object {
            try {
                Remove-Item $_.FullName -Force
                Write-Host "    [WINLOG OK] $($_.FullName)" -ForegroundColor Green
                $deletados++
            } catch { $erros++ }
        }

    # ── PowerShell History ─────────────────────────────────────────
    Write-Host "`n  [5psq] Limpando historico do PowerShell..." -ForegroundColor Cyan
    $psHistory = "$env:APPDATA\Microsoft\Windows\PowerShell\PSReadLine\ConsoleHost_history.txt"
    if (Test-Path $psHistory) {
        $linhas = Get-Content $psHistory | Where-Object { $_ -notlike "*$termo*" }
        $linhas | Set-Content $psHistory
        Write-Host "    [PS HISTORY OK] Entradas removidas." -ForegroundColor Green
        $deletados++
    }

    # ── Regedit ───────────────────────────────────────────────────
    Write-Host "`n  [5psq] Procurando no Regedit..." -ForegroundColor Cyan
    $hives = @(
        "HKCU:\Software",
        "HKLM:\Software",
        "HKCU:\System",
        "HKLM:\System",
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run",
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run"
    )

    foreach ($hive in $hives) {
        try {
            Get-ChildItem -Path $hive -Recurse -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -like "*$termo*" -or $_.PSChildName -like "*$termo*" } |
                ForEach-Object {
                    try {
                        Remove-Item -Path $_.PSPath -Recurse -Force
                        Write-Host "    [REG OK] $($_.Name)" -ForegroundColor Green
                        $deletados++
                    } catch { $erros++ }
                }
        } catch {}
    }

    # ── Relatório final ───────────────────────────────────────────
    Write-Host "`n  ========================================" -ForegroundColor DarkCyan
    Write-Host "   [5psq] Concluido!" -ForegroundColor Cyan
    Write-Host "   Deletados : $deletados" -ForegroundColor Green
    Write-Host "   Erros     : $erros" -ForegroundColor Red
    Write-Host "  ========================================`n" -ForegroundColor DarkCyan
}

5psq
