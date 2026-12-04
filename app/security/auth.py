"""Sesión por cookie firmada (mismo origen detrás de nginx) y protección de rutas."""
from functools import wraps

from flask import g, session

from ..errors import ApiError
from ..extensions import db
from ..models import Auditoria, Usuario

RUTAS_PUBLICAS = {"auth.login", "salud.salud"}


def iniciar_sesion(usuario: Usuario):
    session.clear()
    session.permanent = True          # expira según SESSION_MINUTES
    session["usuario_id"] = usuario.id


def cerrar_sesion():
    session.clear()


def cargar_usuario_actual():
    """Se ejecuta antes de cada petición /api. Exige sesión salvo en rutas públicas."""
    from flask import request
    g.usuario = None
    usuario_id = session.get("usuario_id")
    if usuario_id is not None:
        usuario = db.session.get(Usuario, usuario_id)
        if usuario and usuario.activo:
            g.usuario = usuario
            session.modified = True   # renueva la expiración con cada uso
        else:
            session.clear()
    if request.method == "OPTIONS" or request.endpoint in RUTAS_PUBLICAS or request.endpoint is None:
        return
    if g.usuario is None:
        raise ApiError(401, "no_autenticado", "Debes iniciar sesión.")


def requiere_rol(*roles):
    def decorador(f):
        @wraps(f)
        def envoltura(*args, **kwargs):
            if g.usuario is None or g.usuario.rol not in roles:
                raise ApiError(403, "sin_permiso", "No tienes permiso para realizar esta acción.")
            return f(*args, **kwargs)
        return envoltura
    return decorador


def auditar(accion: str, entidad: str, entidad_id: int | None):
    """Agrega un registro de auditoría a la transacción en curso (se guarda con el commit)."""
    db.session.add(Auditoria(usuario_id=g.usuario.id if g.get("usuario") else None,
                             accion=accion, entidad=entidad, entidad_id=entidad_id))
