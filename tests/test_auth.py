def test_rutas_protegidas_sin_sesion(client):
    assert client.get("/api/consultantes").status_code == 401
    assert client.get("/api/auth/me").status_code == 401
    assert client.get("/api/salud").status_code == 200


def test_login_no_revela_que_fallo(client):
    r1 = client.post("/api/auth/login", json={"correo": "noexiste@prueba.com", "contrasena": "x"})
    r2 = client.post("/api/auth/login", json={"correo": "t@prueba.com", "contrasena": "incorrecta"})
    assert r1.status_code == r2.status_code == 401
    assert r1.get_json() == r2.get_json()


def test_login_me_logout(auth):
    assert auth.get("/api/auth/me").get_json()["usuario"]["correo"] == "t@prueba.com"
    auth.post("/api/auth/logout")
    assert auth.get("/api/auth/me").status_code == 401


def test_contrasena_guardada_con_hash(app):
    from app.extensions import db
    from app.models import Usuario
    u = db.session.scalar(db.select(Usuario))
    assert u.password_hash != "Secreta123" and u.password_hash.startswith("$2")
