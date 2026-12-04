from datetime import date

from sqlalchemy.orm import Mapped, mapped_column, relationship

from ..extensions import db
from ..utils import dinero, iso
from .base import TimestampMixin

METODOS_PAGO = ("efectivo", "transferencia")
ESTADOS_PAGO = ("pagado", "pendiente", "cancelado")
TIPOS_MOVIMIENTO = ("ingreso", "egreso")
MONTO = db.Numeric(12, 2)


class Pago(TimestampMixin, db.Model):
    __tablename__ = "pagos"

    id: Mapped[int] = mapped_column(primary_key=True)
    consultante_id: Mapped[int] = mapped_column(db.ForeignKey("consultantes.id"), nullable=False, index=True)
    sesion_id: Mapped[int | None] = mapped_column(db.ForeignKey("sesiones.id"))
    monto = mapped_column(MONTO, nullable=False)
    fecha_pago: Mapped[date] = mapped_column(db.Date, nullable=False, index=True)
    metodo_pago: Mapped[str] = mapped_column(db.String(20), nullable=False)
    estado_pago: Mapped[str] = mapped_column(db.String(20), nullable=False, default="pagado")
    comprobante_ref: Mapped[str | None] = mapped_column(db.String(255))
    origen_migracion: Mapped[str | None] = mapped_column(db.String(50))

    consultante = relationship("Consultante", lazy="joined")
    movimiento = relationship("MovimientoFinanciero", back_populates="pago", uselist=False)

    def to_dict(self):
        return {
            "id": self.id,
            "consultante": {"id": self.consultante_id,
                            "nombre_completo": self.consultante.nombre_completo if self.consultante else None},
            "sesion_id": self.sesion_id,
            "monto": dinero(self.monto),
            "fecha_pago": iso(self.fecha_pago),
            "metodo_pago": self.metodo_pago,
            "estado_pago": self.estado_pago,
            "comprobante_ref": self.comprobante_ref,
            "movimiento_id": self.movimiento.id if self.movimiento else None,
            "created_at": iso(self.created_at),
            "updated_at": iso(self.updated_at),
        }


class CategoriaMovimiento(db.Model):
    __tablename__ = "categorias_movimiento"
    __table_args__ = (db.UniqueConstraint("tipo", "nombre", name="uq_categoria_tipo_nombre"),)

    id: Mapped[int] = mapped_column(primary_key=True)
    tipo: Mapped[str] = mapped_column(db.String(10), nullable=False)
    nombre: Mapped[str] = mapped_column(db.String(100), nullable=False)
    descripcion: Mapped[str | None] = mapped_column(db.String(255))
    activo: Mapped[bool] = mapped_column(db.Boolean, nullable=False, default=True)

    def to_dict(self):
        return {"id": self.id, "tipo": self.tipo, "nombre": self.nombre,
                "descripcion": self.descripcion, "activo": self.activo}


class MovimientoFinanciero(TimestampMixin, db.Model):
    """Registro central de ingresos y egresos; alimenta las gráficas."""
    __tablename__ = "movimientos_financieros"

    id: Mapped[int] = mapped_column(primary_key=True)
    categoria_id: Mapped[int] = mapped_column(db.ForeignKey("categorias_movimiento.id"), nullable=False)
    pago_id: Mapped[int | None] = mapped_column(db.ForeignKey("pagos.id"), unique=True)
    tipo: Mapped[str] = mapped_column(db.String(10), nullable=False, index=True)
    monto = mapped_column(MONTO, nullable=False)
    fecha_movimiento: Mapped[date] = mapped_column(db.Date, nullable=False, index=True)
    metodo_pago: Mapped[str | None] = mapped_column(db.String(20))
    descripcion: Mapped[str | None] = mapped_column(db.String(255))
    origen_migracion: Mapped[str | None] = mapped_column(db.String(50))

    categoria = relationship("CategoriaMovimiento", lazy="joined")
    pago = relationship("Pago", back_populates="movimiento")

    def to_dict(self):
        return {
            "id": self.id,
            "tipo": self.tipo,
            "categoria": self.categoria.to_dict() if self.categoria else None,
            "pago_id": self.pago_id,
            "monto": dinero(self.monto),
            "fecha_movimiento": iso(self.fecha_movimiento),
            "metodo_pago": self.metodo_pago,
            "descripcion": self.descripcion,
            "created_at": iso(self.created_at),
            "updated_at": iso(self.updated_at),
        }
