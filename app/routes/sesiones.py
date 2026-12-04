from flask import Blueprint, jsonify, request

from ..errors import ApiError
from ..extensions import db
from ..models.sesion import ESTADOS_SESION, MODALIDADES
from ..security.auth import auditar
from ..services import sesiones as svc
from ..utils import arg_fecha, arg_int, json_body

bp = Blueprint("sesiones", __name__, url_prefix="/api/sesiones")


@bp.get("")
def listar():
    """Calendario: /api/sesiones?desde=2026-12-01&hasta=2026-12-07 (sin paginar, rango máx. 366 días)."""
    desde, hasta = arg_fecha("desde"), arg_fecha("hasta")
    if desde and hasta and (hasta - desde).days > 366:
        raise ApiError(400, "datos_invalidos", "El rango máximo es de 366 días.")
    estado, modalidad = request.args.get("estado"), request.args.get("modalidad")
    if estado and estado not in ESTADOS_SESION:
        raise ApiError(400, "datos_invalidos", f"'estado' debe ser: {', '.join(ESTADOS_SESION)}.")
    if modalidad and modalidad not in MODALIDADES:
        raise ApiError(400, "datos_invalidos", f"'modalidad' debe ser: {', '.join(MODALIDADES)}.")
    q = svc.consulta_lista(desde, hasta, arg_int("consultante_id"), estado, modalidad)
    sesiones = db.session.scalars(q.limit(2000)).all()
    # En el calendario no se envían las notas clínicas
    return jsonify({"items": [s.to_dict(incluir_notas=False) for s in sesiones]})


@bp.post("")
def crear():
    s = svc.crear(json_body())
    db.session.commit()
    return jsonify({"sesion": s.to_dict()}), 201


@bp.get("/<int:sesion_id>")
def detalle(sesion_id):
    s = svc.obtener(sesion_id)
    auditar("consultar", "sesion", s.id)
    db.session.commit()
    return jsonify({"sesion": s.to_dict()})


@bp.put("/<int:sesion_id>")
def actualizar(sesion_id):
    s = svc.actualizar(svc.obtener(sesion_id), json_body())
    auditar("modificar", "sesion", s.id)
    db.session.commit()
    return jsonify({"sesion": s.to_dict()})


@bp.patch("/<int:sesion_id>/estado")
def cambiar_estado(sesion_id):
    r = svc.cambiar_estado(svc.obtener(sesion_id), json_body())
    db.session.commit()
    return jsonify({"sesion": r["sesion"].to_dict(),
                    "nueva_sesion": r["nueva_sesion"].to_dict() if r["nueva_sesion"] else None})
