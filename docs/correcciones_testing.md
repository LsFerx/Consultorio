# Correcciones de lógica, servicios y validaciones

**Proyecto:** Consultorio terapéutico  
**Fecha:** 7 de diciembre de 2026  
**Referencia:** `Documentación Testing.pdf`, reporte de incidencias entregado para la revisión.

## Objetivo

Revisar los defectos del reporte y los casos de fechas extremas indicados durante el testeo. Corregir la lógica en el backend y la interfaz, manteniendo la persistencia de datos a través de la API y la base de datos.

## Incidencias revisadas y correcciones

### 1. Pagos repetidos y sesiones no pagables

**Problema:** La API aceptaba más de un pago para una sesión y no comprobaba que la sesión estuviera cancelada o reprogramada.

**Corrección:** El servicio de finanzas ahora rechaza un segundo pago activo asociado a la misma sesión. También rechaza pagos de sesiones canceladas o reprogramadas. Un pago cancelado no bloquea el registro de un pago nuevo.

**Archivo:** `app/services/finanzas.py`.

### 2. Cambio de estado de sesiones realizadas

**Problema:** Una sesión realizada podía cambiar a otro estado, lo que permitía regresarla al flujo de sesiones pendientes.

**Corrección:** Una sesión realizada conserva su estado y no puede cambiar a otro. Las sesiones canceladas y reprogramadas mantienen su regla de estado final.

**Archivo:** `app/services/sesiones.py`.

### 3. Aceptación de términos

**Problema:** El formulario solo registraba que se entregó el documento; no permitía guardar si el paciente lo aceptó.

**Corrección:** El formulario distingue entre entrega y aceptación. La aceptación implica entrega y ambas condiciones se envían al endpoint de términos. El estado se actualiza en el modelo de la interfaz al confirmarse y se vuelve a cargar desde el expediente. Si la API no confirma el cambio, el formulario informa que el estado de términos no quedó confirmado.

**Archivos:** `lib/screens/new_patient_page.dart`, `lib/state/app_state.dart`, `lib/models/models.dart`.

### 4. Validación de teléfonos

**Problema:** El backend limitaba la longitud del teléfono, pero permitía letras y otros caracteres no válidos.

**Corrección:** El teléfono admite dígitos y formatos comunes con prefijo `+`, espacios, paréntesis, puntos o guiones, y requiere entre 7 y 15 dígitos. La regla se valida en el servidor y el formulario. El campo de contacto sigue aceptando correos electrónicos.

**Archivos:** `app/schemas/base.py`, `app/schemas/consultantes.py`, `lib/screens/new_patient_page.dart`.

### 5. Fechas fuera de rango y cálculos de duración

**Problema:** Las fechas extremadamente antiguas o futuras podían desbordar conversiones de zona horaria o cálculos de fin de sesión; además, un valor guardado fuera del límite del selector podía hacer fallar el calendario.

**Corrección:** Se limita la entrada de fechas y fechas-horas al periodo entre 1900 y 2100. La conversión de zona horaria controla desbordamientos y devuelve un error de validación. Las fechas del selector se ajustan al rango admitido y la navegación del calendario queda limitada. La consulta de la última semana de 2100 también se recorta al 31 de diciembre para no solicitar fechas de 2101 a la API.

Las sesiones tienen una duración máxima de 1440 minutos y se comprueba que la fecha calculada de fin permanezca dentro del rango admitido.

**Archivos:** `app/utils.py`, `app/schemas/sesiones.py`, `app/services/sesiones.py`, `lib/utils/format.dart`, `lib/widgets/common.dart`, `lib/screens/calendar_page.dart`.

### 6. Aviso relacionado con `LICENSE`

El reporte mencionaba autores o marcas de Git en conflicto. Al revisar la versión presente del archivo `LICENSE`, no se encontraron marcas de conflicto ni más de un aviso de autor que requiriera corrección. No se modificó.

## Reglas que requieren decisión del cliente

El reporte separa estos puntos como decisiones pendientes; por ello, no se implementaron como reglas automáticas:

- Exigir que los términos estén aceptados antes de permitir agendar.
- Registrar la versión exacta de los términos aceptados.
- Definir si se pueden agendar sesiones para pacientes con estatus de alta.
- Definir criterios para identificar pacientes duplicados.

## Verificaciones realizadas

- `python -m compileall -q app`: correcto.
- `git diff --check`: correcto.
- Análisis estático de Flutter sobre `calendar_page.dart`, `new_patient_page.dart` y `app_state.dart`: sin problemas.
- No se ejecutó la batería de pruebas automatizadas.

El análisis global de Flutter reportó avisos informativos en otros archivos (`expenses_page.dart`, `patient_file_page.dart`, `payments_page.dart`, `reports_page.dart` y `api_transport_web.dart`). No forman parte de los defectos corregidos en esta revisión.
