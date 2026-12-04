-- Compatibiliza el esquema del respaldo legacy database_terapia.backup
-- con el backend actual. Ejecutar SOLO sobre una base de staging restaurada
-- desde el respaldo, nunca sobre el archivo original ni sobre una base viva.
-- Requiere PostgreSQL y esquema public.

BEGIN;
SET LOCAL TIME ZONE 'America/Mexico_City';

-- Fallar temprano si se ejecuta contra una base que no es el respaldo esperado.
DO $$
DECLARE
    faltantes text;
BEGIN
    SELECT string_agg(t.nombre, ', ')
      INTO faltantes
      FROM unnest(ARRAY[
          'categorias_movimiento', 'consultantes', 'estados_consultante',
          'expedientes', 'movimientos_financieros', 'pagos', 'sesiones', 'usuarios'
      ]) AS t(nombre)
     WHERE to_regclass('public.' || t.nombre) IS NULL;

    IF faltantes IS NOT NULL THEN
        RAISE EXCEPTION 'No parece ser el esquema de database_terapia.backup. Faltan tablas: %', faltantes;
    END IF;
END $$;

-- El respaldo guarda marcas de tiempo con zona; el backend actual usa hora
-- local sin zona. Se conserva la hora de Ciudad de México en las columnas.
DO $$
DECLARE
    c record;
BEGIN
    FOR c IN
        SELECT * FROM (VALUES
            ('categorias_movimiento', 'created_at'),
            ('categorias_movimiento', 'updated_at'),
            ('consultantes', 'created_at'),
            ('consultantes', 'updated_at'),
            ('expedientes', 'fecha_aceptacion_terminos'),
            ('expedientes', 'created_at'),
            ('expedientes', 'updated_at'),
            ('movimientos_financieros', 'created_at'),
            ('movimientos_financieros', 'updated_at'),
            ('pagos', 'fecha_pago'),
            ('pagos', 'created_at'),
            ('pagos', 'updated_at'),
            ('sesiones', 'fecha_hora_inicio'),
            ('sesiones', 'fecha_hora_fin'),
            ('sesiones', 'created_at'),
            ('sesiones', 'updated_at'),
            ('usuarios', 'created_at'),
            ('usuarios', 'updated_at')
        ) AS cols(tabla, columna)
    LOOP
        IF EXISTS (
            SELECT 1 FROM information_schema.columns
             WHERE table_schema = 'public'
               AND table_name = c.tabla
               AND column_name = c.columna
               AND data_type = 'timestamp with time zone'
        ) THEN
            IF c.tabla = 'pagos' AND c.columna = 'fecha_pago' THEN
                EXECUTE format(
                    'ALTER TABLE public.%I ALTER COLUMN %I TYPE date USING ((%I AT TIME ZONE %L)::date)',
                    c.tabla, c.columna, c.columna, 'America/Mexico_City'
                );
            ELSE
                EXECUTE format(
                    'ALTER TABLE public.%I ALTER COLUMN %I TYPE timestamp without time zone USING (%I AT TIME ZONE %L)',
                    c.tabla, c.columna, c.columna, 'America/Mexico_City'
                );
            END IF;
        END IF;
    END LOOP;
END $$;

-- Ajustar campos que en el respaldo son más estrechos que los acepta la API.
ALTER TABLE public.consultantes
    ALTER COLUMN nombre_completo TYPE varchar(200);
ALTER TABLE public.pagos
    ALTER COLUMN comprobante_ref TYPE varchar(255),
    ALTER COLUMN sesion_id DROP NOT NULL;

-- El backend requiere una hora final para cada sesión. Completar registros
-- antiguos que no la tengan con una duración de una hora antes de exigirla.
UPDATE public.sesiones
   SET fecha_hora_fin = fecha_hora_inicio + interval '60 minutes'
 WHERE fecha_hora_fin IS NULL;
ALTER TABLE public.sesiones
    ALTER COLUMN fecha_hora_fin SET NOT NULL;

-- El backend asigna cada sesión a un usuario. No inventar terapeuta para
-- sesiones antiguas sin asignación: detener y pedir que se resuelvan aparte.
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM public.sesiones WHERE usuario_id IS NULL) THEN
        RAISE EXCEPTION 'Hay sesiones sin usuario_id. Asígnalas a un usuario antes de continuar.';
    END IF;
END $$;
ALTER TABLE public.sesiones
    ALTER COLUMN usuario_id SET NOT NULL;
ALTER TABLE public.sesiones
    DROP CONSTRAINT IF EXISTS sesiones_usuario_id_fkey,
    ADD CONSTRAINT sesiones_usuario_id_fkey
        FOREIGN KEY (usuario_id) REFERENCES public.usuarios(id);

-- La API admite pagos parciales o adicionales para una misma sesión.
ALTER TABLE public.pagos
    DROP CONSTRAINT IF EXISTS pagos_sesion_id_key;

-- La aplicación registra auditoría de acceso y cambios clínicos; esta tabla
-- no existe en el respaldo legacy.
CREATE TABLE IF NOT EXISTS public.auditoria (
    id serial PRIMARY KEY,
    usuario_id bigint REFERENCES public.usuarios(id),
    accion varchar(30) NOT NULL,
    entidad varchar(50) NOT NULL,
    entidad_id integer,
    fecha timestamp without time zone NOT NULL DEFAULT localtimestamp
);

-- Permisos para la cuenta que usa .env.example. Si se eligió otro DB_USER,
-- sustituir consultorio_app por ese rol antes de ejecutar este bloque.
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'consultorio_app') THEN
        EXECUTE 'GRANT USAGE, CREATE ON SCHEMA public TO consultorio_app';
        EXECUTE 'GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO consultorio_app';
        EXECUTE 'GRANT USAGE, SELECT, UPDATE ON ALL SEQUENCES IN SCHEMA public TO consultorio_app';
    ELSE
        RAISE NOTICE 'No existe consultorio_app; configura los permisos para el DB_USER elegido.';
    END IF;
END $$;

COMMIT;

-- Después de revisar el resultado, registrar la revisión inicial de Alembic:
-- flask --app app.main db stamp b9ef01a24cc5
-- No ejecutar db upgrade antes del stamp: intentaría recrear tablas existentes.
