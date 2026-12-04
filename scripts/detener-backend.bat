@echo off
REM Detiene el backend (Windows)
taskkill /FI "WINDOWTITLE eq backend-consultas*" /T /F >nul 2>&1
echo Backend detenido.
