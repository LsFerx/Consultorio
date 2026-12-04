from ..errors import ApiError, no_encontrado
from ..extensions import db
from ..models import Consultante, EstadoConsultante, Expediente
from ..schemas.consultantes import validar_consultante, validar_expediente


def obtener(consultante_id: int) -> Consultante:
    c = db.session.get(Consultante, consultante_id)
    if c is None:
        raise no_encontrado("Consultante")
    return c


def _estado_valido(estado_id: int) -> EstadoConsultante:
    estado = db.session.get(EstadoConsultante, estado_id)
    if estado is None:
        raise ApiError(400, "datos_invalidos", "Revisa los datos marcados.", {"estado_id": "Estado no válido."})
    return estado


def _estado_por_defecto() -> EstadoConsultante:
    estado = db.session.scalar(db.select(EstadoConsultante).where(EstadoConsultante.nombre == "Activo"))
    estado = estado or db.session.scalar(db.select(EstadoConsultante).order_by(EstadoConsultante.id))
    if estado is None:
        raise ApiError(409, "catalogo_vacio", "No hay estados de consultante configurados. Ejecuta el seed.")
    return estado


def consulta_lista(texto: str | None, estado_id: int | None):
    q = db.select(Consultante).order_by(Consultante.nombre_completo)
    if texto:
        patron = f"%{texto.strip()}%"
        q = q.where(db.or_(Consultante.nombre_completo.ilike(patron),
                           Consultante.correo.ilike(patron),
                           Consultante.telefono.ilike(patron)))
    if estado_id:
        q = q.where(Consultante.estado_id == estado_id)
    return q


def crear(data: dict) -> Consultante:
    datos = validar_consultante(data)
    datos_exp = validar_expediente(data.get("expediente") or {}, parcial=True) \
        if isinstance(data.get("expediente"), dict) else {}
    estado = _estado_valido(datos.pop("estado_id")) if datos.get("estado_id") else _estado_por_defecto()
    datos.pop("estado_id", None)
    c = Consultante(estado_id=estado.id, **datos)
    db.session.add(c)
    db.session.flush()
    # El expediente se crea junto con el alta
    db.session.add(Expediente(consultante_id=c.id, **datos_exp))
    return c


def actualizar(c: Consultante, data: dict) -> Consultante:
    datos = validar_consultante(data, parcial=True)
    if "estado_id" in datos:
        if datos["estado_id"] is None:
            datos.pop("estado_id")
        else:
            _estado_valido(datos["estado_id"])
    for campo, valor in datos.items():
        setattr(c, campo, valor)
    return c


def cambiar_estado(c: Consultante, estado_id) -> Consultante:
    if not isinstance(estado_id, int) or isinstance(estado_id, bool):
        raise ApiError(400, "datos_invalidos", "Revisa los datos marcados.", {"estado_id": "Debe ser un número entero."})
    c.estado_id = _estado_valido(estado_id).id
    return c


def obtener_expediente(c: Consultante) -> Expediente:
    if c.expediente is None:   # por si el consultante se importó sin expediente
        db.session.add(Expediente(consultante_id=c.id))
        db.session.flush()
        db.session.refresh(c)
    return c.expediente
