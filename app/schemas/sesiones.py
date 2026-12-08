from datetime import timedelta

from ..models.sesion import ESTADOS_SESION, MODALIDADES
from ..utils import FECHA_HORA_MAXIMA
from .base import Validador


def validar_sesion(data: dict, parcial=False) -> dict:
    """Acepta fecha_hora_fin o duracion_minutos (si no se envía ninguno, 60 minutos)."""
    v = Validador(data, parcial)
    if not parcial:
        v.entero("consultante_id", requerido=True, minimo=1)
        v.opcion("estado_sesion", ("programada", "realizada"))
    v.fecha_hora("fecha_hora_inicio", requerido=True)
    v.fecha_hora("fecha_hora_fin")
    v.entero("duracion_minutos", minimo=1)
    v.opcion("modalidad", MODALIDADES, requerido=True)
    v.url("enlace_meet")
    v.texto("notas_sesion")
    v.texto("mapa_seguimiento")
    v.texto("origen_migracion", max_len=50)
    datos = v.finalizar()

    duracion = datos.pop("duracion_minutos", None)
    if duracion is not None and duracion > 1440:
        raise Validador(data).error("duracion_minutos", "La duración máxima es de 1440 minutos.").finalizar()
    if datos.get("fecha_hora_inicio") and not datos.get("fecha_hora_fin"):
        if duracion or not parcial:
            try:
                fin = datos["fecha_hora_inicio"] + timedelta(minutes=duracion or 60)
            except OverflowError:
                raise Validador(data).error("fecha_hora_fin", "La fecha final queda fuera del rango admitido.").finalizar()
            if fin > FECHA_HORA_MAXIMA:
                raise Validador(data).error("fecha_hora_fin", "La fecha final debe ser anterior al año 2101.").finalizar()
            datos["fecha_hora_fin"] = fin
    return datos


def validar_cambio_estado(data: dict) -> dict:
    v = Validador(data)
    v.opcion("estado_sesion", ESTADOS_SESION, requerido=True)
    v.fecha_hora("nueva_fecha_hora_inicio")
    v.fecha_hora("nueva_fecha_hora_fin")
    v.entero("duracion_minutos", minimo=1)
    datos = v.finalizar()
    if datos.get("duracion_minutos", 0) > 1440:
        raise Validador(data).error("duracion_minutos", "La duración máxima es de 1440 minutos.").finalizar()
    if datos["estado_sesion"] == "reprogramada" and not datos.get("nueva_fecha_hora_inicio"):
        v.error("nueva_fecha_hora_inicio", "Indica la nueva fecha y hora para reprogramar.").finalizar()
    return datos
