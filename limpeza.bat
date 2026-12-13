@echo off
setlocal EnableExtensions
title Limpeza e Otimizacao do Windows
color 0A
cd /d "%~dp0"

set "TAREFA=LimpezaAutomaticaWindows"
set "PASTALOG=%ProgramData%\LimpezaWindows"
set "MODO=manual"
set "FECHAR=0"
if /i "%~1"=="/auto" set "MODO=auto"

:: ===================== ADMINISTRADOR =====================
net session >nul 2>&1
if %errorlevel% neq 0 goto :pedir_admin
goto :inicio

:pedir_admin
echo.
echo Este script precisa de permissao de ADMINISTRADOR.
echo Solicitando permissao, confirme na janela que vai aparecer...
if "%~1"=="" goto :admin_sem_arg
powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -ArgumentList '%~1' -Verb RunAs"
goto :admin_fim
:admin_sem_arg
powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
:admin_fim
if errorlevel 1 (
    echo.
    echo Permissao negada. O script nao pode continuar sem ela.
    pause
)
exit /b

:: ===================== INICIO =====================
:inicio
if /i "%MODO%"=="auto" goto :auto

:menu
cls
echo ==================================================
echo   LIMPEZA E OTIMIZACAO DO WINDOWS 10/11
echo ==================================================
echo.
echo   [1] Limpar e otimizar agora
echo   [2] Agendar limpeza automatica
echo   [3] Remover agendamento
echo   [4] Sair
echo.
choice /c 1234 /n /m "Escolha uma opcao: "
if errorlevel 4 exit /b
if errorlevel 3 goto :remover
if errorlevel 2 goto :agendar
if errorlevel 1 goto :manual
goto :menu

:: ===================== MODO MANUAL =====================
:manual
cls
echo Este processo vai apagar temporarios, caches e otimizar o disco.
echo Feche seus navegadores e programas antes de continuar,
echo senao parte do cache nao sera apagada.
echo.
choice /c SN /m "Deseja continuar"
if errorlevel 2 goto :menu
set "FECHAR=0"
goto :executar

:: ===================== MODO AUTOMATICO =====================
:auto
cls
echo ==================================================
echo   LIMPEZA AUTOMATICA AGENDADA
echo ==================================================
echo.
echo  ATENCAO: todos os programas abertos serao FECHADOS.
echo  Salve seu trabalho agora!
echo.
echo  Pressione C para CANCELAR.
echo.
set "SEG=10"
:contagem
echo   Iniciando em %SEG% segundos...
choice /c CS /n /t 1 /d S >nul
set "R=%errorlevel%"
if "%R%"=="1" goto :cancelado
if "%R%"=="255" ping -n 2 127.0.0.1 >nul
set /a SEG-=1
if %SEG% gtr 0 goto :contagem
set "FECHAR=1"
goto :executar

:cancelado
echo.
echo Limpeza automatica CANCELADA. Tentara de novo no proximo horario agendado.
timeout /t 5 >nul
exit /b

:: ===================== EXECUCAO =====================
:executar
cls
echo ==================================================
echo   EXECUTANDO LIMPEZA  -  nao feche esta janela
echo ==================================================
echo.
for /f %%a in ('powershell -NoProfile -Command "[math]::Round((Get-PSDrive C).Free/1GB,2)"') do set "ANTES=%%a"

if "%FECHAR%"=="1" (
    echo [0/11] Fechando programas abertos...
    call :fechar_programas
)

echo [1/11] Verificando ponto de restauracao...
call :ponto_restauracao

echo [2/11] Limpando temporarios do usuario...
del /f /s /q "%TEMP%\*" >nul 2>&1
for /d %%x in ("%TEMP%\*") do rd /s /q "%%x" >nul 2>&1

echo [3/11] Limpando temporarios do sistema...
del /f /s /q "%SystemRoot%\Temp\*" >nul 2>&1
for /d %%x in ("%SystemRoot%\Temp\*") do rd /s /q "%%x" >nul 2>&1

echo [4/11] Limpando cache do Windows Update...
net stop wuauserv >nul 2>&1
net stop bits >nul 2>&1
del /f /s /q "%SystemRoot%\SoftwareDistribution\Download\*" >nul 2>&1
for /d %%x in ("%SystemRoot%\SoftwareDistribution\Download\*") do rd /s /q "%%x" >nul 2>&1
net start bits >nul 2>&1
net start wuauserv >nul 2>&1

echo [5/11] Limpando miniaturas, logs e relatorios de erro...
del /f /s /q "%LocalAppData%\Microsoft\Windows\Explorer\thumbcache_*.db" >nul 2>&1
del /f /s /q "%LocalAppData%\Microsoft\Windows\WER\*" >nul 2>&1
del /f /s /q "%ProgramData%\Microsoft\Windows\WER\*" >nul 2>&1
del /f /s /q "%SystemRoot%\Logs\CBS\*.log" >nul 2>&1

echo [6/11] Limpando cache dos navegadores...
del /f /s /q "%LocalAppData%\Google\Chrome\User Data\Default\Cache\*" >nul 2>&1
del /f /s /q "%LocalAppData%\Google\Chrome\User Data\Default\Code Cache\*" >nul 2>&1
del /f /s /q "%LocalAppData%\Microsoft\Edge\User Data\Default\Cache\*" >nul 2>&1
del /f /s /q "%LocalAppData%\Microsoft\Edge\User Data\Default\Code Cache\*" >nul 2>&1
for /d %%p in ("%LocalAppData%\Mozilla\Firefox\Profiles\*") do del /f /s /q "%%p\cache2\entries\*" >nul 2>&1

echo [7/11] Esvaziando a lixeira...
powershell -NoProfile -Command "Clear-RecycleBin -Force -ErrorAction SilentlyContinue"

echo [8/11] Limpando cache de DNS...
ipconfig /flushdns >nul 2>&1

echo [9/11] Ajustando plano de energia...
call :plano_energia

echo [10/11] Otimizando o disco ^(TRIM no SSD / desfragmentacao no HD^)...
powershell -NoProfile -Command "Optimize-Volume -DriveLetter C -ErrorAction SilentlyContinue"

echo [11/11] Limpando componentes antigos do Windows ^(pode demorar^)...
dism /online /Cleanup-Image /StartComponentCleanup /quiet >nul 2>&1

for /f %%a in ('powershell -NoProfile -Command "[math]::Round((Get-PSDrive C).Free/1GB,2)"') do set "DEPOIS=%%a"

if not exist "%PASTALOG%" mkdir "%PASTALOG%" >nul 2>&1
>>"%PASTALOG%\limpeza.log" echo %date% %time% - Modo: %MODO% - Livre antes: %ANTES% GB - depois: %DEPOIS% GB

echo.
echo ==================================================
echo   CONCLUIDO!
echo   Espaco livre em C: antes %ANTES% GB  ^>  depois %DEPOIS% GB
echo   Log: %PASTALOG%\limpeza.log
echo ==================================================
echo.
if /i "%MODO%"=="auto" (
    echo Esta janela fecha em 10 segundos.
    timeout /t 10 >nul
    exit /b
)
choice /c SN /m "Recomenda-se reiniciar. Reiniciar agora"
if errorlevel 2 goto :menu
shutdown /r /t 5
exit /b

:: ===================== SUBROTINAS =====================

:ponto_restauracao
:: Se o ultimo ponto tem menos de 7 dias, nao cria outro (exit 0 = recente)
powershell -NoProfile -Command "try { $rp = Get-ComputerRestorePoint -ErrorAction Stop | Sort-Object SequenceNumber | Select-Object -Last 1 } catch { $rp = $null }; if ($rp) { $d = [Management.ManagementDateTimeConverter]::ToDateTime($rp.CreationTime); $age = (New-TimeSpan -Start $d -End (Get-Date)).TotalDays; Write-Host ('   Ultimo ponto: {0:dd/MM/yyyy HH:mm} - {1:N1} dias' -f $d, $age); if ($age -lt 7) { exit 0 } } else { Write-Host '   Nenhum ponto de restauracao encontrado.' }; exit 1"
if %errorlevel%==0 goto :ponto_pular
echo    Criando novo ponto de restauracao...
powershell -NoProfile -Command "Checkpoint-Computer -Description 'Limpeza automatica' -RestorePointType 'MODIFY_SETTINGS' -ErrorAction SilentlyContinue"
exit /b
:ponto_pular
echo    Ponto recente, nao sera criado outro.
exit /b

:fechar_programas
:: Pede para fechar normalmente; apos 10 s forca o encerramento do que sobrou
powershell -NoProfile -Command "$ignorar = @('explorer','cmd','conhost','powershell','WindowsTerminal','wt','OpenConsole','ApplicationFrameHost','ShellExperienceHost','SearchHost','SearchApp','StartMenuExperienceHost','TextInputHost','SystemSettings','LockApp','dwm','winlogon','csrss','taskhostw','sihost'); $p = Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and $ignorar -notcontains $_.ProcessName -and $_.Id -ne $PID }; $p | ForEach-Object { $_.CloseMainWindow() | Out-Null }; Start-Sleep -Seconds 10; $p | ForEach-Object { if (-not $_.HasExited) { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue } }"
exit /b

:plano_energia
:: Alto desempenho apenas em desktops (em notebook gastaria bateria)
powershell -NoProfile -Command "if (Get-CimInstance Win32_Battery) { exit 1 } else { exit 0 }"
if errorlevel 1 (
    echo    Notebook detectado, plano de energia mantido.
    exit /b
)
powercfg -setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c >nul 2>&1
if %errorlevel%==0 exit /b
powershell -NoProfile -Command "$o = powercfg -duplicatescheme 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c; if ($o -match '[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}') { powercfg -setactive $Matches[0] }"
exit /b

:: ===================== AGENDAMENTO =====================
:agendar
cls
echo ==================================================
echo   AGENDAR LIMPEZA AUTOMATICA
echo ==================================================
echo.
echo  - Deixe este arquivo em uma pasta fixa ^(ex: C:\Scripts^).
echo  - O PC precisa estar LIGADO e com seu usuario logado no horario.
echo  - No horario, havera contagem de 10 s e depois TODOS os programas
echo    serao fechados.
echo.
:pede_hora
set "HORA="
set /p "HORA=Horario da limpeza (HH:MM, ex 03:00): "
echo %HORA%| findstr /r /x /c:"[01][0-9]:[0-5][0-9]" /c:"2[0-3]:[0-5][0-9]" >nul
if errorlevel 1 (
    echo Horario invalido. Use o formato HH:MM com 24 horas.
    goto :pede_hora
)
choice /c DS /n /m "Frequencia: [D]iaria ou [S]emanal? "
if errorlevel 2 goto :semanal
schtasks /create /tn "%TAREFA%" /tr "\"%~f0\" /auto" /sc daily /st %HORA% /rl highest /ru "%USERDOMAIN%\%USERNAME%" /it /f
goto :agendar_fim

:semanal
choice /c 1234567 /n /m "Dia (1=Seg 2=Ter 3=Qua 4=Qui 5=Sex 6=Sab 7=Dom): "
set "DIA=MON"
if errorlevel 2 set "DIA=TUE"
if errorlevel 3 set "DIA=WED"
if errorlevel 4 set "DIA=THU"
if errorlevel 5 set "DIA=FRI"
if errorlevel 6 set "DIA=SAT"
if errorlevel 7 set "DIA=SUN"
schtasks /create /tn "%TAREFA%" /tr "\"%~f0\" /auto" /sc weekly /d %DIA% /st %HORA% /rl highest /ru "%USERDOMAIN%\%USERNAME%" /it /f

:agendar_fim
echo.
if errorlevel 1 (
    echo Nao foi possivel criar o agendamento.
) else (
    echo Agendamento criado com sucesso para as %HORA%.
)
pause
goto :menu

:remover
cls
schtasks /delete /tn "%TAREFA%" /f
echo.
pause
goto :menu
