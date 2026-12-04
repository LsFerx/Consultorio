"""Lectura de variables de entorno (archivo .env)."""
import os
from datetime import timedelta
from pathlib import Path

from dotenv import load_dotenv

BASE_DIR = Path(__file__).resolve().parent.parent  # carpeta backend/
load_dotenv(BASE_DIR / ".env")


def _database_url() -> str:
    # DB_* es la configuración preferida; DATABASE_URL se conserva para instalaciones previas.
    if os.getenv("DB_HOST"):
        from sqlalchemy.engine import URL

        return URL.create(
            "postgresql+psycopg2",
            username=os.getenv("DB_USER", "postgres"),
            password=os.getenv("DB_PASSWORD", ""),
            host=os.getenv("DB_HOST", "localhost"),
            port=int(os.getenv("DB_PORT", "5432")),
            database=os.getenv("DB_NAME", "consultorio"),
        ).render_as_string(hide_password=False)

    url = os.getenv("DATABASE_URL", "sqlite:///consultas.db")
    # Las rutas relativas de SQLite se resuelven dentro de backend/ (no del directorio actual)
    if url.startswith("sqlite:///") and not url.startswith("sqlite:////") and ":memory:" not in url:
        ruta = url.replace("sqlite:///", "", 1)
        if not os.path.isabs(ruta):
            url = "sqlite:///" + str(BASE_DIR / ruta)
    return url


class Config:
    APP_ENV = os.getenv("APP_ENV", "development")
    SECRET_KEY = os.getenv("SECRET_KEY", "dev-solo-para-pruebas")
    SQLALCHEMY_DATABASE_URI = _database_url()
    SQLALCHEMY_TRACK_MODIFICATIONS = False
    APP_PORT = int(os.getenv("PORT", os.getenv("APP_PORT", "5000")))
    SQLALCHEMY_ENGINE_OPTIONS = {
        "connect_args": {"sslmode": "require" if os.getenv("DB_SSL", "false").lower() == "true" else "disable"}
    } if os.getenv("DB_HOST") else {}
    SESSION_MINUTES = int(os.getenv("SESSION_MINUTES", "120"))
    PERMANENT_SESSION_LIFETIME = timedelta(minutes=SESSION_MINUTES)
    SESSION_COOKIE_NAME = "consultas_sesion"
    SESSION_COOKIE_HTTPONLY = True
    SESSION_COOKIE_SAMESITE = "Lax"
    # Poner en True si el sistema se sirve por HTTPS
    SESSION_COOKIE_SECURE = os.getenv("SESSION_COOKIE_SECURE", "false").lower() == "true"
    TIMEZONE = os.getenv("TIMEZONE", "America/Mexico_City")
    CORS_ORIGINS = [o.strip() for o in os.getenv("CORS_ORIGINS", "").split(",") if o.strip()]
    JSON_SORT_KEYS = False


class TestingConfig(Config):
    APP_ENV = "testing"
    TESTING = True
    SECRET_KEY = "clave-de-pruebas"
    SQLALCHEMY_DATABASE_URI = "sqlite:///:memory:"
    SQLALCHEMY_ENGINE_OPTIONS = {}
