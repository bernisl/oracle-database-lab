-- INC-806 · arreglo: leer el saldo bloqueando la fila (FOR UPDATE) para que los ingresos simultáneos vayan en fila
ALTER SESSION SET CONTAINER = FREEPDB1;
CREATE OR REPLACE PROCEDURE u8.ingresar (p_cuenta NUMBER, p_importe NUMBER) AS
  v_saldo NUMBER;
BEGIN
  SELECT saldo INTO v_saldo FROM u8.cuenta WHERE id_cuenta = p_cuenta FOR UPDATE;
  DBMS_SESSION.SLEEP(1);                  -- validaciones de la aplicacion (antifraude, limites...)
  UPDATE u8.cuenta SET saldo = v_saldo + p_importe WHERE id_cuenta = p_cuenta;
  COMMIT;
END;
/
SHOW ERRORS
SELECT object_name, status FROM dba_objects WHERE owner = 'U8' AND object_name = 'INGRESAR';
