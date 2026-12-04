from flask import Blueprint, jsonify, request

from ..errors import ApiError
from ..extensions import db
from ..models.finanzas import ESTADOS_PAGO, METODOS_PAGO, TIPOS_MOVIMIENTO
from ..services import finanzas as svc
from ..utils import arg_fecha, arg_int, json_body, paginar

bp = Blueprint("finanzas", __name__, url_prefix="/api")


def _arg_opcion(nombre, opciones):
    valor = request.args.get(nombre)
    if valor and valor not in opciones:
        raise ApiError(400, "datos_invalidos", f"'{nombre}' debe ser: {', '.join(opciones)}.")
    return valor


# ----- Pagos -----

@bp.get("/pagos")
def listar_pagos():
    q = svc.consulta_pagos(arg_fecha("desde"), arg_fecha("hasta"), arg_int("consultante_id"),
                           _arg_opcion("metodo_pago", METODOS_PAGO), _arg_opcion("estado_pago", ESTADOS_PAGO))
    return jsonify(paginar(q, lambda p: p.to_dict()))


@bp.post("/pagos")
def crear_pago():
    p = svc.crear_pago(json_body())
    db.session.commit()
    return jsonify({"pago": p.to_dict()}), 201


@bp.get("/pagos/<int:pago_id>")
def detalle_pago(pago_id):
    return jsonify({"pago": svc.obtener_pago(pago_id).to_dict()})


@bp.patch("/pagos/<int:pago_id>/estado")
def estado_pago(pago_id):
    p = svc.cambiar_estado_pago(svc.obtener_pago(pago_id), json_body())
    db.session.commit()
    return jsonify({"pago": p.to_dict()})


# ----- Categorías -----

@bp.get("/categorias-movimiento")
def listar_categorias():
    q = svc.consulta_categorias(_arg_opcion("tipo", TIPOS_MOVIMIENTO),
                                request.args.get("incluir_inactivas") == "1")
    return jsonify({"items": [c.to_dict() for c in db.session.scalars(q).all()]})


@bp.post("/categorias-movimiento")
def crear_categoria():
    cat = svc.crear_categoria(json_body())
    db.session.commit()
    return jsonify({"categoria": cat.to_dict()}), 201


# ----- Movimientos (ingresos y egresos) -----

@bp.get("/movimientos")
def listar_movimientos():
    q = svc.consulta_movimientos(arg_fecha("desde"), arg_fecha("hasta"),
                                 _arg_opcion("tipo", TIPOS_MOVIMIENTO), arg_int("categoria_id"))
    return jsonify(paginar(q, lambda m: m.to_dict()))


@bp.post("/movimientos")
def crear_movimiento():
    m = svc.crear_movimiento(json_body())
    db.session.commit()
    return jsonify({"movimiento": m.to_dict()}), 201


@bp.get("/movimientos/<int:mov_id>")
def detalle_movimiento(mov_id):
    return jsonify({"movimiento": svc.obtener_movimiento(mov_id).to_dict()})


@bp.put("/movimientos/<int:mov_id>")
def actualizar_movimiento(mov_id):
    m = svc.actualizar_movimiento(svc.obtener_movimiento(mov_id), json_body())
    db.session.commit()
    return jsonify({"movimiento": m.to_dict()})


@bp.delete("/movimientos/<int:mov_id>")
def eliminar_movimiento(mov_id):
    svc.eliminar_movimiento(svc.obtener_movimiento(mov_id))
    db.session.commit()
    return jsonify({"mensaje": "Movimiento eliminado."})


# ----- Reportes -----

@bp.get("/reportes/finanzas")
def reporte_finanzas():
    """?desde=2026-01-01&hasta=2026-12-31&agrupar=mes   (agrupar: dia | semana | mes)"""
    return jsonify(svc.reporte(arg_fecha("desde"), arg_fecha("hasta"), request.args.get("agrupar", "mes")))
