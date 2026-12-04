from datetime import datetime

from sqlalchemy.orm import Mapped, mapped_column

from ..extensions import db


def _ahora():
    # Import diferido: utils necesita el contexto de la app para la zona horaria
    from ..utils import ahora
    return ahora()


class TimestampMixin:
    created_at: Mapped[datetime] = mapped_column(db.DateTime, default=_ahora, nullable=False)
    updated_at: Mapped[datetime] = mapped_column(db.DateTime, default=_ahora, onupdate=_ahora, nullable=False)
