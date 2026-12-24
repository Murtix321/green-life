@echo off
chcp 65001 >nul
title Zilpano - buluta kurulum
cd /d "%~dp0"
where node >nul 2>nul
if errorlevel 1 (
  echo  Node.js kurulu degil. Acilan sayfadan LTS surumunu kurun.
  start https://nodejs.org/
  pause
  exit /b 1
)
node buluta-kur.js Apartman.xlsx
pause
