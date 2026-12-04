# Consultorio terapéutico

Aplicación Flutter para la interfaz y API Flask para autenticación, reglas de negocio y persistencia en PostgreSQL.

## Requisitos

- Python 3.11 o posterior
- PostgreSQL 14 o posterior (o SQLite para desarrollo local)
- Flutter 3.19 o posterior

## Backend y base de datos

Desde esta carpeta, en PowerShell:

```powershell
py -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
```

Edita `.env` con la conexión de PostgreSQL y genera una clave secreta:

```powershell
py -c "import secrets; print(secrets.token_hex(32))"
```

Configura `SECRET_KEY` con el resultado. En PostgreSQL crea un usuario dedicado y una base vacía (hazlo desde `psql` o pgAdmin; sustituye la contraseña localmente):

```sql
CREATE ROLE consultorio_app LOGIN PASSWORD 'elige-una-contrasena-segura';
CREATE DATABASE consultorio OWNER consultorio_app;
```

Usa esos datos en `DB_*` dentro de `.env` y después aplica el esquema:

```powershell
flask --app app.main db upgrade
flask --app app.main seed --correo terapeuta@tu-dominio.local
py run.py
```

La API queda disponible en `http://127.0.0.1:3000/api`. Comprueba `/api/salud` para verificar la conexión del backend con la base de datos. El comando `seed` solicita contraseña en la terminal. La interfaz Flutter ya no carga pacientes, sesiones o movimientos ficticios: autentica y consulta/guarda esos datos mediante la API.

Para desarrollo sin PostgreSQL, elimina o comenta las variables `DB_*` del `.env`; se usará `consultas.db` en esta carpeta. Inicializa SQLite con `flask --app app.main init-db` y luego ejecuta `flask --app app.main seed`.

## Frontend Flutter

```powershell
flutter pub get
flutter run -d chrome --web-port=5500 --dart-define=API_BASE_URL=http://localhost:3000/api
```

Para ese comando, configura `CORS_ORIGINS=http://localhost:5500` en `.env` y reinicia el backend. El login web envía credenciales y usa la cookie de sesión del backend. En producción, sirve el frontend y la API bajo el mismo origen con nginx usando `docs/nginx-api.conf`.

## Estructura

- `app/`: API Flask, modelos, validaciones y servicios.
- `migrations/`: migraciones Alembic.
- `lib/`: interfaz Flutter.
- `docs/API.md`: rutas y contratos JSON.
- `scripts/consultorio.sql`: esquema SQL de referencia; para instalaciones nuevas se recomienda Alembic.
- `database_terapia.backup`: respaldo PostgreSQL binario; no es un archivo `.sql` editable.
- `scripts/adaptar_respaldo_terapia.sql`: adaptación del esquema antiguo del respaldo, para ejecutar solo en una base de staging restaurada. Después de revisarla, registra la migración con `flask --app app.main db stamp b9ef01a24cc5` antes de ejecutar migraciones futuras.

## Notas

- No subas `.env` ni compartas credenciales.
- Para crear otros usuarios usa `flask --app app.main crear-usuario`.
- La información clínica debe manejarse solo en bases y entornos autorizados.
