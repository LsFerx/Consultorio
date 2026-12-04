from datetime import datetime

from sqlalchemy.orm import Mapped, mapped_column, relationship

from ..extensions import db
from ..utils import iso
from .base import TimestampMixin

MODALIDADES = ("presencial", "en_linea")
ESTADOS_SESION = ("programada", "realizada", "cancelada", "reprogramada")
# Estados que ocupan el horario (se usan para detectar traslapes)
ESTADOS_ACTIVOS = ("programada", "realizada")


class Sesion(TimestampMixin, db.Model):
    __tablename__ = "sesiones"

    id: Mapped[int] = mapped_column(primary_key=True)
    consultante_id: Mapped[int] = mapped_column(db.ForeignKey("consultantes.id"), nullable=False, index=True)
    usuario_id: Mapped[int] = mapped_column(db.ForeignKey("usuarios.id"), nullable=False, index=True)
    fecha_hora_inicio: Mapped[datetime] = mapped_column(db.DateTime, nullable=False, index=True)
    fecha_hora_fin: Mapped[datetime] = mapped_column(db.DateTime, nullable=False)
    modalidad: Mapped[str] = mapped_column(db.String(20), nullable=False)
    estado_sesion: Mapped[str] = mapped_column(db.String(20), nullable=False, default="programada")
    enlace_meet: Mapped[str | None] = mapped_column(db.String(500))
    notas_sesion: Mapped[str | None] = mapped_column(db.Text)
    mapa_seguimiento: Mapped[str | None] = mapped_column(db.Text)
    origen_migracion: Mapped[str | None] = mapped_column(db.String(50))

    consultante = relationship("Consultante", lazy="joined")

    def to_dict(self, incluir_notas=True):
        datos = {
            "id": self.id,
            "consultante": {"id": self.consultante_id,
                            "nombre_completo": self.consultante.nombre_completo if self.consultante else None},
            "usuario_id": self.usuario_id,
            "fecha_hora_inicio": iso(self.fecha_hora_inicio),
            "fecha_hora_fin": iso(self.fecha_hora_fin),
            "duracion_minutos": int((self.fecha_hora_fin - self.fecha_hora_inicio).total_seconds() // 60),
            "modalidad": self.modalidad,
            "estado_sesion": self.estado_sesion,
            "enlace_meet": self.enlace_meet,
            "created_at": iso(self.created_at),
            "updated_at": iso(self.updated_at),
        }
        if incluir_notas:
            datos["notas_sesion"] = self.notas_sesion
            datos["mapa_seguimiento"] = self.mapa_seguimiento
        return datos
