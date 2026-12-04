from sqlalchemy.orm import Mapped, mapped_column

from ..extensions import db
from ..utils import iso
from .base import TimestampMixin

ROLES = ("terapeuta", "admin")


class Usuario(TimestampMixin, db.Model):
    __tablename__ = "usuarios"

    id: Mapped[int] = mapped_column(primary_key=True)
    nombre: Mapped[str] = mapped_column(db.String(150), nullable=False)
    correo: Mapped[str] = mapped_column(db.String(150), unique=True, nullable=False, index=True)
    password_hash: Mapped[str] = mapped_column(db.String(255), nullable=False)
    rol: Mapped[str] = mapped_column(db.String(30), nullable=False, default="terapeuta")
    activo: Mapped[bool] = mapped_column(db.Boolean, nullable=False, default=True)

    def to_dict(self):
        return {
            "id": self.id,
            "nombre": self.nombre,
            "correo": self.correo,
            "rol": self.rol,
            "activo": self.activo,
            "created_at": iso(self.created_at),
        }
