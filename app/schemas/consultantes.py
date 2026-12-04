from .base import Validador


def validar_consultante(data: dict, parcial=False) -> dict:
    v = Validador(data, parcial)
    v.texto("nombre_completo", requerido=True, max_len=200)
    v.texto("telefono", max_len=30)
    v.correo("correo")
    v.fecha("fecha_nacimiento")
    v.texto("notas_generales")
    v.entero("estado_id", minimo=1)
    v.texto("origen_migracion", max_len=50)
    datos = v.finalizar()
    from ..utils import hoy
    if datos.get("fecha_nacimiento") and datos["fecha_nacimiento"] > hoy():
        v.error("fecha_nacimiento", "No puede ser una fecha futura.").finalizar()
    return datos


def validar_expediente(data: dict, parcial=True) -> dict:
    v = Validador(data, parcial)
    v.texto("motivo_consulta")
    v.texto("antecedentes")
    return v.finalizar()


def validar_terminos(data: dict) -> dict:
    v = Validador(data, parcial=True)
    v.booleano("terminos_enviados")
    v.booleano("terminos_aceptados")
    datos = v.finalizar()
    if not datos:
        v.error("terminos_aceptados", "Envía terminos_enviados y/o terminos_aceptados.").finalizar()
    return datos
