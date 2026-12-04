"""Datos para la pantalla de Inicio (propuesta del front, por confirmar con la clienta)."""
from datetime import datetime, timedelta

from flask import Blueprint, jsonify

from ..extensions import db
from ..models import Consultante, EstadoConsultante, Sesion
from ..services import finanzas as svc_fin
from ..utils import hoy

bp = Blueprint("resumen", __name__, url_prefix="/api")


@bp.get("/resumen")
def resumen():
    dia = hoy()
    lunes = dia - timedelta(days=dia.weekday())
    activos = db.session.scalar(db.select(db.func.count(Consultante.id)).join(EstadoConsultante)
                                .where(EstadoConsultante.nombre == "Activo"))
    sesiones_semana = db.session.scalars(
        db.select(Sesion).where(Sesion.fecha_hora_inicio >= datetime.combine(lunes, datetime.min.time()),
                                Sesion.fecha_hora_inicio < datetime.combine(lunes + timedelta(days=7), datetime.min.time()),
                                Sesion.estado_sesion.in_(("programada", "realizada")))
        .order_by(Sesion.fecha_hora_inicio)).all()
    finanzas_mes = svc_fin.reporte(dia.replace(day=1), dia, "mes")["totales"]
    return jsonify({
        "consultantes_activos": activos,
        "semana": {"desde": lunes.isoformat(), "hasta": (lunes + timedelta(days=6)).isoformat()},
        "sesiones_semana": [s.to_dict(incluir_notas=False) for s in sesiones_semana],
        "finanzas_mes": finanzas_mes,
    })
