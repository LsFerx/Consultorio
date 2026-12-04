from datetime import date, datetime

from sqlalchemy.orm import Mapped, mapped_column, relationship

from ..extensions import db
from ..utils import iso
from .base import TimestampMixin


class EstadoConsultante(db.Model):
    """Catálogo configurable: Activo, En pausa, Alta..."""
    __tablename__ = "estados_consultante"

    id: Mapped[int] = mapped_column(primary_key=True)
    nombre: Mapped[str] = mapped_column(db.String(50), unique=True, nullable=False)
    descripcion: Mapped[str | None] = mapped_column(db.String(255))

    def to_dict(self):
        return {"id": self.id, "nombre": self.nombre, "descripcion": self.descripcion}


class Consultante(TimestampMixin, db.Model):
    __tablename__ = "consultantes"

    id: Mapped[int] = mapped_column(primary_key=True)
    estado_id: Mapped[int] = mapped_column(db.ForeignKey("estados_consultante.id"), nullable=False)
    nombre_completo: Mapped[str] = mapped_column(db.String(200), nullable=False, index=True)
    telefono: Mapped[str | None] = mapped_column(db.String(30))
    correo: Mapped[str | None] = mapped_column(db.String(150))
    fecha_nacimiento: Mapped[date | None] = mapped_column(db.Date)
    notas_generales: Mapped[str | None] = mapped_column(db.Text)
    # Trazabilidad de datos importados desde Excel o papel (p. ej. "excel_2025")
    origen_migracion: Mapped[str | None] = mapped_column(db.String(50))

    estado = relationship("EstadoConsultante", lazy="joined")
    expediente = relationship("Expediente", back_populates="consultante", uselist=False)

    def to_dict(self):
        return {
            "id": self.id,
            "nombre_completo": self.nombre_completo,
            "telefono": self.telefono,
            "correo": self.correo,
            "fecha_nacimiento": iso(self.fecha_nacimiento),
            "notas_generales": self.notas_generales,
            "estado": self.estado.to_dict() if self.estado else None,
            "origen_migracion": self.origen_migracion,
            "created_at": iso(self.created_at),
            "updated_at": iso(self.updated_at),
        }

    def to_resumen(self):
        """Versión corta para la lista de pacientes."""
        return {
            "id": self.id,
            "nombre_completo": self.nombre_completo,
            "telefono": self.telefono,
            "correo": self.correo,
            "estado": self.estado.to_dict() if self.estado else None,
        }


class Expediente(TimestampMixin, db.Model):
    __tablename__ = "expedientes"

    id: Mapped[int] = mapped_column(primary_key=True)
    consultante_id: Mapped[int] = mapped_column(db.ForeignKey("consultantes.id"), unique=True, nullable=False)
    motivo_consulta: Mapped[str | None] = mapped_column(db.Text)
    antecedentes: Mapped[str | None] = mapped_column(db.Text)
    terminos_enviados: Mapped[bool] = mapped_column(db.Boolean, nullable=False, default=False)
    terminos_aceptados: Mapped[bool] = mapped_column(db.Boolean, nullable=False, default=False)
    fecha_aceptacion_terminos: Mapped[datetime | None] = mapped_column(db.DateTime)

    consultante = relationship("Consultante", back_populates="expediente")

    def to_dict(self):
        return {
            "id": self.id,
            "consultante_id": self.consultante_id,
            "motivo_consulta": self.motivo_consulta,
            "antecedentes": self.antecedentes,
            "terminos_enviados": self.terminos_enviados,
            "terminos_aceptados": self.terminos_aceptados,
            "fecha_aceptacion_terminos": iso(self.fecha_aceptacion_terminos),
            "created_at": iso(self.created_at),
            "updated_at": iso(self.updated_at),
        }
