# Guía de la API para el front

Base: `/api` (mismo origen que el front, detrás de nginx). Todo es JSON.

## Cómo llamar a la API desde JavaScript

La sesión viaja en una cookie, así que **siempre** incluye `credentials`:

```js
async function api(ruta, { metodo = "GET", datos } = {}) {
  const resp = await fetch(`/api${ruta}`, {
    method: metodo,
    credentials: "include",
    headers: datos ? { "Content-Type": "application/json" } : {},
    body: datos ? JSON.stringify(datos) : undefined,
  });
  if (resp.status === 401) { window.location.href = "/login.html"; return; }
  const json = await resp.json();
  if (!resp.ok) throw json.error;   // { codigo, mensaje, detalles? }
  return json;
}

// Ejemplo
await api("/auth/login", { metodo: "POST", datos: { correo, contrasena } });
const lista = await api("/consultantes?q=ana&page=1");
```

Si durante el desarrollo abres el front con Live Server (otro puerto), pon ese origen en
`CORS_ORIGINS` del `.env` del backend, p. ej. `CORS_ORIGINS=http://127.0.0.1:5500`, y usa la URL completa
`http://127.0.0.1:5000/api`.

## Errores

Siempre con la misma forma:

```json
{ "error": { "codigo": "datos_invalidos", "mensaje": "Revisa los datos marcados.",
             "detalles": { "correo": "Correo electrónico no válido." } } }
```

`detalles` trae el error de cada campo del formulario: puedes pintarlo debajo del input.

| HTTP | codigo | Cuándo |
|---|---|---|
| 400 | `datos_invalidos`, `json_invalido` | Validación |
| 401 | `no_autenticado`, `credenciales_invalidas` | Sin sesión / login incorrecto |
| 403 | `sin_permiso` | Rol sin permiso |
| 404 | `no_encontrado` | No existe |
| 409 | `traslape_horario`, `estado_final`, `movimiento_de_pago`, `duplicado` | Conflictos |

## Formatos

- Fecha: `"2026-12-10"`. Fecha y hora: `"2026-12-10T16:00"` (hora local de la clienta).
- Montos: número (`850.5`) o texto (`"850.50"`); la respuesta siempre es número.
- Listas paginadas: `?page=1&per_page=20` → `{ items, total, page, per_page, pages }`.
- Valores fijos:
  - `modalidad`: `presencial` | `en_linea`
  - `estado_sesion`: `programada` | `realizada` | `cancelada` | `reprogramada`
  - `metodo_pago`: `efectivo` | `transferencia`
  - `estado_pago`: `pagado` | `pendiente` | `cancelado`
  - `tipo` de movimiento/categoría: `ingreso` | `egreso`

---

## Seguridad y acceso (pantalla Inicio de sesión)

| Método | Ruta | Cuerpo | Respuesta |
|---|---|---|---|
| POST | `/auth/login` | `{ "correo", "contrasena" }` (también acepta `usuario` en vez de `correo`) | `{ usuario }` |
| POST | `/auth/logout` | — | `{ mensaje }` |
| GET | `/auth/me` | — | `{ usuario }` · úsalo al cargar cada página para saber si hay sesión |
| POST | `/auth/cambiar-contrasena` | `{ "contrasena_actual", "contrasena_nueva" }` (mín. 8) | `{ mensaje }` |

## Inicio (resumen)

`GET /resumen` → `{ consultantes_activos, semana: {desde, hasta}, sesiones_semana: [...], finanzas_mes: {ingresos, egresos, balance} }`

## Pacientes

| Método | Ruta | Uso en pantalla |
|---|---|---|
| GET | `/estados-consultante` | Opciones del select de estatus |
| GET | `/consultantes?q=texto&estado_id=1&page=1` | **Lista de pacientes** (busca por nombre, correo o teléfono) |
| POST | `/consultantes` | **Nuevo paciente** |
| GET | `/consultantes/{id}` | Datos del consultante |
| PUT | `/consultantes/{id}` | Editar (envía solo los campos que cambian) |
| PATCH | `/consultantes/{id}/estado` | `{ "estado_id": 3 }` (no se borran pacientes) |

Cuerpo de alta (solo `nombre_completo` es obligatorio):

```json
{
  "nombre_completo": "Nombre Apellido",
  "telefono": "55 1234 5678",
  "correo": "persona@correo.com",
  "fecha_nacimiento": "1990-05-20",
  "notas_generales": "…",
  "estado_id": 1,
  "expediente": { "motivo_consulta": "…", "antecedentes": "…" }
}
```
Respuesta `201`: `{ consultante, expediente }`.

## Expediente del consultante

| Método | Ruta | Uso |
|---|---|---|
| GET | `/consultantes/{id}/expediente` | `{ consultante, expediente }` |
| PUT | `/consultantes/{id}/expediente` | `{ "motivo_consulta", "antecedentes" }` |
| GET | `/consultantes/{id}/terminos` | **PDF** de términos. Ábrelo con `window.open(...)`; con `?descargar=1` se descarga |
| POST | `/consultantes/{id}/terminos/aceptacion` | `{ "terminos_enviados": true }` y/o `{ "terminos_aceptados": true }` (guarda la fecha) |
| GET | `/consultantes/{id}/sesiones?estado=realizada` | **Historial de sesiones** (paginado, más reciente primero) |
| GET | `/consultantes/{id}/pagos` | Pagos del consultante (paginado) |
| GET | `/consultantes/{id}/seguimiento` | **Mapa de seguimiento** (ver abajo) |

Respuesta de seguimiento (coincide con el boceto: recorrido + resumen):

```json
{
  "consultante": { "id": 1, "nombre_completo": "…", "estado": {…} },
  "recorrido": [ { "numero": 1, "id": 6, "fecha_hora_inicio": "2026-10-26T10:00:00",
                   "modalidad": "presencial", "mapa_seguimiento": null } ],
  "proxima_sesion": { …sesión… } ,
  "resumen": { "sesiones_realizadas": 6, "sesiones_canceladas": 0,
               "modalidad_mas_frecuente": "presencial", "ultima_sesion": "2026-11-30T10:00:00" }
}
```

## Sesiones y calendario

| Método | Ruta | Uso |
|---|---|---|
| GET | `/sesiones?desde=2026-11-30&hasta=2026-12-06` | **Calendario semanal** (sin paginar; también `consultante_id`, `estado`, `modalidad`). No incluye notas |
| POST | `/sesiones` | **Registrar sesión** |
| GET | `/sesiones/{id}` | Detalle con notas |
| PUT | `/sesiones/{id}` | Editar horario, notas o `mapa_seguimiento` |
| PATCH | `/sesiones/{id}/estado` | Cancelar, marcar realizada o reprogramar |

Registrar sesión:

```json
{
  "consultante_id": 1,
  "fecha_hora_inicio": "2026-12-10T16:00",
  "duracion_minutos": 50,
  "modalidad": "en_linea",
  "enlace_meet": "https://meet.google.com/abc-defg-hij",
  "notas_sesion": "…",
  "mapa_seguimiento": "…"
}
```
- En vez de `duracion_minutos` puedes mandar `fecha_hora_fin`. Si no mandas ninguno: 60 min.
- Para registrar directamente una sesión clínica ya realizada, puedes enviar `"estado_sesion": "realizada"`; el valor predeterminado sigue siendo `programada`.
- `enlace_meet` solo se guarda si la modalidad es `en_linea`.
- Si choca con otra sesión: `409 traslape_horario`, con `detalles.sesion_existente`.

Cambiar estado:

```json
{ "estado_sesion": "realizada" }
{ "estado_sesion": "cancelada" }
{ "estado_sesion": "reprogramada", "nueva_fecha_hora_inicio": "2026-12-12T09:00" }
```
Reprogramar responde `{ sesion, nueva_sesion }`: la original queda como historial y se crea una nueva.
Las sesiones canceladas o reprogramadas ya no cambian de estado.

## Pagos

| Método | Ruta | Uso |
|---|---|---|
| GET | `/pagos?desde=&hasta=&consultante_id=&metodo_pago=&estado_pago=` | **Historial de pagos** (paginado) |
| POST | `/pagos` | **Registro de pagos** |
| GET | `/pagos/{id}` | Detalle |
| PATCH | `/pagos/{id}/estado` | `{ "estado_pago": "cancelado" }` |

```json
{ "consultante_id": 1, "monto": 700, "metodo_pago": "efectivo",
  "fecha_pago": "2026-12-02", "sesion_id": 6, "estado_pago": "pagado", "comprobante_ref": "SPEI 123" }
```
Obligatorios: `consultante_id`, `monto` (> 0), `metodo_pago`. `fecha_pago` = hoy y `estado_pago` = `pagado` si no se envían.
Cada pago `pagado` crea su ingreso automáticamente: **no** registres también un movimiento.

## Egresos y categorías

| Método | Ruta | Uso |
|---|---|---|
| GET | `/categorias-movimiento?tipo=egreso` | Opciones del select de categoría |
| POST | `/categorias-movimiento` | `{ "tipo": "egreso", "nombre": "Papelería" }` |
| GET | `/movimientos?tipo=egreso&desde=&hasta=&categoria_id=` | Lista (paginado) |
| POST | `/movimientos` | **Registro de egresos** |
| GET / PUT / DELETE | `/movimientos/{id}` | Ver, corregir o borrar (no aplica a los que vienen de un pago) |

```json
{ "tipo": "egreso", "categoria_id": 3, "monto": "1500.00",
  "fecha_movimiento": "2026-12-01", "metodo_pago": "transferencia", "descripcion": "Renta de diciembre" }
```

## Reportes financieros

`GET /reportes/finanzas?desde=2026-01-01&hasta=2026-12-31&agrupar=mes` (`agrupar`: `dia`, `semana` o `mes`;
sin fechas = mes actual)

```json
{
  "periodo": { "desde": "2026-10-01", "hasta": "2026-12-31", "agrupar": "mes" },
  "totales": { "ingresos": 17500.0, "egresos": 5600.0, "balance": 11900.0 },
  "serie": [ { "periodo": "2026-10", "ingresos": 3500.0, "egresos": 1200.0, "balance": 2300.0 } ],
  "por_categoria": [ { "tipo": "egreso", "categoria": "Renta del consultorio", "total": 2000.0 } ],
  "ingresos_por_metodo": [ { "metodo_pago": "efectivo", "total": 12600.0 } ]
}
```
`serie` trae todos los periodos del rango (aunque estén en cero), lista para la gráfica comparativa.
En `agrupar=semana`, `periodo` es la fecha del lunes.
