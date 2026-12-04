@echo off
chcp 65001 >nul
setlocal
set PROJE=C:\Users\SametGkTe\Desktop\Yeni PET\Funky-Further-Engine
set MANIFEST=%PROJE%\export\release\android\bin\app\src\main\AndroidManifest.xml

echo.
echo AndroidManifest kontrolu baslatiliyor...
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0manifest-kontrol.ps1" -Path "%MANIFEST%"

echo.
echo Bitti. Ciktiyi kopyalayip paylasabilirsin.
pause
