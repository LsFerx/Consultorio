@echo off
REM Arranca el backend en segundo plano (Windows). Ejecutar desde la carpeta backend\
cd /d "%~dp0\.."
if not exist .venv\Scripts\python.exe (
  echo Falta el entorno virtual. Revisa el README: python -m venv .venv
  exit /b 1
)
start "backend-consultas" /min .venv\Scripts\python.exe run.py
echo Backend iniciado en http://127.0.0.1:3000
