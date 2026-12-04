-- Esquema PostgreSQL del backend de consultas.
-- Ejecutar con: psql -U postgres -f scripts/consultorio.sql
-- Si la base ya existe, omite CREATE DATABASE y \connect y conecta psql a consultorio.

CREATE DATABASE consultorio;
\connect consultorio

CREATE TABLE categorias_movimiento (
    id SERIAL PRIMARY KEY,
    tipo VARCHAR(10) NOT NULL,
    nombre VARCHAR(100) NOT NULL,
    descripcion VARCHAR(255),
    activo BOOLEAN NOT NULL,
    CONSTRAINT uq_categoria_tipo_nombre UNIQUE (tipo, nombre)
);

CREATE TABLE estados_consultante (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(50) NOT NULL UNIQUE,
    descripcion VARCHAR(255)
);

CREATE TABLE usuarios (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(150) NOT NULL,
    correo VARCHAR(150) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    rol VARCHAR(30) NOT NULL,
    activo BOOLEAN NOT NULL,
    created_at TIMESTAMP NOT NULL,
    updated_at TIMESTAMP NOT NULL
);
CREATE UNIQUE INDEX ix_usuarios_correo ON usuarios (correo);

CREATE TABLE auditoria (
    id SERIAL PRIMARY KEY,
    usuario_id INTEGER REFERENCES usuarios(id),
    accion VARCHAR(30) NOT NULL,
    entidad VARCHAR(50) NOT NULL,
    entidad_id INTEGER,
    fecha TIMESTAMP NOT NULL
);

CREATE TABLE consultantes (
    id SERIAL PRIMARY KEY,
    estado_id INTEGER NOT NULL REFERENCES estados_consultante(id),
    nombre_completo VARCHAR(200) NOT NULL,
    telefono VARCHAR(30),
    correo VARCHAR(150),
    fecha_nacimiento DATE,
    notas_generales TEXT,
    origen_migracion VARCHAR(50),
    created_at TIMESTAMP NOT NULL,
    updated_at TIMESTAMP NOT NULL
);
CREATE INDEX ix_consultantes_nombre_completo ON consultantes (nombre_completo);

CREATE TABLE expedientes (
    id SERIAL PRIMARY KEY,
    consultante_id INTEGER NOT NULL UNIQUE REFERENCES consultantes(id),
    motivo_consulta TEXT,
    antecedentes TEXT,
    terminos_enviados BOOLEAN NOT NULL,
    terminos_aceptados BOOLEAN NOT NULL,
    fecha_aceptacion_terminos TIMESTAMP,
    created_at TIMESTAMP NOT NULL,
    updated_at TIMESTAMP NOT NULL
);

CREATE TABLE sesiones (
    id SERIAL PRIMARY KEY,
    consultante_id INTEGER NOT NULL REFERENCES consultantes(id),
    usuario_id INTEGER NOT NULL REFERENCES usuarios(id),
    fecha_hora_inicio TIMESTAMP NOT NULL,
    fecha_hora_fin TIMESTAMP NOT NULL,
    modalidad VARCHAR(20) NOT NULL,
    estado_sesion VARCHAR(20) NOT NULL,
    enlace_meet VARCHAR(500),
    notas_sesion TEXT,
    mapa_seguimiento TEXT,
    origen_migracion VARCHAR(50),
    created_at TIMESTAMP NOT NULL,
    updated_at TIMESTAMP NOT NULL
);
CREATE INDEX ix_sesiones_consultante_id ON sesiones (consultante_id);
CREATE INDEX ix_sesiones_fecha_hora_inicio ON sesiones (fecha_hora_inicio);
CREATE INDEX ix_sesiones_usuario_id ON sesiones (usuario_id);

CREATE TABLE pagos (
    id SERIAL PRIMARY KEY,
    consultante_id INTEGER NOT NULL REFERENCES consultantes(id),
    sesion_id INTEGER REFERENCES sesiones(id),
    monto NUMERIC(12, 2) NOT NULL,
    fecha_pago DATE NOT NULL,
    metodo_pago VARCHAR(20) NOT NULL,
    estado_pago VARCHAR(20) NOT NULL,
    comprobante_ref VARCHAR(255),
    origen_migracion VARCHAR(50),
    created_at TIMESTAMP NOT NULL,
    updated_at TIMESTAMP NOT NULL
);
CREATE INDEX ix_pagos_consultante_id ON pagos (consultante_id);
CREATE INDEX ix_pagos_fecha_pago ON pagos (fecha_pago);

CREATE TABLE movimientos_financieros (
    id SERIAL PRIMARY KEY,
    categoria_id INTEGER NOT NULL REFERENCES categorias_movimiento(id),
    pago_id INTEGER UNIQUE REFERENCES pagos(id),
    tipo VARCHAR(10) NOT NULL,
    monto NUMERIC(12, 2) NOT NULL,
    fecha_movimiento DATE NOT NULL,
    metodo_pago VARCHAR(20),
    descripcion VARCHAR(255),
    origen_migracion VARCHAR(50),
    created_at TIMESTAMP NOT NULL,
    updated_at TIMESTAMP NOT NULL
);
CREATE INDEX ix_movimientos_financieros_fecha_movimiento
    ON movimientos_financieros (fecha_movimiento);
CREATE INDEX ix_movimientos_financieros_tipo ON movimientos_financieros (tipo);

INSERT INTO estados_consultante (nombre, descripcion) VALUES
    ('Activo', 'En proceso terapéutico'),
    ('En pausa', 'Proceso suspendido temporalmente'),
    ('Alta', 'Proceso concluido');

INSERT INTO categorias_movimiento (tipo, nombre, descripcion, activo) VALUES
    ('ingreso', 'Pago de sesión', 'Ingresos por pagos de consultantes', TRUE),
    ('ingreso', 'Otro ingreso', NULL, TRUE),
    ('egreso', 'Renta del consultorio', NULL, TRUE),
    ('egreso', 'Servicios', 'Luz, internet, teléfono', TRUE),
    ('egreso', 'Material', NULL, TRUE),
    ('egreso', 'Capacitación', NULL, TRUE),
    ('egreso', 'Otro egreso', NULL, TRUE);

-- Permite que futuras ejecuciones de `flask db upgrade` reconozcan este esquema.
CREATE TABLE alembic_version (version_num VARCHAR(32) NOT NULL PRIMARY KEY);
INSERT INTO alembic_version (version_num) VALUES ('b9ef01a24cc5');
