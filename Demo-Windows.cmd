@echo off
setlocal EnableExtensions DisableDelayedExpansion
rem Run only the synthetic demo, relative to this file, even from another folder.
pushd "%~dp0" || exit /b 1
set "report=output\demo\informe.html"
set "cli="
if /i "%~1"=="--no-open" set "cli=1"

for %%F in ("Invoke-PrintAudit.ps1" "src\PrintAudit.psm1" "samples\events.xml" "src\report.html" "src\dashboard.js" "src\dashboard.css") do (
    if not exist "%%~F" (
        echo Falta %%~F. Extrae el ZIP completo antes de iniciar la demo.
        goto failed
    )
)

rem Resolve pwsh.exe only through PATH, not from the extracted project folder.
set "pwshPath="
for %%P in (pwsh.exe) do set "pwshPath=%%~$PATH:P"
if not defined pwshPath goto needsPowerShell
"%pwshPath%" -NoProfile -NonInteractive -Command "if ($PSVersionTable.PSVersion -lt [version]'7.2') { exit 1 }"
if not "%errorlevel%"=="0" goto needsPowerShell

"%pwshPath%" -NoProfile -NonInteractive -File ".\Invoke-PrintAudit.ps1" -Demo
if not "%errorlevel%"=="0" goto failed
if not exist "%report%" (
    echo No se genero el informe HTML.
    goto failed
)
if not defined cli start "" "%report%"
popd
exit /b 0

:needsPowerShell
echo Se necesita PowerShell 7.2 o posterior en PATH. Windows PowerShell 5.1 no alcanza.
echo Consulta docs\windows.md para instalarlo y luego volve a abrir la terminal.

:failed
echo La demo no se completo. Revisa el primer error y consulta docs\windows.md.
echo Si aparece un error de firma, verifica los archivos descargados antes de continuar.
if not defined cli pause
popd
exit /b 1
