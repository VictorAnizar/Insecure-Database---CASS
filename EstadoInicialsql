-- ============================================================================
-- ESTADO INICIAL (VULNERABLE) - ORACLE DATABASE
-- Esquema: ACAD_INIT
-- ============================================================================

-- Si ejecutas como SYS o SYSTEM en PDB:
CREATE USER ACAD_INIT IDENTIFIED BY "InitPass_2026!"
    QUOTA UNLIMITED ON USERS;
GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE,
      CREATE PROCEDURE, CREATE TRIGGER TO ACAD_INIT;

ALTER SESSION SET CURRENT_SCHEMA = ACAD_INIT;

-- Secuencias (en Oracle clásico se usan secuencias o GENERATED ALWAYS AS IDENTITY)
CREATE SEQUENCE seq_usuarios START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE seq_alumnos START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE seq_pagos START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE seq_torneos START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE seq_inscripciones START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE seq_resultados START WITH 1 INCREMENT BY 1;

-- 1. Usuarios (sin NOT NULL, sin UNIQUE en email, MD5 débil)
CREATE TABLE usuarios (
    id_usuario     NUMBER DEFAULT seq_usuarios.NEXTVAL PRIMARY KEY,
    nombre         VARCHAR2(100),
    email          VARCHAR2(120),
    password_hash  VARCHAR2(255),
    rol            VARCHAR2(30),
    activo         NUMBER(1) DEFAULT 1,
    fecha_registro DATE DEFAULT SYSDATE
);

-- 2. Alumnos (datos personales y médicos sin cifrar ni validar)
CREATE TABLE alumnos (
    id_alumno           NUMBER DEFAULT seq_alumnos.NEXTVAL PRIMARY KEY,
    id_usuario          NUMBER REFERENCES usuarios(id_usuario),
    dni_nie             VARCHAR2(20),
    telefono            VARCHAR2(30),
    fecha_nacimiento    DATE,
    peso_kg             NUMBER(5,2),
    observaciones_medicas VARCHAR2(1000),
    estado_cuenta       VARCHAR2(20) DEFAULT 'ACTIVO'
);

-- 3. Pagos (permite importes negativos o nulos)
CREATE TABLE pagos (
    id_pago     NUMBER DEFAULT seq_pagos.NEXTVAL PRIMARY KEY,
    id_alumno   NUMBER REFERENCES alumnos(id_alumno),
    concepto    VARCHAR2(120),
    importe     NUMBER(8,2),
    metodo_pago VARCHAR2(30),
    fecha_pago  DATE DEFAULT SYSDATE,
    estado      VARCHAR2(20)
);

-- 4. Torneos
CREATE TABLE torneos (
    id_torneo         NUMBER DEFAULT seq_torneos.NEXTVAL PRIMARY KEY,
    nombre_torneo     VARCHAR2(120),
    ciudad            VARCHAR2(80),
    fecha_evento      DATE,
    cuota_inscripcion NUMBER(7,2),
    plazas_maximas    NUMBER,
    plazas_ocupadas   NUMBER DEFAULT 0
);

-- 5. Inscripciones
CREATE TABLE inscripciones (
    id_inscripcion     NUMBER DEFAULT seq_inscripciones.NEXTVAL PRIMARY KEY,
    id_alumno          NUMBER REFERENCES alumnos(id_alumno),
    id_torneo          NUMBER REFERENCES torneos(id_torneo),
    categoria_peso     VARCHAR2(30),
    estado_inscripcion VARCHAR2(25),
    fecha_inscripcion  DATE DEFAULT SYSDATE
);

-- 6. Resultados
CREATE TABLE resultados (
    id_resultado     NUMBER DEFAULT seq_resultados.NEXTVAL PRIMARY KEY,
    id_inscripcion   NUMBER REFERENCES inscripciones(id_inscripcion),
    ronda            VARCHAR2(40),
    puntuacion       NUMBER,
    resultado_final  VARCHAR2(20),
    registrado_por   VARCHAR2(80),
    fecha_registro   DATE DEFAULT SYSDATE
);

-- ============================================================================
-- DATOS DE PRUEBA INICIALES
-- ============================================================================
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
(4, '12345678A', '600111222', DATE '1998-04-12', 72.80, 'Molestia leve rodilla derecha; alergia a ibuprofeno', 'ACTIVO');
INSERT INTO alumnos (id_usuario, dni_nie, telefono, fecha_nacimiento, peso_kg, observaciones_medicas, estado_cuenta) VALUES
(5, '87654321B', '600333444', DATE '2001-09-23', 61.50, 'Sin antecedentes relevantes', 'ACTIVO');
INSERT INTO alumnos (id_usuario, dni_nie, telefono, fecha_nacimiento, peso_kg, observaciones_medicas, estado_cuenta) VALUES
(6, '11223344C', '600555666', DATE '1995-01-15', 84.00, 'Asma leve controlada con inhalador', 'INACTIVO');

INSERT INTO pagos (id_alumno, concepto, importe, metodo_pago, estado) VALUES
(1, 'Mensualidad Noviembre', 45.00, 'TARJETA', 'PAGADO');
INSERT INTO pagos (id_alumno, concepto, importe, metodo_pago, estado) VALUES
(1, 'Inscripcion Torneo Invierno', 25.00, 'BIZUM', 'PAGADO');
INSERT INTO pagos (id_alumno, concepto, importe, metodo_pago, estado) VALUES
(2, 'Mensualidad Noviembre', 45.00, 'EFECTIVO', 'PAGADO');
INSERT INTO pagos (id_alumno, concepto, importe, metodo_pago, estado) VALUES
(3, 'Mensualidad Septiembre', -10.00, 'TARJETA', 'ERROR');

INSERT INTO torneos (nombre_torneo, ciudad, fecha_evento, cuota_inscripcion, plazas_maximas, plazas_ocupadas) VALUES
('Open Sur Ciudad', 'Cadiz', DATE '2026-12-19', 25.00, 64, 2);
INSERT INTO torneos (nombre_torneo, ciudad, fecha_evento, cuota_inscripcion, plazas_maximas, plazas_ocupadas) VALUES
('Copa Andalucia', 'Sevilla', DATE '2027-02-14', 30.00, 128, 0);

INSERT INTO inscripciones (id_alumno, id_torneo, categoria_peso, estado_inscripcion) VALUES
(1, 1, '-73kg', 'CONFIRMADA');
INSERT INTO inscripciones (id_alumno, id_torneo, categoria_peso, estado_inscripcion) VALUES
(2, 1, '-64kg', 'CONFIRMADA');

INSERT INTO resultados (id_inscripcion, ronda, puntuacion, resultado_final, registrado_por) VALUES
(1, 'Cuartos', 8, 'VICTORIA', 'juez@academia.local');
INSERT INTO resultados (id_inscripcion, ronda, puntuacion, resultado_final, registrado_por) VALUES
(2, 'Semifinal', 5, 'DERROTA', 'juez@academia.local');

COMMIT;