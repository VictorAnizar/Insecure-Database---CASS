-- ============================================================================
-- ESTADO FINAL (ENDURECIDO Y AMPLIADO) - ORACLE DATABASE
-- Esquema: ACAD_FINAL (clonado o creado a partir de ACAD_INIT)
-- ============================================================================

-- Si ejecutas como SYS o SYSTEM en PDB:
CREATE USER ACAD_FINAL IDENTIFIED BY "FinalPass_2026!"
    QUOTA UNLIMITED ON USERS;
GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE,
      CREATE PROCEDURE, CREATE TRIGGER, CREATE ROLE TO ACAD_FINAL;

ALTER SESSION SET CURRENT_SCHEMA = ACAD_FINAL;

-- Secuencias base
CREATE SEQUENCE seq_usuarios START WITH 10 INCREMENT BY 1;
CREATE SEQUENCE seq_alumnos START WITH 10 INCREMENT BY 1;
CREATE SEQUENCE seq_pagos START WITH 10 INCREMENT BY 1;
CREATE SEQUENCE seq_torneos START WITH 10 INCREMENT BY 1;
CREATE SEQUENCE seq_inscripciones START WITH 10 INCREMENT BY 1;
CREATE SEQUENCE seq_resultados START WITH 10 INCREMENT BY 1;
CREATE SEQUENCE seq_entrenamientos START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE seq_asistencias START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE seq_auditoria START WITH 1 INCREMENT BY 1;

-- ----------------------------------------------------------------------------
-- A) TABLAS PRINCIPALES CON RESTRICCIONES (Punto 1)
-- ----------------------------------------------------------------------------
CREATE TABLE usuarios (
    id_usuario     NUMBER DEFAULT seq_usuarios.NEXTVAL PRIMARY KEY,
    nombre         VARCHAR2(100) NOT NULL,
    email          VARCHAR2(120) NOT NULL,
    password_hash  VARCHAR2(255) NOT NULL,
    rol            VARCHAR2(30)  NOT NULL,
    activo         NUMBER(1)     DEFAULT 1 NOT NULL,
    fecha_registro DATE          DEFAULT SYSDATE NOT NULL,
    CONSTRAINT uq_usuarios_email UNIQUE (email),
    CONSTRAINT chk_usuarios_rol CHECK (rol IN ('ADMIN', 'RECEPCION', 'JUEZ', 'ALUMNO')),
    CONSTRAINT chk_usuarios_activo CHECK (activo IN (0, 1))
);

CREATE TABLE alumnos (
    id_alumno             NUMBER DEFAULT seq_alumnos.NEXTVAL PRIMARY KEY,
    id_usuario            NUMBER NOT NULL,
    dni_nie               VARCHAR2(20) NOT NULL,
    telefono              VARCHAR2(30),
    fecha_nacimiento      DATE,
    peso_kg               NUMBER(5,2) NOT NULL,
    observaciones_medicas VARCHAR2(1000),
    estado_cuenta         VARCHAR2(20) DEFAULT 'ACTIVO' NOT NULL,
    CONSTRAINT uq_alumnos_usuario UNIQUE (id_usuario),
    CONSTRAINT uq_alumnos_dni UNIQUE (dni_nie),
    CONSTRAINT fk_alumnos_usuario FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario),
    CONSTRAINT chk_alumnos_peso CHECK (peso_kg BETWEEN 30.00 AND 250.00),
    CONSTRAINT chk_alumnos_estado CHECK (estado_cuenta IN ('ACTIVO', 'INACTIVO', 'BAJA_RGPD'))
);

CREATE TABLE pagos (
    id_pago     NUMBER DEFAULT seq_pagos.NEXTVAL PRIMARY KEY,
    id_alumno   NUMBER NOT NULL,
    concepto    VARCHAR2(120) NOT NULL,
    importe     NUMBER(8,2) NOT NULL,
    metodo_pago VARCHAR2(30) NOT NULL,
    fecha_pago  DATE DEFAULT SYSDATE NOT NULL,
    estado      VARCHAR2(20) DEFAULT 'PENDIENTE' NOT NULL,
    CONSTRAINT fk_pagos_alumno FOREIGN KEY (id_alumno) REFERENCES alumnos(id_alumno),
    CONSTRAINT chk_pagos_importe CHECK (importe > 0),
    CONSTRAINT chk_pagos_metodo CHECK (metodo_pago IN ('TARJETA', 'BIZUM', 'EFECTIVO', 'TRANSFERENCIA')),
    CONSTRAINT chk_pagos_estado CHECK (estado IN ('PENDIENTE', 'PAGADO', 'ANULADO'))
);

CREATE TABLE torneos (
    id_torneo         NUMBER DEFAULT seq_torneos.NEXTVAL PRIMARY KEY,
    nombre_torneo     VARCHAR2(120) NOT NULL,
    ciudad            VARCHAR2(80) NOT NULL,
    fecha_evento      DATE NOT NULL,
    cuota_inscripcion NUMBER(7,2) NOT NULL,
    plazas_maximas    NUMBER NOT NULL,
    plazas_ocupadas   NUMBER DEFAULT 0 NOT NULL,
    CONSTRAINT uq_torneo_nombre_fecha UNIQUE (nombre_torneo, fecha_evento),
    CONSTRAINT chk_torneos_cuota CHECK (cuota_inscripcion >= 0),
    CONSTRAINT chk_torneos_plazas CHECK (
        plazas_maximas > 0
        AND plazas_ocupadas >= 0
        AND plazas_ocupadas <= plazas_maximas
    )
);

CREATE TABLE inscripciones (
    id_inscripcion     NUMBER DEFAULT seq_inscripciones.NEXTVAL PRIMARY KEY,
    id_alumno          NUMBER NOT NULL,
    id_torneo          NUMBER NOT NULL,
    categoria_peso     VARCHAR2(30) NOT NULL,
    estado_inscripcion VARCHAR2(25) DEFAULT 'PENDIENTE_PAGO' NOT NULL,
    fecha_inscripcion  DATE DEFAULT SYSDATE NOT NULL,
    CONSTRAINT uq_inscripcion_alumno_torneo UNIQUE (id_alumno, id_torneo),
    CONSTRAINT fk_insc_alumno FOREIGN KEY (id_alumno) REFERENCES alumnos(id_alumno),
    CONSTRAINT fk_insc_torneo FOREIGN KEY (id_torneo) REFERENCES torneos(id_torneo),
    CONSTRAINT chk_insc_estado CHECK (estado_inscripcion IN ('PENDIENTE_PAGO', 'CONFIRMADA', 'CANCELADA'))
);

CREATE TABLE resultados (
    id_resultado    NUMBER DEFAULT seq_resultados.NEXTVAL PRIMARY KEY,
    id_inscripcion  NUMBER NOT NULL,
    ronda           VARCHAR2(40) NOT NULL,
    puntuacion      NUMBER NOT NULL,
    resultado_final VARCHAR2(20) NOT NULL,
    registrado_por  VARCHAR2(80) NOT NULL,
    fecha_registro  DATE DEFAULT SYSDATE NOT NULL,
    CONSTRAINT fk_res_inscripcion FOREIGN KEY (id_inscripcion) REFERENCES inscripciones(id_inscripcion),
    CONSTRAINT chk_res_puntuacion CHECK (puntuacion >= 0),
    CONSTRAINT chk_res_final CHECK (resultado_final IN ('VICTORIA', 'DERROTA', 'EMPATE', 'DESCALIFICADO'))
);

-- ----------------------------------------------------------------------------
-- B) AMPLIACIÓN NORMALIZADA + AUDITORÍA + HISTÓRICO (Puntos 2, 5, 8)
-- ----------------------------------------------------------------------------
CREATE TABLE entrenamientos (
    id_entrenamiento  NUMBER DEFAULT seq_entrenamientos.NEXTVAL PRIMARY KEY,
    titulo            VARCHAR2(100) NOT NULL,
    modalidad         VARCHAR2(20) NOT NULL,
    fecha_hora_inicio TIMESTAMP NOT NULL,
    duracion_minutos  NUMBER NOT NULL,
    aforo_maximo      NUMBER NOT NULL,
    CONSTRAINT chk_ent_modalidad CHECK (modalidad IN ('GI', 'NOGI', 'FISICO', 'TECNICO')),
    CONSTRAINT chk_ent_duracion CHECK (duracion_minutos BETWEEN 15 AND 240),
    CONSTRAINT chk_ent_aforo CHECK (aforo_maximo > 0)
);

CREATE TABLE asistencias_entrenamiento (
    id_asistencia    NUMBER DEFAULT seq_asistencias.NEXTVAL PRIMARY KEY,
    id_entrenamiento NUMBER NOT NULL,
    id_alumno        NUMBER NOT NULL,
    asistio          NUMBER(1) DEFAULT 1 NOT NULL,
    registrado_en    TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    CONSTRAINT uq_asistencia_unica UNIQUE (id_entrenamiento, id_alumno),
    CONSTRAINT chk_asist_val CHECK (asistio IN (0, 1)),
    CONSTRAINT fk_asist_ent FOREIGN KEY (id_entrenamiento) REFERENCES entrenamientos(id_entrenamiento),
    CONSTRAINT fk_asist_alu FOREIGN KEY (id_alumno) REFERENCES alumnos(id_alumno)
);

CREATE TABLE auditoria_seguridad (
    id_auditoria   NUMBER DEFAULT seq_auditoria.NEXTVAL PRIMARY KEY,
    usuario_bd     VARCHAR2(100) NOT NULL,
    tabla_afectada VARCHAR2(60) NOT NULL,
    operacion      VARCHAR2(10) NOT NULL,
    id_registro    VARCHAR2(60) NOT NULL,
    detalle        VARCHAR2(255) NOT NULL,
    fecha_evento   TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    CONSTRAINT chk_aud_op CHECK (operacion IN ('INSERT', 'UPDATE', 'DELETE'))
);

CREATE TABLE historico_pagos_archivados (
    id_pago_original     NUMBER PRIMARY KEY,
    id_alumno_anonimizado VARCHAR2(64) NOT NULL,
    concepto             VARCHAR2(120) NOT NULL,
    importe              NUMBER(8,2) NOT NULL,
    metodo_pago          VARCHAR2(30) NOT NULL,
    fecha_pago           DATE NOT NULL,
    fecha_archivado       DATE DEFAULT SYSDATE NOT NULL
);

-- ----------------------------------------------------------------------------
-- C) VISTAS DE MÍNIMO PRIVILEGIO (Puntos 4)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW v_recepcion_alumnos AS
SELECT
    a.id_alumno,
    u.nombre,
    u.email,
    a.telefono,
    a.estado_cuenta
FROM alumnos a
JOIN usuarios u ON a.id_usuario = u.id_usuario;

CREATE OR REPLACE VIEW v_juez_competicion AS
SELECT
    i.id_inscripcion,
    u.nombre AS nombre_deportista,
    t.nombre_torneo,
    i.categoria_peso,
    i.estado_inscripcion
FROM inscripciones i
JOIN alumnos a ON i.id_alumno = a.id_alumno
JOIN usuarios u ON a.id_usuario = u.id_usuario
JOIN torneos t ON i.id_torneo = t.id_torneo;

CREATE OR REPLACE VIEW v_estadisticas_publicas_torneos AS
SELECT
    t.nombre_torneo,
    t.ciudad,
    EXTRACT(YEAR FROM t.fecha_evento) AS anio,
    i.categoria_peso,
    COUNT(i.id_inscripcion) AS total_inscritos,
    ROUND(AVG(r.puntuacion), 2) AS puntuacion_media
FROM torneos t
LEFT JOIN inscripciones i
    ON t.id_torneo = i.id_torneo AND i.estado_inscripcion = 'CONFIRMADA'
LEFT JOIN resultados r
    ON i.id_inscripcion = r.id_inscripcion
GROUP BY t.id_torneo, t.nombre_torneo, t.ciudad, EXTRACT(YEAR FROM t.fecha_evento), i.categoria_peso;

-- ----------------------------------------------------------------------------
-- D) DISPARADORES (TRIGGERS) DE INTEGRIDAD Y AUDITORÍA (Punto 7)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE TRIGGER trg_auditoria_update_pagos
AFTER UPDATE ON pagos
FOR EACH ROW
WHEN (OLD.importe <> NEW.importe OR OLD.estado <> NEW.estado)
BEGIN
    INSERT INTO auditoria_seguridad (usuario_bd, tabla_afectada, operacion, id_registro, detalle)
    VALUES (
        SYS_CONTEXT('USERENV', 'SESSION_USER'),
        'PAGOS',
        'UPDATE',
        TO_CHAR(:NEW.id_pago),
        'Pago modificado: importe ' || :OLD.importe || '->' || :NEW.importe ||
        ', estado ' || :OLD.estado || '->' || :NEW.estado
    );
END;
/

CREATE OR REPLACE TRIGGER trg_validar_cupo_inscripcion
AFTER INSERT OR UPDATE OF estado_inscripcion, id_torneo
OR DELETE ON inscripciones
FOR EACH ROW
BEGIN
    -- Liberar plaza cuando corresponda
    IF DELETING OR UPDATING THEN
        IF :OLD.estado_inscripcion = 'CONFIRMADA'
           AND (
               DELETING
               OR :NEW.estado_inscripcion <> 'CONFIRMADA'
               OR :NEW.id_torneo <> :OLD.id_torneo
           )
        THEN
            UPDATE torneos
            SET plazas_ocupadas = plazas_ocupadas - 1
            WHERE id_torneo = :OLD.id_torneo
              AND plazas_ocupadas > 0;

            IF SQL%ROWCOUNT = 0 THEN
                RAISE_APPLICATION_ERROR(
                    -20004,
                    'Inconsistencia en el contador de plazas'
                );
            END IF;
        END IF;
    END IF;

    -- Reservar plaza cuando corresponda
    IF INSERTING OR UPDATING THEN
        IF :NEW.estado_inscripcion = 'CONFIRMADA'
           AND (
               INSERTING
               OR :OLD.estado_inscripcion <> 'CONFIRMADA'
               OR :OLD.id_torneo <> :NEW.id_torneo
           )
        THEN
            UPDATE torneos
            SET plazas_ocupadas = plazas_ocupadas + 1
            WHERE id_torneo = :NEW.id_torneo
              AND plazas_ocupadas < plazas_maximas;

            IF SQL%ROWCOUNT = 0 THEN
                RAISE_APPLICATION_ERROR(
                    -20001,
                    'No quedan plazas disponibles en el torneo'
                );
            END IF;
        END IF;
    END IF;
END;
/

-- ----------------------------------------------------------------------------
-- E) PROCEDIMIENTO ALMACENADO TRANSACCIONAL (Puntos 6 y 11)
-- ----------------------------------------------------------------------------

CREATE OR REPLACE PROCEDURE sp_inscribir_alumno_torneo (
    p_id_alumno IN NUMBER,
    p_id_torneo IN NUMBER,
    p_categoria IN VARCHAR2
) AS
    v_estado_cuenta alumnos.estado_cuenta%TYPE;
    v_id_insc       inscripciones.id_inscripcion%TYPE;
    v_max           torneos.plazas_maximas%TYPE;
    v_ocup          torneos.plazas_ocupadas%TYPE;
BEGIN
    SAVEPOINT sp_inscripcion;

    -- Comprobar el estado del alumno
    SELECT estado_cuenta
    INTO v_estado_cuenta
    FROM alumnos
    WHERE id_alumno = p_id_alumno
    FOR UPDATE;

    IF v_estado_cuenta <> 'ACTIVO' THEN
        RAISE_APPLICATION_ERROR(-20002, 'Alumno no activo');
    END IF;

    -- Bloquear el torneo y comprobar disponibilidad
    SELECT plazas_maximas, plazas_ocupadas
    INTO v_max, v_ocup
    FROM torneos
    WHERE id_torneo = p_id_torneo
    FOR UPDATE;

    IF v_ocup >= v_max THEN
        RAISE_APPLICATION_ERROR(-20003, 'Torneo sin plazas');
    END IF;

    -- Registrar la inscripcion
    INSERT INTO inscripciones (
        id_alumno, id_torneo, categoria_peso,
        estado_inscripcion
    )
    VALUES (
        p_id_alumno, p_id_torneo, p_categoria,
        'CONFIRMADA'
    )
    RETURNING id_inscripcion INTO v_id_insc;

-- El aforo se actualiza automáticamente mediante
-- el disparador trg_validar_cupo_inscripcion.

    -- Registrar el evento de auditoria
    INSERT INTO auditoria_seguridad (
        usuario_bd, tabla_afectada, operacion,
        id_registro, detalle
    )
    VALUES (
        SYS_CONTEXT('USERENV', 'SESSION_USER'),
        'INSCRIPCIONES',
        'INSERT',
        TO_CHAR(v_id_insc),
        'Inscripcion confirmada alumno=' ||
        p_id_alumno || ' torneo=' || p_id_torneo
    );

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK TO sp_inscripcion;
        RAISE;
END;
/

-- ----------------------------------------------------------------------------
-- F) ROLES Y USUARIOS DE MÍNIMO PRIVILEGIO (Punto 4)
-- (Requiere privilegios de administración para CREATE ROLE / CREATE USER)
-- ----------------------------------------------------------------------------
CREATE ROLE ROL_RECEPCION;
CREATE ROLE ROL_JUEZ;
CREATE ROLE ROL_ANALISTA_PUBLICO;

GRANT SELECT, INSERT, UPDATE ON ACAD_FINAL.v_recepcion_alumnos TO ROL_RECEPCION;
GRANT SELECT, INSERT ON ACAD_FINAL.pagos TO ROL_RECEPCION;

GRANT SELECT ON ACAD_FINAL.v_juez_competicion TO ROL_JUEZ;
GRANT SELECT, INSERT, UPDATE ON ACAD_FINAL.resultados TO ROL_JUEZ;

GRANT SELECT ON ACAD_FINAL.v_estadisticas_publicas_torneos TO ROL_ANALISTA_PUBLICO;

CREATE USER APP_RECEPCION IDENTIFIED BY "Cambiar_Recep_2026!";
CREATE USER APP_JUEZ IDENTIFIED BY "Cambiar_Juez_2026!";
CREATE USER APP_PUBLICO IDENTIFIED BY "Cambiar_Publico_2026!";

GRANT CREATE SESSION TO APP_RECEPCION, APP_JUEZ, APP_PUBLICO;
GRANT ROL_RECEPCION TO APP_RECEPCION;
GRANT ROL_JUEZ TO APP_JUEZ;
GRANT ROL_ANALISTA_PUBLICO TO APP_PUBLICO;

ALTER USER APP_RECEPCION DEFAULT ROLE ROL_RECEPCION;
ALTER USER APP_JUEZ DEFAULT ROLE ROL_JUEZ;
ALTER USER APP_PUBLICO DEFAULT ROLE ROL_ANALISTA_PUBLICO;

-- ----------------------------------------------------------------------------
-- G) INTRODUCIÓN DE DATOS ANONIMIZADOS DE PRUEBA (Punto 9)
-- ----------------------------------------------------------------------------

INSERT INTO usuarios (nombre, email, password_hash, rol, activo) VALUES
('Admin Sistema', 'admin@academia.local', RAWTOHEX(STANDARD_HASH(UTL_RAW.CAST_TO_RAW('Admin1234!'), 'MD5')), 'ADMIN', 1);
INSERT INTO usuarios (nombre, email, password_hash, rol, activo) VALUES
('Recepcion Centro', 'recepcion@academia.local', RAWTOHEX(STANDARD_HASH(UTL_RAW.CAST_TO_RAW('Recep1234!'), 'MD5')), 'RECEPCION', 1);
INSERT INTO usuarios (nombre, email, password_hash, rol, activo) VALUES
('Juez Arbitro', 'juez@academia.local', RAWTOHEX(STANDARD_HASH(UTL_RAW.CAST_TO_RAW('Juez1234!'), 'MD5')), 'JUEZ', 1);
INSERT INTO usuarios (nombre, email, password_hash, rol, activo) VALUES
('Carlos Mendez', 'carlos.mendez@correo.es', RAWTOHEX(STANDARD_HASH(UTL_RAW.CAST_TO_RAW('Clave123'), 'MD5')), 'ALUMNO', 1);
INSERT INTO usuarios (nombre, email, password_hash, rol, activo) VALUES
('Lucia Navarro', 'lucia.navarro@correo.es', RAWTOHEX(STANDARD_HASH(UTL_RAW.CAST_TO_RAW('Clave456'), 'MD5')), 'ALUMNO', 1);
INSERT INTO usuarios (nombre, email, password_hash, rol, activo) VALUES
('Diego Ruiz', 'diego.ruiz@correo.es', RAWTOHEX(STANDARD_HASH(UTL_RAW.CAST_TO_RAW('Clave789'), 'MD5')), 'ALUMNO', 1);

INSERT INTO alumnos (id_usuario, dni_nie, telefono, fecha_nacimiento, peso_kg, observaciones_medicas, estado_cuenta) VALUES
(SELECT id_usuario, '12345678A', '600111222', DATE '1998-04-12', 72.80, 'Molestia leve rodilla derecha; alergia a ibuprofeno', 'ACTIVO'
FROM usuarios WHERE email = 'carlos.mendez@correo.es');
INSERT INTO alumnos (id_usuario, dni_nie, telefono, fecha_nacimiento, peso_kg, observaciones_medicas, estado_cuenta) VALUES
(SELECT id_usuario, '87654321B', '600333444', DATE '2001-09-23', 61.50, 'Sin antecedentes relevantes', 'ACTIVO'
FROM usuarios WHERE email = 'lucia.navarro@correo.es');
INSERT INTO alumnos (id_usuario, dni_nie, telefono, fecha_nacimiento, peso_kg, observaciones_medicas, estado_cuenta) VALUES
(SELECT id_usuario, '11223344C', '600555666', DATE '1995-01-15', 84.00, 'Asma leve controlada con inhalador', 'INACTIVO'
FROM usuarios WHERE email = 'diego.ruiz@correo.es');

INSERT INTO torneos (nombre_torneo, ciudad, fecha_evento, cuota_inscripcion, plazas_maximas, plazas_ocupadas) VALUES
('Open Sur Ciudad', 'Cadiz', DATE '2026-12-19', 25.00, 64, 2);
INSERT INTO torneos (nombre_torneo, ciudad, fecha_evento, cuota_inscripcion, plazas_maximas, plazas_ocupadas) VALUES
('Copa Andalucia', 'Sevilla', DATE '2027-02-14', 30.00, 128, 0);

INSERT INTO pagos (id_alumno, concepto, importe, metodo_pago, estado) VALUES
(SELECT id_alumno, 'Mensualidad Noviembre', 45.00, 'TARJETA', 'PAGADO'
FROM alumnos WHERE dni_nie = '12345678A');
INSERT INTO pagos (id_alumno, concepto, importe, metodo_pago, estado) VALUES
(SELECT id_alumno, 'Inscripcion Torneo Invierno', 25.00, 'BIZUM', 'PAGADO'
FROM alumnos WHERE dni_nie = '12345678A');
INSERT INTO pagos (id_alumno, concepto, importe, metodo_pago, estado) VALUES
(SELECT id_alumno, 'Mensualidad Noviembre', 45.00, 'EFECTIVO', 'PAGADO'
FROM alumnos WHERE dni_nie = '87654321B');
INSERT INTO pagos (id_alumno, concepto, importe, metodo_pago, estado) VALUES
(SELECT id_alumno, 'Mensualidad Septiembre', 10.00, 'TARJETA', 'PENDIENTE'
FROM alumnos WHERE dni_nie = '11223344C');

EXEC sp_inscribir_alumno_torneo(10, 10, '-73kg');
EXEC sp_inscribir_alumno_torneo(11, 10, '-73kg');

INSERT INTO resultados (id_inscripcion, ronda, puntuacion, resultado_final, registrado_por) VALUES
(10, 'Cuartos', 8, 'VICTORIA', 'juez@academia.local');
INSERT INTO resultados (id_inscripcion, ronda, puntuacion, resultado_final, registrado_por) VALUES
(11, 'Semifinal', 5, 'DERROTA', 'juez@academia.local');
