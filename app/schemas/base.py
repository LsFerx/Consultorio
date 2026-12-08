"""Validador sencillo de datos de entrada. Junta todos los errores y responde 400 con el detalle por campo."""
import re
from decimal import Decimal, InvalidOperation

from ..errors import ApiError
from ..utils import parse_fecha, parse_fecha_hora

_EMAIL = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")
_URL = re.compile(r"^https?://\S+$")
_TELEFONO = re.compile(r"^\+?[0-9\s().-]+$")


class Validador:
    def __init__(self, data: dict, parcial: bool = False):
        self.data = data or {}
        self.parcial = parcial      # True en actualizaciones: solo se validan los campos enviados
        self.errores: dict[str, str] = {}
        self.limpio: dict = {}

    def _obtener(self, campo, requerido):
        if campo not in self.data:
            if requerido and not self.parcial:
                self.errores[campo] = "Este campo es obligatorio."
            return False, None
        valor = self.data[campo]
        if isinstance(valor, str):
            valor = valor.strip()
        if valor in (None, ""):
            if requerido:
                self.errores[campo] = "Este campo es obligatorio."
                return False, None
            self.limpio[campo] = None
            return False, None
        return True, valor

    def texto(self, campo, requerido=False, max_len=None):
        ok, v = self._obtener(campo, requerido)
        if ok:
            if not isinstance(v, str):
                self.errores[campo] = "Debe ser texto."
            elif max_len and len(v) > max_len:
                self.errores[campo] = f"Máximo {max_len} caracteres."
            else:
                self.limpio[campo] = v
        return self

    def correo(self, campo, requerido=False):
        ok, v = self._obtener(campo, requerido)
        if ok:
            if not isinstance(v, str) or not _EMAIL.match(v) or len(v) > 150:
                self.errores[campo] = "Correo electrónico no válido."
            else:
                self.limpio[campo] = v.lower()
        return self

    def telefono(self, campo, requerido=False):
        ok, v = self._obtener(campo, requerido)
        if ok:
            digitos = re.sub(r"\D", "", v) if isinstance(v, str) else ""
            if (not isinstance(v, str) or len(v) > 30 or not _TELEFONO.fullmatch(v)
                    or not 7 <= len(digitos) <= 15):
                self.errores[campo] = "Escribe un teléfono válido con entre 7 y 15 dígitos."
            else:
                self.limpio[campo] = v
        return self

    def url(self, campo, requerido=False):
        ok, v = self._obtener(campo, requerido)
        if ok:
            if not isinstance(v, str) or not _URL.match(v) or len(v) > 500:
                self.errores[campo] = "Debe ser un enlace válido que empiece con http:// o https://."
            else:
                self.limpio[campo] = v
        return self

    def fecha(self, campo, requerido=False):
        ok, v = self._obtener(campo, requerido)
        if ok:
            try:
                self.limpio[campo] = parse_fecha(str(v))
            except ValueError:
                self.errores[campo] = "Fecha no válida (formato AAAA-MM-DD)."
        return self

    def fecha_hora(self, campo, requerido=False):
        ok, v = self._obtener(campo, requerido)
        if ok:
            try:
                self.limpio[campo] = parse_fecha_hora(str(v))
            except ValueError:
                self.errores[campo] = "Fecha y hora no válidas (formato ISO 8601, p. ej. 2026-12-03T10:00)."
        return self

    def decimal(self, campo, requerido=False, minimo=None):
        ok, v = self._obtener(campo, requerido)
        if ok:
            if isinstance(v, bool):
                self.errores[campo] = "Debe ser un número."
                return self
            try:
                d = Decimal(str(v)).quantize(Decimal("0.01"))
            except (InvalidOperation, ValueError):
                self.errores[campo] = "Debe ser un número."
                return self
            if not d.is_finite() or d.as_tuple().exponent < -2 or abs(d) >= Decimal("10000000000"):
                self.errores[campo] = "Monto fuera de rango."
            elif minimo is not None and d <= minimo:
                self.errores[campo] = f"Debe ser mayor que {minimo}."
            else:
                self.limpio[campo] = d
        return self

    def entero(self, campo, requerido=False, minimo=None):
        ok, v = self._obtener(campo, requerido)
        if ok:
            if isinstance(v, bool):
                self.errores[campo] = "Debe ser un número entero."
                return self
            try:
                n = int(v)
                if str(v).strip() != str(n) and not isinstance(v, int):
                    raise ValueError
            except (ValueError, TypeError):
                self.errores[campo] = "Debe ser un número entero."
                return self
            if minimo is not None and n < minimo:
                self.errores[campo] = f"Debe ser al menos {minimo}."
            else:
                self.limpio[campo] = n
        return self

    def booleano(self, campo, requerido=False):
        ok, v = self._obtener(campo, requerido)
        if ok:
            if isinstance(v, bool):
                self.limpio[campo] = v
            else:
                self.errores[campo] = "Debe ser true o false."
        return self

    def opcion(self, campo, opciones, requerido=False):
        ok, v = self._obtener(campo, requerido)
        if ok:
            if v not in opciones:
                self.errores[campo] = f"Valor no válido. Opciones: {', '.join(opciones)}."
            else:
                self.limpio[campo] = v
        return self

    def error(self, campo, mensaje):
        self.errores[campo] = mensaje
        return self

    def finalizar(self) -> dict:
        if self.errores:
            raise ApiError(400, "datos_invalidos", "Revisa los datos marcados.", self.errores)
        return self.limpio
