from datetime import datetime

from sqlalchemy.orm import Mapped, mapped_column

from ..extensions import db
from ..utils import iso
from .base import _ahora


class Auditoria(db.Model):
    """Quién consultó o modificó un expediente (y otras acciones sensibles)."""
    __tablename__ = "auditoria"

    id: Mapped[int] = mapped_column(primary_key=True)
    usuario_id: Mapped[int | None] = mapped_column(db.ForeignKey("usuarios.id"))
    accion: Mapped[str] = mapped_column(db.String(30), nullable=False)      # consultar, crear, modificar...
    entidad: Mapped[str] = mapped_column(db.String(50), nullable=False)     # expediente, consultante...
    entidad_id: Mapped[int | None] = mapped_column(db.Integer)
    fecha: Mapped[datetime] = mapped_column(db.DateTime, default=_ahora, nullable=False)

    def to_dict(self):
        return {"id": self.id, "usuario_id": self.usuario_id, "accion": self.accion,
                "entidad": self.entidad, "entidad_id": self.entidad_id, "fecha": iso(self.fecha)}
