from collections import defaultdict
from datetime import date, timedelta
from decimal import Decimal

from ..errors import ApiError, no_encontrado
from ..extensions import db
from ..models import CategoriaMovimiento, MovimientoFinanciero, Pago, Sesion
from ..schemas.finanzas import (validar_categoria, validar_estado_pago, validar_movimiento,
                                validar_pago)
from ..utils import dinero, hoy
from . import consultantes as svc_consultantes

CATEGORIA_PAGOS = "Pago de sesión"   # categoría de ingreso usada para los pagos de consultantes


# ---------- Pagos ----------

def obtener_pago(pago_id: int) -> Pago:
    p = db.session.get(Pago, pago_id)
    if p is None:
        raise no_encontrado("Pago")
    return p


def consulta_pagos(desde=None, hasta=None, consultante_id=None, metodo=None, estado=None):
    q = db.select(Pago).order_by(Pago.fecha_pago.desc(), Pago.id.desc())
    if desde:
        q = q.where(Pago.fecha_pago >= desde)
    if hasta:
        q = q.where(Pago.fecha_pago <= hasta)
    if consultante_id:
        q = q.where(Pago.consultante_id == consultante_id)
    if metodo:
        q = q.where(Pago.metodo_pago == metodo)
    if estado:
        q = q.where(Pago.estado_pago == estado)
    return q


def _categoria_pagos() -> CategoriaMovimiento:
    cat = db.session.scalar(db.select(CategoriaMovimiento).where(
        CategoriaMovimiento.tipo == "ingreso", CategoriaMovimiento.nombre == CATEGORIA_PAGOS))
    if cat is None:
        cat = CategoriaMovimiento(tipo="ingreso", nombre=CATEGORIA_PAGOS,
                                  descripcion="Ingresos por pagos de consultantes")
        db.session.add(cat)
        db.session.flush()
    return cat


def _sincronizar_movimiento(p: Pago):
    """Regla: un pago 'pagado' siempre tiene su movimiento de ingreso; si no está pagado, no lo tiene."""
    if p.estado_pago == "pagado":
        if p.movimiento is None:
            db.session.add(MovimientoFinanciero(
                categoria_id=_categoria_pagos().id, pago=p, tipo="ingreso", monto=p.monto,
                fecha_movimiento=p.fecha_pago, metodo_pago=p.metodo_pago,
                descripcion=f"Pago de {p.consultante.nombre_completo}" if p.consultante else "Pago de consultante",
                origen_migracion=p.origen_migracion))
        else:
            p.movimiento.monto = p.monto
            p.movimiento.fecha_movimiento = p.fecha_pago
            p.movimiento.metodo_pago = p.metodo_pago
    elif p.movimiento is not None:
        db.session.delete(p.movimiento)


def crear_pago(data: dict) -> Pago:
    datos = validar_pago(data)
    c = svc_consultantes.obtener(datos["consultante_id"])
    if datos.get("sesion_id"):
        s = db.session.get(Sesion, datos["sesion_id"])
        if s is None or s.consultante_id != c.id:
            raise ApiError(400, "datos_invalidos", "Revisa los datos marcados.",
                           {"sesion_id": "La sesión no existe o no pertenece a este consultante."})
        if s.estado_sesion in ("cancelada", "reprogramada"):
            raise ApiError(409, "sesion_no_pagable", "No se puede registrar un pago para una sesión cancelada o reprogramada.")
        pago_existente = db.session.scalar(db.select(Pago.id).where(
            Pago.sesion_id == s.id, Pago.estado_pago != "cancelado").limit(1))
        if pago_existente is not None:
            raise ApiError(409, "duplicado", "Esta sesión ya tiene un pago activo registrado.",
                           {"sesion_id": "La sesión ya tiene un pago asociado."})
    datos["fecha_pago"] = datos.get("fecha_pago") or hoy()
    datos["estado_pago"] = datos.get("estado_pago") or "pagado"
    p = Pago(**datos)
    p.consultante = c
    db.session.add(p)
    db.session.flush()
    _sincronizar_movimiento(p)   # misma transacción: pago y movimiento nunca quedan desincronizados
    db.session.flush()
    db.session.refresh(p)
    return p


def cambiar_estado_pago(p: Pago, data: dict) -> Pago:
    p.estado_pago = validar_estado_pago(data)["estado_pago"]
    _sincronizar_movimiento(p)
    db.session.flush()
    db.session.refresh(p)
    return p


# ---------- Categorías ----------

def consulta_categorias(tipo=None, incluir_inactivas=False):
    q = db.select(CategoriaMovimiento).order_by(CategoriaMovimiento.tipo, CategoriaMovimiento.nombre)
    if tipo:
        q = q.where(CategoriaMovimiento.tipo == tipo)
    if not incluir_inactivas:
        q = q.where(CategoriaMovimiento.activo.is_(True))
    return q


def crear_categoria(data: dict) -> CategoriaMovimiento:
    datos = validar_categoria(data)
    existe = db.session.scalar(db.select(CategoriaMovimiento).where(
        CategoriaMovimiento.tipo == datos["tipo"],
        db.func.lower(CategoriaMovimiento.nombre) == datos["nombre"].lower()))
    if existe:
        raise ApiError(409, "duplicado", "Ya existe una categoría con ese nombre.")
    cat = CategoriaMovimiento(**datos)
    db.session.add(cat)
    return cat


# ---------- Movimientos ----------

def obtener_movimiento(mov_id: int) -> MovimientoFinanciero:
    m = db.session.get(MovimientoFinanciero, mov_id)
    if m is None:
        raise no_encontrado("Movimiento")
    return m


def consulta_movimientos(desde=None, hasta=None, tipo=None, categoria_id=None):
    q = db.select(MovimientoFinanciero).order_by(MovimientoFinanciero.fecha_movimiento.desc(),
                                                  MovimientoFinanciero.id.desc())
    if desde:
        q = q.where(MovimientoFinanciero.fecha_movimiento >= desde)
    if hasta:
        q = q.where(MovimientoFinanciero.fecha_movimiento <= hasta)
    if tipo:
        q = q.where(MovimientoFinanciero.tipo == tipo)
    if categoria_id:
        q = q.where(MovimientoFinanciero.categoria_id == categoria_id)
    return q


def _validar_categoria_tipo(categoria_id: int, tipo: str):
    cat = db.session.get(CategoriaMovimiento, categoria_id)
    if cat is None or not cat.activo:
        raise ApiError(400, "datos_invalidos", "Revisa los datos marcados.", {"categoria_id": "Categoría no válida."})
    if cat.tipo != tipo:
        raise ApiError(400, "datos_invalidos", "Revisa los datos marcados.",
                       {"categoria_id": f"La categoría es de tipo '{cat.tipo}' y el movimiento es '{tipo}'."})


def _bloquear_si_viene_de_pago(m: MovimientoFinanciero):
    if m.pago_id is not None:
        raise ApiError(409, "movimiento_de_pago",
                       "Este ingreso proviene de un pago. Modifica o cancela el pago en su lugar.")


def crear_movimiento(data: dict) -> MovimientoFinanciero:
    datos = validar_movimiento(data)
    _validar_categoria_tipo(datos["categoria_id"], datos["tipo"])
    datos["fecha_movimiento"] = datos.get("fecha_movimiento") or hoy()
    m = MovimientoFinanciero(**datos)
    db.session.add(m)
    db.session.flush()
    db.session.refresh(m)
    return m


def actualizar_movimiento(m: MovimientoFinanciero, data: dict) -> MovimientoFinanciero:
    _bloquear_si_viene_de_pago(m)
    datos = validar_movimiento(data, parcial=True)
    if "fecha_movimiento" in datos and datos["fecha_movimiento"] is None:
        datos.pop("fecha_movimiento")
    tipo = datos.get("tipo", m.tipo)
    categoria_id = datos.get("categoria_id", m.categoria_id)
    _validar_categoria_tipo(categoria_id, tipo)
    for campo, valor in datos.items():
        setattr(m, campo, valor)
    db.session.flush()
    db.session.refresh(m)
    return m


def eliminar_movimiento(m: MovimientoFinanciero):
    _bloquear_si_viene_de_pago(m)
    db.session.delete(m)


# ---------- Reportes ----------

def _clave_periodo(f: date, agrupar: str) -> str:
    if agrupar == "dia":
        return f.isoformat()
    if agrupar == "semana":   # lunes de la semana
        return (f - timedelta(days=f.weekday())).isoformat()
    return f.strftime("%Y-%m")


def _periodos(desde: date, hasta: date, agrupar: str) -> list[str]:
    claves, f = [], desde
    while f <= hasta:
        clave = _clave_periodo(f, agrupar)
        if not claves or claves[-1] != clave:
            claves.append(clave)
        f += timedelta(days=1)
    return claves


def reporte(desde: date | None, hasta: date | None, agrupar: str) -> dict:
    hasta = hasta or hoy()
    desde = desde or hasta.replace(day=1)
    if desde > hasta:
        raise ApiError(400, "datos_invalidos", "'desde' no puede ser posterior a 'hasta'.")
    if (hasta - desde).days > 3660:
        raise ApiError(400, "datos_invalidos", "El periodo máximo es de 10 años.")
    if agrupar not in ("dia", "semana", "mes"):
        raise ApiError(400, "datos_invalidos", "'agrupar' debe ser dia, semana o mes.")

    movimientos = db.session.scalars(consulta_movimientos(desde, hasta)).all()
    cero = Decimal("0")
    serie = {k: {"ingresos": cero, "egresos": cero} for k in _periodos(desde, hasta, agrupar)}
    por_categoria = defaultdict(lambda: cero)
    por_metodo = defaultdict(lambda: cero)
    total = {"ingreso": cero, "egreso": cero}

    for m in movimientos:
        monto = Decimal(m.monto)
        total[m.tipo] += monto
        serie[_clave_periodo(m.fecha_movimiento, agrupar)]["ingresos" if m.tipo == "ingreso" else "egresos"] += monto
        por_categoria[(m.tipo, m.categoria.nombre if m.categoria else "Sin categoría")] += monto
        if m.tipo == "ingreso":
            por_metodo[m.metodo_pago or "sin_especificar"] += monto

    return {
        "periodo": {"desde": desde.isoformat(), "hasta": hasta.isoformat(), "agrupar": agrupar},
        "totales": {"ingresos": dinero(total["ingreso"]), "egresos": dinero(total["egreso"]),
                    "balance": dinero(total["ingreso"] - total["egreso"])},
        "serie": [{"periodo": k, "ingresos": dinero(v["ingresos"]), "egresos": dinero(v["egresos"]),
                   "balance": dinero(v["ingresos"] - v["egresos"])} for k, v in serie.items()],
        "por_categoria": [{"tipo": t, "categoria": n, "total": dinero(v)}
                          for (t, n), v in sorted(por_categoria.items(), key=lambda x: (x[0][0], -x[1]))],
        "ingresos_por_metodo": [{"metodo_pago": k, "total": dinero(v)} for k, v in por_metodo.items()],
    }
