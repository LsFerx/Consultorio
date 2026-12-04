from flask import Blueprint, jsonify

from ..extensions import db

bp = Blueprint("salud", __name__, url_prefix="/api")


@bp.get("/salud")
def salud():
    """Comprueba que el backend y la base de datos responden (útil en los scripts de arranque)."""
    db.session.execute(db.text("SELECT 1"))
    return jsonify({"estado": "ok"})
