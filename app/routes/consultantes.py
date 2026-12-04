from flask import Blueprint, jsonify, request, send_file
from io import BytesIO

from ..extensions import db
from ..models import EstadoConsultante, Sesion
from ..schemas.consultantes import validar_expediente, validar_terminos
from ..security.auth import auditar
from ..services import consultantes as svc
from ..services import finanzas as svc_fin
from ..services import sesiones as svc_ses
from ..services.terminos import generar_pdf
from ..utils import ahora, arg_int, json_body, paginar

bp = Blueprint("consultantes", __name__, url_prefix="/api")


# ----- Catálogo de estados -----

@bp.get("/estados-consultante")
def estados():
    estados = db.session.scalars(db.select(EstadoConsultante).order_by(EstadoConsultante.id)).all()
    return jsonify({"items": [e.to_dict() for e in estados]})


# ----- Consultantes -----

@bp.get("/consultantes")
def listar():
    q = svc.consulta_lista(request.args.get("q"), arg_int("estado_id"))
    return jsonify(paginar(q, lambda c: c.to_resumen()))


@bp.post("/consultantes")
def crear():
    c = svc.crear(json_body())
    auditar("crear", "consultante", c.id)
    db.session.commit()
    return jsonify({"consultante": c.to_dict(), "expediente": c.expediente.to_dict()}), 201


@bp.get("/consultantes/<int:consultante_id>")
def detalle(consultante_id):
    c = svc.obtener(consultante_id)
    auditar("consultar", "consultante", c.id)
    db.session.commit()
    return jsonify({"consultante": c.to_dict()})


@bp.put("/consultantes/<int:consultante_id>")
def actualizar(consultante_id):
    c = svc.actualizar(svc.obtener(consultante_id), json_body())
    auditar("modificar", "consultante", c.id)
    db.session.commit()
    return jsonify({"consultante": c.to_dict()})


@bp.patch("/consultantes/<int:consultante_id>/estado")
def cambiar_estado(consultante_id):
    # No se borran consultantes: los que finalizan cambian de estado
    c = svc.cambiar_estado(svc.obtener(consultante_id), json_body().get("estado_id"))
    auditar("cambiar_estado", "consultante", c.id)
    db.session.commit()
    db.session.refresh(c)
    return jsonify({"consultante": c.to_dict()})


# ----- Expediente -----

@bp.get("/consultantes/<int:consultante_id>/expediente")
def ver_expediente(consultante_id):
    c = svc.obtener(consultante_id)
    exp = svc.obtener_expediente(c)
    auditar("consultar", "expediente", exp.id)
    db.session.commit()
    return jsonify({"consultante": c.to_dict(), "expediente": exp.to_dict()})


@bp.put("/consultantes/<int:consultante_id>/expediente")
def actualizar_expediente(consultante_id):
    exp = svc.obtener_expediente(svc.obtener(consultante_id))
    for campo, valor in validar_expediente(json_body()).items():
        setattr(exp, campo, valor)
    auditar("modificar", "expediente", exp.id)
    db.session.commit()
    return jsonify({"expediente": exp.to_dict()})


@bp.get("/consultantes/<int:consultante_id>/terminos")
def terminos_pdf(consultante_id):
    c = svc.obtener(consultante_id)
    pdf = generar_pdf(c)
    descargar = request.args.get("descargar") == "1"
    return send_file(BytesIO(pdf), mimetype="application/pdf", as_attachment=descargar,
                     download_name=f"terminos_consultante_{c.id}.pdf")


@bp.post("/consultantes/<int:consultante_id>/terminos/aceptacion")
def terminos_aceptacion(consultante_id):
    exp = svc.obtener_expediente(svc.obtener(consultante_id))
    datos = validar_terminos(json_body())
    if "terminos_enviados" in datos:
        exp.terminos_enviados = datos["terminos_enviados"]
    if "terminos_aceptados" in datos:
        exp.terminos_aceptados = datos["terminos_aceptados"]
        exp.fecha_aceptacion_terminos = ahora() if datos["terminos_aceptados"] else None
        if datos["terminos_aceptados"]:
            exp.terminos_enviados = True
    auditar("terminos", "expediente", exp.id)
    db.session.commit()
    return jsonify({"expediente": exp.to_dict()})


# ----- Historiales del consultante -----

@bp.get("/consultantes/<int:consultante_id>/sesiones")
def historial_sesiones(consultante_id):
    svc.obtener(consultante_id)
    q = svc_ses.consulta_lista(consultante_id=consultante_id, estado=request.args.get("estado"))
    q = q.order_by(None).order_by(Sesion.fecha_hora_inicio.desc())
    return jsonify(paginar(q, lambda s: s.to_dict()))


@bp.get("/consultantes/<int:consultante_id>/seguimiento")
def mapa_seguimiento(consultante_id):
    c = svc.obtener(consultante_id)
    auditar("consultar", "seguimiento", c.id)
    db.session.commit()
    return jsonify(svc_ses.seguimiento(c))


@bp.get("/consultantes/<int:consultante_id>/pagos")
def pagos_consultante(consultante_id):
    svc.obtener(consultante_id)
    return jsonify(paginar(svc_fin.consulta_pagos(consultante_id=consultante_id), lambda p: p.to_dict()))
