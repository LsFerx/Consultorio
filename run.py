"""Arranca el backend con waitress (funciona en Windows y Linux).
    python run.py
Escucha solo en 127.0.0.1: nginx reenvía las rutas /api/ a este puerto."""
from waitress import serve

from app.main import app

if __name__ == "__main__":
    puerto = app.config["APP_PORT"]
    print(f"Backend escuchando en http://127.0.0.1:{puerto}  (Ctrl+C para detener)")
    serve(app, host="127.0.0.1", port=puerto, threads=8)
