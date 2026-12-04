def test_alta_crea_expediente(auth, consultante):
    r = auth.get(f"/api/consultantes/{consultante['id']}/expediente")
    assert r.status_code == 200
    assert r.get_json()["expediente"]["terminos_aceptados"] is False
    assert consultante["estado"]["nombre"] == "Activo"


def test_validacion_con_detalle(auth):
    r = auth.post("/api/consultantes", json={"correo": "no-es-correo"})
    assert r.status_code == 400
    detalles = r.get_json()["error"]["detalles"]
    assert "nombre_completo" in detalles and "correo" in detalles


def test_busqueda_y_cambio_de_estado(auth, consultante):
    assert auth.get("/api/consultantes?q=ficticia").get_json()["total"] == 1
    r = auth.patch(f"/api/consultantes/{consultante['id']}/estado", json={"estado_id": 3})
    assert r.get_json()["consultante"]["estado"]["nombre"] == "Alta"
    assert auth.get("/api/consultantes?estado_id=1").get_json()["total"] == 0


def test_terminos_pdf_y_aceptacion(auth, consultante):
    r = auth.get(f"/api/consultantes/{consultante['id']}/terminos")
    assert r.status_code == 200 and r.data.startswith(b"%PDF")
    r = auth.post(f"/api/consultantes/{consultante['id']}/terminos/aceptacion", json={"terminos_aceptados": True})
    exp = r.get_json()["expediente"]
    assert exp["terminos_aceptados"] and exp["terminos_enviados"] and exp["fecha_aceptacion_terminos"]


def test_consultar_expediente_queda_auditado(auth, consultante, app):
    from app.extensions import db
    from app.models import Auditoria
    auth.get(f"/api/consultantes/{consultante['id']}/expediente")
    registros = db.session.scalars(db.select(Auditoria).where(Auditoria.entidad == "expediente")).all()
    assert any(a.accion == "consultar" for a in registros)


def test_404_uniforme(auth):
    r = auth.get("/api/consultantes/999")
    assert r.status_code == 404 and r.get_json()["error"]["codigo"] == "no_encontrado"
