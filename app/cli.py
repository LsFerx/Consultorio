"""Comandos de consola:
    flask --app app.main init-db          Crea las tablas (atajo para la demo; en el equipo usar migraciones)
    flask --app app.main seed             Catálogos y usuario inicial
    flask --app app.main seed --demo      Además, datos ficticios para probar
    flask --app app.main crear-usuario    Crea un usuario de forma interactiva
"""
import random
from datetime import datetime, time, timedelta
from decimal import Decimal

import click

from .extensions import db
from .models import (CategoriaMovimiento, Consultante, EstadoConsultante, Expediente,
                     MovimientoFinanciero, Pago, Sesion, Usuario)
from .security.passwords import hash_password
from .services.finanzas import CATEGORIA_PAGOS

ESTADOS = [("Activo", "En proceso terapéutico"), ("En pausa", "Proceso suspendido temporalmente"),
           ("Alta", "Proceso concluido")]
CATEGORIAS = [("ingreso", CATEGORIA_PAGOS, "Ingresos por pagos de consultantes"),
              ("ingreso", "Otro ingreso", None),
              ("egreso", "Renta del consultorio", None), ("egreso", "Servicios", "Luz, internet, teléfono"),
              ("egreso", "Material", None), ("egreso", "Capacitación", None), ("egreso", "Otro egreso", None)]


def sembrar_catalogos():
    for nombre, desc in ESTADOS:
        if not db.session.scalar(db.select(EstadoConsultante).where(EstadoConsultante.nombre == nombre)):
            db.session.add(EstadoConsultante(nombre=nombre, descripcion=desc))
    for tipo, nombre, desc in CATEGORIAS:
        if not db.session.scalar(db.select(CategoriaMovimiento).where(
                CategoriaMovimiento.tipo == tipo, CategoriaMovimiento.nombre == nombre)):
            db.session.add(CategoriaMovimiento(tipo=tipo, nombre=nombre, descripcion=desc))
    db.session.commit()


def _datos_demo(usuario: Usuario):
    """Solo datos ficticios (los expedientes reales no deben usarse en pruebas ni en la demo)."""
    random.seed(7)
    activo = db.session.scalar(db.select(EstadoConsultante).where(EstadoConsultante.nombre == "Activo"))
    pausa = db.session.scalar(db.select(EstadoConsultante).where(EstadoConsultante.nombre == "En pausa"))
    cat_pago = db.session.scalar(db.select(CategoriaMovimiento).where(CategoriaMovimiento.nombre == CATEGORIA_PAGOS))
    egresos = db.session.scalars(db.select(CategoriaMovimiento).where(CategoriaMovimiento.tipo == "egreso")).all()
    nombres = ["Consultante A Ejemplo", "Consultante B Ejemplo", "Consultante C Ejemplo",
               "Consultante D Ejemplo", "Consultante E Ejemplo"]
    from .utils import hoy
    dia = hoy()
    lunes = dia - timedelta(days=dia.weekday())
    for i, nombre in enumerate(nombres):
        c = Consultante(nombre_completo=nombre, estado_id=(pausa if i == 4 else activo).id,
                        telefono=f"55 0000 000{i}", correo=f"consultante{i + 1}@ejemplo.com",
                        notas_generales="Dato ficticio de prueba.")
        db.session.add(c)
        db.session.flush()
        db.session.add(Expediente(consultante_id=c.id, motivo_consulta="Motivo de ejemplo (ficticio).",
                                  antecedentes="Sin antecedentes (dato de prueba).",
                                  terminos_enviados=True, terminos_aceptados=i != 3,
                                  fecha_aceptacion_terminos=None if i == 3 else datetime.combine(dia, time(9))))
        # 6 semanas de sesiones semanales (una hora fija por consultante)
        for semana in range(-5, 2):
            inicio = datetime.combine(lunes + timedelta(weeks=semana, days=i % 5), time(10 + i))
            if i == 4 and semana > -2:
                continue
            futura = inicio > datetime.combine(dia, time(0))
            en_linea = (semana + i) % 2 == 0
            s = Sesion(consultante_id=c.id, usuario_id=usuario.id, fecha_hora_inicio=inicio,
                       fecha_hora_fin=inicio + timedelta(minutes=50),
                       modalidad="en_linea" if en_linea else "presencial",
                       estado_sesion="programada" if futura else ("cancelada" if semana == -3 and i == 2 else "realizada"),
                       enlace_meet="https://meet.google.com/abc-defg-hij" if en_linea else None,
                       notas_sesion=None if futura else "Nota ficticia de sesión.")
            db.session.add(s)
            db.session.flush()
            if s.estado_sesion == "realizada":
                metodo = random.choice(["efectivo", "transferencia"])
                p = Pago(consultante_id=c.id, sesion_id=s.id, monto=Decimal("700.00"), fecha_pago=inicio.date(),
                         metodo_pago=metodo, estado_pago="pagado")
                db.session.add(p)
                db.session.flush()
                db.session.add(MovimientoFinanciero(categoria_id=cat_pago.id, pago_id=p.id, tipo="ingreso",
                                                    monto=p.monto, fecha_movimiento=p.fecha_pago,
                                                    metodo_pago=metodo, descripcion=f"Pago de {nombre}"))
    for semana in range(-5, 1):
        cat = egresos[semana % len(egresos)]
        db.session.add(MovimientoFinanciero(categoria_id=cat.id, tipo="egreso",
                                            monto=Decimal(random.choice(["350.00", "500.00", "1200.00"])),
                                            fecha_movimiento=lunes + timedelta(weeks=semana, days=2),
                                            metodo_pago="transferencia", descripcion=f"{cat.nombre} (ficticio)"))
    db.session.commit()


def registrar_comandos(app):
    @app.cli.command("init-db")
    def init_db():
        """Crea todas las tablas sin migraciones (útil para la demo con SQLite)."""
        db.create_all()
        click.echo("Tablas creadas.")

    @app.cli.command("seed")
    @click.option("--demo", is_flag=True, help="Agrega consultantes, sesiones y pagos ficticios.")
    @click.option("--correo", default="terapeuta@demo.local", show_default=True)
    def seed(demo, correo):
        """Carga catálogos y el usuario inicial (terapeuta)."""
        sembrar_catalogos()
        usuario = db.session.scalar(db.select(Usuario).where(Usuario.correo == correo.lower()))
        if not usuario:
            contrasena = click.prompt("Contraseña", hide_input=True, confirmation_prompt=True)
            usuario = Usuario(nombre="Terapeuta (demo)", correo=correo.lower(),
                              password_hash=hash_password(contrasena), rol="terapeuta")
            db.session.add(usuario)
            db.session.commit()
            click.echo(f"Usuario creado: {correo}")
        if demo:
            if db.session.scalar(db.select(db.func.count(Consultante.id))):
                click.echo("Ya hay consultantes; no se agregan datos de demo.")
            else:
                _datos_demo(usuario)
                click.echo("Datos ficticios cargados.")
        click.echo("Seed terminado.")

    @app.cli.command("crear-usuario")
    @click.option("--nombre", prompt=True)
    @click.option("--correo", prompt=True)
    @click.option("--rol", type=click.Choice(["terapeuta", "admin"]), default="terapeuta", prompt=True)
    @click.password_option("--contrasena", prompt="Contraseña")
    def crear_usuario(nombre, correo, rol, contrasena):
        if db.session.scalar(db.select(Usuario).where(Usuario.correo == correo.lower())):
            raise click.ClickException("Ya existe un usuario con ese correo.")
        db.session.add(Usuario(nombre=nombre, correo=correo.lower(), rol=rol,
                               password_hash=hash_password(contrasena)))
        db.session.commit()
        click.echo("Usuario creado.")
