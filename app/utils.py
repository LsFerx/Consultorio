"""Utilidades comunes: fechas, decimales y paginación."""
from datetime import date, datetime
from decimal import Decimal, ROUND_HALF_UP
from zoneinfo import ZoneInfo

from flask import current_app, request

from .errors import ApiError


def zona_horaria() -> ZoneInfo:
    return ZoneInfo(current_app.config["TIMEZONE"])


def ahora() -> datetime:
    """Fecha y hora actual en la zona de la clienta, sin tzinfo (así se guarda en la base)."""
    return datetime.now(zona_horaria()).replace(tzinfo=None)


def hoy() -> date:
    return ahora().date()


def parse_fecha_hora(valor: str) -> datetime:
    """Acepta ISO 8601. Si trae zona horaria, se convierte a la zona de la clienta."""
    texto = valor.strip().replace("Z", "+00:00")
    dt = datetime.fromisoformat(texto)
    if dt.tzinfo is not None:
        dt = dt.astimezone(zona_horaria()).replace(tzinfo=None)
    return dt.replace(microsecond=0)


def parse_fecha(valor: str) -> date:
    return date.fromisoformat(valor.strip()[:10])


def iso(valor):
    if valor is None:
        return None
    if isinstance(valor, datetime):
        return valor.replace(microsecond=0).isoformat()
    return valor.isoformat()


def dinero(valor) -> float | None:
    """Decimal -> número con 2 decimales para el JSON."""
    if valor is None:
        return None
    return float(Decimal(valor).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP))


def json_body() -> dict:
    data = request.get_json(silent=True)
    if not isinstance(data, dict):
        raise ApiError(400, "json_invalido", "El cuerpo de la petición debe ser un objeto JSON.")
    return data


def arg_fecha(nombre: str, requerido=False):
    valor = request.args.get(nombre)
    if not valor:
        if requerido:
            raise ApiError(400, "datos_invalidos", f"El parámetro '{nombre}' es obligatorio.")
        return None
    try:
        return parse_fecha(valor)
    except ValueError:
        raise ApiError(400, "datos_invalidos", f"'{nombre}' debe tener formato AAAA-MM-DD.")


def arg_int(nombre: str):
    valor = request.args.get(nombre)
    if valor in (None, ""):
        return None
    try:
        return int(valor)
    except ValueError:
        raise ApiError(400, "datos_invalidos", f"'{nombre}' debe ser un número entero.")


def paginar(query, serializar):
    """Pagina una consulta de SQLAlchemy con ?page=1&per_page=20 (máx. 100)."""
    try:
        page = max(int(request.args.get("page", 1)), 1)
        per_page = min(max(int(request.args.get("per_page", 20)), 1), 100)
    except ValueError:
        raise ApiError(400, "datos_invalidos", "'page' y 'per_page' deben ser números enteros.")
    from .extensions import db
    total = db.session.scalar(db.select(db.func.count()).select_from(query.order_by(None).subquery()))
    items = db.session.scalars(query.limit(per_page).offset((page - 1) * per_page)).all()
    return {
        "items": [serializar(i) for i in items],
        "total": total,
        "page": page,
        "per_page": per_page,
        "pages": (total + per_page - 1) // per_page,
    }
