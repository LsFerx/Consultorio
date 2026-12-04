from datetime import timedelta

from ..models.sesion import ESTADOS_SESION, MODALIDADES
from .base import Validador


def validar_sesion(data: dict, parcial=False) -> dict:
    """Acepta fecha_hora_fin o duracion_minutos (si no se envía ninguno, 60 minutos)."""
    v = Validador(data, parcial)
    if not parcial:
        v.entero("consultante_id", requerido=True, minimo=1)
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
    if datos.get("fecha_hora_inicio") and not datos.get("fecha_hora_fin"):
        if duracion or not parcial:
            datos["fecha_hora_fin"] = datos["fecha_hora_inicio"] + timedelta(minutes=duracion or 60)
    return datos


def validar_cambio_estado(data: dict) -> dict:
    v = Validador(data)
    v.opcion("estado_sesion", ESTADOS_SESION, requerido=True)
    v.fecha_hora("nueva_fecha_hora_inicio")
    v.fecha_hora("nueva_fecha_hora_fin")
    v.entero("duracion_minutos", minimo=1)
    datos = v.finalizar()
    if datos["estado_sesion"] == "reprogramada" and not datos.get("nueva_fecha_hora_inicio"):
        v.error("nueva_fecha_hora_inicio", "Indica la nueva fecha y hora para reprogramar.").finalizar()
    return datos
