@echo off
chcp 65001 >nul
title Zilpano ornek
cd /d "%~dp0"
where node >nul 2>nul
if errorlevel 1 (
  echo.
  echo  Node.js kurulu degil. Acilan sayfadan LTS surumunu kurup bu dosyaya yeniden cift tiklayin.
  start https://nodejs.org/
  pause
  exit /b 1
)
node sunucu.js Ornek.xlsx --ornek
pause
