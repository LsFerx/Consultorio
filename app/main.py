"""Punto de entrada y creación de la app Flask."""
import logging

from flask import Flask, request

from .config import Config
from .errors import registrar_manejadores
from .extensions import db, migrate


def create_app(config_class=Config) -> Flask:
    app = Flask(__name__, static_folder=None)
    app.config.from_object(config_class)
    app.json.ensure_ascii = False
    app.json.sort_keys = False
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s: %(message)s")

    if app.config["APP_ENV"] not in ("development", "testing") and app.config["SECRET_KEY"] in (
            "dev-solo-para-pruebas", "cambia-esta-clave"):
        raise RuntimeError("Configura una SECRET_KEY propia en el archivo .env")

    db.init_app(app)
    from . import models  # noqa: F401  (registra las tablas)
    migrate.init_app(app, db, directory=str(__import__("pathlib").Path(__file__).resolve().parent.parent / "migrations"))

    from .routes import BLUEPRINTS
    from .security.auth import cargar_usuario_actual
    for bp in BLUEPRINTS:
        app.register_blueprint(bp)

    @app.before_request
    def _proteger_api():
        # Todas las rutas /api exigen sesión, salvo el login y /api/salud
        if request.path.startswith("/api"):
            cargar_usuario_actual()

    registrar_manejadores(app)
    _configurar_cors(app)

    from .cli import registrar_comandos
    registrar_comandos(app)
    return app


def _configurar_cors(app: Flask):
    """Solo para desarrollo (front en otro puerto). Con nginx el front y la API comparten origen."""
    origenes = app.config["CORS_ORIGINS"]
    if not origenes:
        return

    @app.before_request
    def _preflight():
        if request.method == "OPTIONS" and request.headers.get("Origin") in origenes:
            return app.make_default_options_response()

    @app.after_request
    def _cors(resp):
        origen = request.headers.get("Origin")
        if origen in origenes:
            resp.headers["Access-Control-Allow-Origin"] = origen
            resp.headers["Access-Control-Allow-Credentials"] = "true"
            resp.headers["Access-Control-Allow-Headers"] = "Content-Type"
            resp.headers["Access-Control-Allow-Methods"] = "GET, POST, PUT, PATCH, DELETE, OPTIONS"
            resp.headers["Vary"] = "Origin"
        return resp


app = create_app()
