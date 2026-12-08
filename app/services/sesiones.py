from collections import Counter
from datetime import datetime, timedelta

from flask import g

from ..errors import ApiError, no_encontrado
from ..extensions import db
from ..models import Consultante, Sesion
from ..models.sesion import ESTADOS_ACTIVOS
from ..schemas.sesiones import validar_cambio_estado, validar_sesion
from ..utils import FECHA_HORA_MAXIMA, FECHA_HORA_MINIMA, ahora, iso
from . import consultantes as svc_consultantes


def obtener(sesion_id: int) -> Sesion:
    s = db.session.get(Sesion, sesion_id)
    if s is None:
        raise no_encontrado("Sesión")
    return s


def consulta_lista(desde=None, hasta=None, consultante_id=None, estado=None, modalidad=None):
    q = db.select(Sesion).order_by(Sesion.fecha_hora_inicio)
    if desde:
        q = q.where(Sesion.fecha_hora_inicio >= datetime.combine(desde, datetime.min.time()))
    if hasta:   # hasta es inclusivo (todo el día)
        q = q.where(Sesion.fecha_hora_inicio < datetime.combine(hasta + timedelta(days=1), datetime.min.time()))
    if consultante_id:
        q = q.where(Sesion.consultante_id == consultante_id)
    if estado:
        q = q.where(Sesion.estado_sesion == estado)
    if modalidad:
        q = q.where(Sesion.modalidad == modalidad)
    return q


def verificar_traslape(usuario_id: int, inicio: datetime, fin: datetime, excluir_id: int | None = None):
    """Regla: un mismo usuario no puede tener dos sesiones activas que se traslapen."""
    if not FECHA_HORA_MINIMA <= inicio <= FECHA_HORA_MAXIMA:
        raise ApiError(400, "datos_invalidos", "La fecha de inicio debe estar entre 1900 y 2100.",
                       {"fecha_hora_inicio": "Fecha fuera del rango admitido."})
    if not FECHA_HORA_MINIMA <= fin <= FECHA_HORA_MAXIMA:
        raise ApiError(400, "datos_invalidos", "La fecha final debe estar entre 1900 y 2100.",
                       {"fecha_hora_fin": "Fecha fuera del rango admitido."})
    if fin <= inicio:
        raise ApiError(400, "datos_invalidos", "Revisa los datos marcados.",
                       {"fecha_hora_fin": "Debe ser posterior a la hora de inicio."})
    q = db.select(Sesion).where(
        Sesion.usuario_id == usuario_id,
        Sesion.estado_sesion.in_(ESTADOS_ACTIVOS),
        Sesion.fecha_hora_inicio < fin,
        Sesion.fecha_hora_fin > inicio,
    )
    if excluir_id:
        q = q.where(Sesion.id != excluir_id)
    choque = db.session.scalar(q.limit(1))
    if choque:
        raise ApiError(409, "traslape_horario",
                       "Ya existe una sesión en ese horario.",
                       {"sesion_existente": {"id": choque.id,
                                             "fecha_hora_inicio": iso(choque.fecha_hora_inicio),
                                             "fecha_hora_fin": iso(choque.fecha_hora_fin)}})


def _normalizar_meet(s: Sesion):
    # El enlace de Meet solo tiene sentido en sesiones en línea
    if s.modalidad == "presencial":
        s.enlace_meet = None


def crear(data: dict) -> Sesion:
    datos = validar_sesion(data)
    svc_consultantes.obtener(datos["consultante_id"])
    estado = datos.pop("estado_sesion", "programada")
    verificar_traslape(g.usuario.id, datos["fecha_hora_inicio"], datos["fecha_hora_fin"])
    s = Sesion(usuario_id=g.usuario.id, estado_sesion=estado, **datos)
    _normalizar_meet(s)
    db.session.add(s)
    return s


def actualizar(s: Sesion, data: dict) -> Sesion:
    datos = validar_sesion(data, parcial=True)
    if "fecha_hora_inicio" in datos and "fecha_hora_fin" not in datos:
        # Conserva la duración original si solo se mueve el inicio
        datos["fecha_hora_fin"] = datos["fecha_hora_inicio"] + (s.fecha_hora_fin - s.fecha_hora_inicio)
    for campo in ("fecha_hora_inicio", "fecha_hora_fin", "modalidad"):
        if campo in datos and datos[campo] is None:
            datos.pop(campo)
    inicio = datos.get("fecha_hora_inicio", s.fecha_hora_inicio)
    fin = datos.get("fecha_hora_fin", s.fecha_hora_fin)
    if not FECHA_HORA_MINIMA <= inicio <= FECHA_HORA_MAXIMA:
        raise ApiError(400, "datos_invalidos", "La fecha de inicio debe estar entre 1900 y 2100.",
                       {"fecha_hora_inicio": "Fecha fuera del rango admitido."})
    if not FECHA_HORA_MINIMA <= fin <= FECHA_HORA_MAXIMA:
        raise ApiError(400, "datos_invalidos", "La fecha final debe estar entre 1900 y 2100.",
                       {"fecha_hora_fin": "Fecha fuera del rango admitido."})
    if s.estado_sesion in ESTADOS_ACTIVOS:
        verificar_traslape(s.usuario_id, inicio, fin, excluir_id=s.id)
    elif fin <= inicio:
        verificar_traslape(s.usuario_id, inicio, fin, excluir_id=s.id)
    for campo, valor in datos.items():
        setattr(s, campo, valor)
    _normalizar_meet(s)
    return s


def cambiar_estado(s: Sesion, data: dict) -> dict:
    """Cancelar, marcar como realizada o reprogramar.
    Reprogramar conserva la sesión original (estado 'reprogramada') y crea una nueva 'programada'."""
    datos = validar_cambio_estado(data)
    nuevo = datos["estado_sesion"]
    if s.estado_sesion in ("cancelada", "reprogramada") and nuevo != s.estado_sesion:
        raise ApiError(409, "estado_final", f"La sesión ya está {s.estado_sesion} y no puede cambiar de estado.")
    if s.estado_sesion == "realizada" and nuevo != "realizada":
        raise ApiError(409, "estado_final", "Una sesión realizada no puede cambiar a otro estado.")

    if nuevo == "reprogramada":
        inicio = datos["nueva_fecha_hora_inicio"]
        fin = datos.get("nueva_fecha_hora_fin") or (
            inicio + (timedelta(minutes=datos["duracion_minutos"]) if datos.get("duracion_minutos")
                      else s.fecha_hora_fin - s.fecha_hora_inicio))
        verificar_traslape(s.usuario_id, inicio, fin, excluir_id=s.id)
        nueva = Sesion(consultante_id=s.consultante_id, usuario_id=s.usuario_id,
                       fecha_hora_inicio=inicio, fecha_hora_fin=fin, modalidad=s.modalidad,
                       estado_sesion="programada", enlace_meet=s.enlace_meet)
        s.estado_sesion = "reprogramada"
        db.session.add(nueva)
        db.session.flush()
        return {"sesion": s, "nueva_sesion": nueva}

    if nuevo in ESTADOS_ACTIVOS and s.estado_sesion not in ESTADOS_ACTIVOS:
        verificar_traslape(s.usuario_id, s.fecha_hora_inicio, s.fecha_hora_fin, excluir_id=s.id)
    s.estado_sesion = nuevo
    return {"sesion": s, "nueva_sesion": None}


def seguimiento(c: Consultante) -> dict:
    """Datos para el 'mapa de seguimiento': línea de sesiones y resumen (propuesta del front)."""
    sesiones = db.session.scalars(
        db.select(Sesion).where(Sesion.consultante_id == c.id).order_by(Sesion.fecha_hora_inicio)).all()
    realizadas = [s for s in sesiones if s.estado_sesion == "realizada"]
    momento = ahora()
    proxima = next((s for s in sesiones if s.estado_sesion == "programada" and s.fecha_hora_inicio >= momento), None)
    conteo = Counter(s.modalidad for s in realizadas)
    return {
        "consultante": c.to_resumen(),
        "recorrido": [{"numero": i + 1, "id": s.id, "fecha_hora_inicio": iso(s.fecha_hora_inicio),
                       "modalidad": s.modalidad, "mapa_seguimiento": s.mapa_seguimiento}
                      for i, s in enumerate(realizadas)],
        "proxima_sesion": proxima.to_dict(incluir_notas=False) if proxima else None,
        "resumen": {
            "sesiones_realizadas": len(realizadas),
            "sesiones_canceladas": sum(1 for s in sesiones if s.estado_sesion == "cancelada"),
            "modalidad_mas_frecuente": conteo.most_common(1)[0][0] if conteo else None,
            "ultima_sesion": iso(realizadas[-1].fecha_hora_inicio) if realizadas else None,
        },
    }
