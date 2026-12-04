def _sesion(auth, consultante_id, inicio, **extra):
    return auth.post("/api/sesiones", json={"consultante_id": consultante_id, "fecha_hora_inicio": inicio,
                                            "modalidad": "presencial", **extra})


def test_traslape_devuelve_409(auth, consultante):
    assert _sesion(auth, consultante["id"], "2026-12-10T10:00", duracion_minutos=60).status_code == 201
    r = _sesion(auth, consultante["id"], "2026-12-10T10:30")
    assert r.status_code == 409 and r.get_json()["error"]["codigo"] == "traslape_horario"
    # Sesiones contiguas sí se permiten
    assert _sesion(auth, consultante["id"], "2026-12-10T11:00").status_code == 201


def test_cancelada_libera_horario(auth, consultante):
    sid = _sesion(auth, consultante["id"], "2026-12-10T10:00").get_json()["sesion"]["id"]
    auth.patch(f"/api/sesiones/{sid}/estado", json={"estado_sesion": "cancelada"})
    assert _sesion(auth, consultante["id"], "2026-12-10T10:15").status_code == 201
    # Una sesión cancelada no puede reactivarse
    assert auth.patch(f"/api/sesiones/{sid}/estado", json={"estado_sesion": "programada"}).status_code == 409


def test_reprogramar_crea_nueva_sesion(auth, consultante):
    sid = _sesion(auth, consultante["id"], "2026-12-10T10:00", duracion_minutos=50).get_json()["sesion"]["id"]
    r = auth.patch(f"/api/sesiones/{sid}/estado",
                   json={"estado_sesion": "reprogramada", "nueva_fecha_hora_inicio": "2026-12-12T09:00"})
    d = r.get_json()
    assert d["sesion"]["estado_sesion"] == "reprogramada"
    assert d["nueva_sesion"]["fecha_hora_fin"] == "2026-12-12T09:50:00"


def test_editar_no_choca_consigo_misma(auth, consultante):
    sid = _sesion(auth, consultante["id"], "2026-12-10T10:00").get_json()["sesion"]["id"]
    r = auth.put(f"/api/sesiones/{sid}", json={"fecha_hora_inicio": "2026-12-10T10:30", "notas_sesion": "ok"})
    assert r.status_code == 200 and r.get_json()["sesion"]["fecha_hora_fin"] == "2026-12-10T11:30:00"


def test_meet_solo_en_linea_y_zona_horaria(auth, consultante):
    r = _sesion(auth, consultante["id"], "2026-12-10T16:00:00Z", enlace_meet="https://meet.google.com/a")
    s = r.get_json()["sesion"]
    assert s["enlace_meet"] is None
    assert s["fecha_hora_inicio"] == "2026-12-10T10:00:00"   # 16:00 UTC = 10:00 en Ciudad de México


def test_fin_antes_de_inicio(auth, consultante):
    r = _sesion(auth, consultante["id"], "2026-12-10T10:00", fecha_hora_fin="2026-12-10T09:00")
    assert r.status_code == 400


def test_calendario_por_rango_sin_notas(auth, consultante):
    _sesion(auth, consultante["id"], "2026-12-10T10:00", notas_sesion="privado")
    _sesion(auth, consultante["id"], "2026-12-20T10:00")
    items = auth.get("/api/sesiones?desde=2026-12-07&hasta=2026-12-13").get_json()["items"]
    assert len(items) == 1 and "notas_sesion" not in items[0]
