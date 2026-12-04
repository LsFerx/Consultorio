"""Errores con estructura uniforme: {"error": {"codigo": ..., "mensaje": ..., "detalles": ...}}"""
import logging

from flask import jsonify
from werkzeug.exceptions import HTTPException

log = logging.getLogger(__name__)


class ApiError(Exception):
    def __init__(self, status: int, codigo: str, mensaje: str, detalles=None):
        super().__init__(mensaje)
        self.status = status
        self.codigo = codigo
        self.mensaje = mensaje
        self.detalles = detalles


def no_encontrado(recurso: str = "Recurso") -> ApiError:
    return ApiError(404, "no_encontrado", f"{recurso} no encontrado.")


def _respuesta(status, codigo, mensaje, detalles=None):
    cuerpo = {"error": {"codigo": codigo, "mensaje": mensaje}}
    if detalles:
        cuerpo["error"]["detalles"] = detalles
    return jsonify(cuerpo), status


MENSAJES_HTTP = {
    400: ("peticion_invalida", "La petición no es válida."),
    401: ("no_autenticado", "Debes iniciar sesión."),
    403: ("sin_permiso", "No tienes permiso para realizar esta acción."),
    404: ("no_encontrado", "La ruta solicitada no existe."),
    405: ("metodo_no_permitido", "Método no permitido para esta ruta."),
    415: ("formato_no_soportado", "Envía los datos en formato JSON."),
}


def registrar_manejadores(app):
    @app.errorhandler(ApiError)
    def _api_error(e: ApiError):
        return _respuesta(e.status, e.codigo, e.mensaje, e.detalles)

    @app.errorhandler(HTTPException)
    def _http_error(e: HTTPException):
        codigo, mensaje = MENSAJES_HTTP.get(e.code, ("error_http", e.description or "Error."))
        return _respuesta(e.code or 500, codigo, mensaje)

    @app.errorhandler(Exception)
    def _error_interno(e: Exception):
        # No se exponen detalles internos (podrían contener datos sensibles)
        log.exception("Error interno no controlado")
        from .extensions import db
        db.session.rollback()
        return _respuesta(500, "error_interno", "Ocurrió un error interno. Intenta de nuevo.")
