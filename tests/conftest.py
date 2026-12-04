import pytest

from app.cli import sembrar_catalogos
from app.config import TestingConfig
from app.extensions import db
from app.main import create_app
from app.models import Usuario
from app.security.passwords import hash_password


@pytest.fixture()
def app():
    app = create_app(TestingConfig)
    with app.app_context():
        db.create_all()
        sembrar_catalogos()
        db.session.add(Usuario(nombre="Terapeuta", correo="t@prueba.com",
                               password_hash=hash_password("Secreta123"), rol="terapeuta"))
        db.session.commit()
        yield app
        db.session.remove()
        db.drop_all()


@pytest.fixture()
def client(app):
    return app.test_client()


@pytest.fixture()
def auth(client):
    r = client.post("/api/auth/login", json={"correo": "t@prueba.com", "contrasena": "Secreta123"})
    assert r.status_code == 200
    return client


@pytest.fixture()
def consultante(auth):
    r = auth.post("/api/consultantes", json={"nombre_completo": "Persona Ficticia"})
    assert r.status_code == 201
    return r.get_json()["consultante"]
