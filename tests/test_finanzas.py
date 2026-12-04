from app.extensions import db
from app.models import MovimientoFinanciero


def test_pago_crea_movimiento_en_la_misma_transaccion(auth, consultante):
    r = auth.post("/api/pagos", json={"consultante_id": consultante["id"], "monto": "700.10",
                                      "metodo_pago": "efectivo", "fecha_pago": "2026-12-01"})
    pago = r.get_json()["pago"]
    m = db.session.get(MovimientoFinanciero, pago["movimiento_id"])
    assert m.tipo == "ingreso" and str(m.monto) == "700.10" and m.pago_id == pago["id"]


def test_cancelar_pago_quita_ingreso_y_reactivar_lo_repone(auth, consultante):
    pid = auth.post("/api/pagos", json={"consultante_id": consultante["id"], "monto": 500,
                                        "metodo_pago": "transferencia"}).get_json()["pago"]["id"]
    assert auth.patch(f"/api/pagos/{pid}/estado", json={"estado_pago": "cancelado"}).get_json()["pago"]["movimiento_id"] is None
    assert db.session.scalar(db.select(db.func.count(MovimientoFinanciero.id))) == 0
    assert auth.patch(f"/api/pagos/{pid}/estado", json={"estado_pago": "pagado"}).get_json()["pago"]["movimiento_id"]


def test_pago_pendiente_no_cuenta_como_ingreso(auth, consultante):
    r = auth.post("/api/pagos", json={"consultante_id": consultante["id"], "monto": 500,
                                      "metodo_pago": "efectivo", "estado_pago": "pendiente"})
    assert r.get_json()["pago"]["movimiento_id"] is None


def test_movimiento_de_pago_no_se_borra_directo(auth, consultante):
    mid = auth.post("/api/pagos", json={"consultante_id": consultante["id"], "monto": 500,
                                        "metodo_pago": "efectivo"}).get_json()["pago"]["movimiento_id"]
    assert auth.delete(f"/api/movimientos/{mid}").status_code == 409


def test_categoria_debe_coincidir_con_tipo(auth):
    cats = auth.get("/api/categorias-movimiento?tipo=ingreso").get_json()["items"]
    r = auth.post("/api/movimientos", json={"tipo": "egreso", "categoria_id": cats[0]["id"], "monto": 10})
    assert r.status_code == 400


def test_totales_del_reporte_con_decimales(auth, consultante):
    egreso = auth.get("/api/categorias-movimiento?tipo=egreso").get_json()["items"][0]["id"]
    for monto in ("0.10", "0.20", "100.00"):
        auth.post("/api/pagos", json={"consultante_id": consultante["id"], "monto": monto,
                                      "metodo_pago": "efectivo", "fecha_pago": "2026-11-15"})
    auth.post("/api/movimientos", json={"tipo": "egreso", "categoria_id": egreso, "monto": "30.05",
                                        "fecha_movimiento": "2026-12-01"})
    r = auth.get("/api/reportes/finanzas?desde=2026-11-01&hasta=2026-12-31&agrupar=mes").get_json()
    assert r["totales"] == {"ingresos": 100.30, "egresos": 30.05, "balance": 70.25}
    assert [s["periodo"] for s in r["serie"]] == ["2026-11", "2026-12"]
    assert r["serie"][0]["ingresos"] == 100.30 and r["serie"][1]["egresos"] == 30.05


def test_reporte_semanal_rellena_periodos_vacios(auth):
    r = auth.get("/api/reportes/finanzas?desde=2026-11-02&hasta=2026-11-29&agrupar=semana").get_json()
    assert len(r["serie"]) == 4 and all(s["balance"] == 0 for s in r["serie"])


def test_monto_invalido(auth, consultante):
    for monto in (0, -5, "abc", True):
        r = auth.post("/api/pagos", json={"consultante_id": consultante["id"], "monto": monto, "metodo_pago": "efectivo"})
        assert r.status_code == 400
