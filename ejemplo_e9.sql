-- Formato más amigable a la vista
SET LINESIZE 200
COLUMN concepto FORMAT A30
COLUMN nombre FORMAT A20
COLUMN email FORMAT A20
COLUMN metodo_pago FORMAT A20

SELECT
p.id_pago, p.concepto, p.importe, p.metodo_pago,
v.nombre, v.telefono, v.email
FROM ACAD_FINAL.pagos p
JOIN ACAD_FINAL.v_recepcion_alumnos v ON p.id_alumno = v.id_alumno
WHERE estado='PENDIENTE';
