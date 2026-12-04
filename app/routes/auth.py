from flask import Blueprint, g, jsonify

from ..errors import ApiError
from ..extensions import db
from ..models import Usuario
from ..schemas.base import Validador
from ..security.auth import cerrar_sesion, iniciar_sesion
from ..security.passwords import HASH_FALSO, hash_password, verificar_password
from ..utils import json_body

bp = Blueprint("auth", __name__, url_prefix="/api/auth")


@bp.post("/login")
def login():
    data = json_body()
    # El boceto dice "Usuario"; se acepta 'correo' o 'usuario' con el correo
    if "correo" not in data and "usuario" in data:
        data["correo"] = data["usuario"]
    datos = Validador(data).texto("correo", requerido=True, max_len=150) \
        .texto("contrasena", requerido=True, max_len=200).finalizar()
    usuario = db.session.scalar(db.select(Usuario).where(Usuario.correo == datos["correo"].lower()))
    valido = verificar_password(datos["contrasena"], usuario.password_hash if usuario else HASH_FALSO)
    if not usuario or not valido or not usuario.activo:
        # Mismo mensaje sin importar si falló el correo o la contraseña
        raise ApiError(401, "credenciales_invalidas", "Usuario o contraseña incorrectos.")
    iniciar_sesion(usuario)
    return jsonify({"usuario": usuario.to_dict()})


@bp.post("/logout")
def logout():
    cerrar_sesion()
    return jsonify({"mensaje": "Sesión cerrada."})


@bp.get("/me")
def me():
    return jsonify({"usuario": g.usuario.to_dict()})


@bp.post("/cambiar-contrasena")
def cambiar_contrasena():
    datos = Validador(json_body()).texto("contrasena_actual", requerido=True, max_len=200) \
        .texto("contrasena_nueva", requerido=True, max_len=200).finalizar()
    if not verificar_password(datos["contrasena_actual"], g.usuario.password_hash):
        raise ApiError(400, "datos_invalidos", "Revisa los datos marcados.",
                       {"contrasena_actual": "La contraseña actual no es correcta."})
    if len(datos["contrasena_nueva"]) < 8:
        raise ApiError(400, "datos_invalidos", "Revisa los datos marcados.",
                       {"contrasena_nueva": "Debe tener al menos 8 caracteres."})
    g.usuario.password_hash = hash_password(datos["contrasena_nueva"])
    db.session.commit()
    return jsonify({"mensaje": "Contraseña actualizada."})
