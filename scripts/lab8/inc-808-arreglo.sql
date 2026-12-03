-- INC-808 · arreglo: NOT EXISTS en lugar de NOT IN (el NULL de SEGMENTO_VETADO se queda; los clientes sin segmento no entran)
ALTER SESSION SET CONTAINER = FREEPDB1;
SELECT NVL(segmento, '(NULL)') AS segmento, COUNT(*) FROM u8.segmento_vetado GROUP BY segmento;
SELECT COUNT(*) AS campana_antes FROM u8.v_campana;
CREATE OR REPLACE VIEW u8.v_campana AS
  SELECT c.id_cliente, c.nombre
  FROM   u8.cliente c
  WHERE  c.segmento IS NOT NULL
  AND    NOT EXISTS (SELECT 1 FROM u8.segmento_vetado v WHERE v.segmento = c.segmento);
SELECT COUNT(*) AS campana_despues FROM u8.v_campana;
SELECT object_name, status FROM dba_objects WHERE owner = 'U8' AND object_name = 'V_CAMPANA';
