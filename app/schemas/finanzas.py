from decimal import Decimal

from ..models.finanzas import ESTADOS_PAGO, METODOS_PAGO, TIPOS_MOVIMIENTO
from .base import Validador


def validar_pago(data: dict) -> dict:
    v = Validador(data)
    v.entero("consultante_id", requerido=True, minimo=1)
    v.entero("sesion_id", minimo=1)
    v.decimal("monto", requerido=True, minimo=Decimal("0"))
    v.fecha("fecha_pago")                       # por defecto: hoy
    v.opcion("metodo_pago", METODOS_PAGO, requerido=True)
    v.opcion("estado_pago", ESTADOS_PAGO)       # por defecto: pagado
    v.texto("comprobante_ref", max_len=255)
    v.texto("origen_migracion", max_len=50)
    return v.finalizar()


def validar_estado_pago(data: dict) -> dict:
    return Validador(data).opcion("estado_pago", ESTADOS_PAGO, requerido=True).finalizar()


def validar_movimiento(data: dict, parcial=False) -> dict:
    v = Validador(data, parcial)
    v.opcion("tipo", TIPOS_MOVIMIENTO, requerido=True)
    v.entero("categoria_id", requerido=True, minimo=1)
    v.decimal("monto", requerido=True, minimo=Decimal("0"))
    v.fecha("fecha_movimiento")                    # por defecto: hoy
    v.opcion("metodo_pago", METODOS_PAGO)
    v.texto("descripcion", max_len=255)
    v.texto("origen_migracion", max_len=50)
    return v.finalizar()


def validar_categoria(data: dict) -> dict:
    v = Validador(data)
    v.opcion("tipo", TIPOS_MOVIMIENTO, requerido=True)
    v.texto("nombre", requerido=True, max_len=100)
    v.texto("descripcion", max_len=255)
    return v.finalizar()
