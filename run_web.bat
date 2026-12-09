@echo off
title Manajemen Kegiatan Organisasi - Web
cd /d "%~dp0"

echo Menjalankan server lokal aplikasi...
start "Server - Manajemen Kegiatan" cmd /k node serve_web.js

timeout /t 3 /nobreak >nul
echo Membuka Chrome di http://localhost:8080
start "" http://localhost:8080

echo.
echo Jangan tutup jendela "Server - Manajemen Kegiatan" selama aplikasi dipakai.
pause
