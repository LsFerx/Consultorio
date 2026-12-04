#!/bin/sh
# Arranca el backend en segundo plano (Linux). Guarda el PID en backend.pid
cd "$(dirname "$0")/.." || exit 1
nohup .venv/bin/python run.py > backend.log 2>&1 &
echo $! > backend.pid
echo "Backend iniciado (PID $(cat backend.pid)) en http://127.0.0.1:5000"
