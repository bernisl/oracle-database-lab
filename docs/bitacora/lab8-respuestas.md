# Laboratorio 8 · Respuestas · E058

<!--
CÓMO SE RELLENA
- Copia este archivo como docs/bitacora/lab8-respuestas.md y pon tu código en el título.
- Responde con TUS números: cada respuesta cita el archivo de evidencia de donde sale (docs/bitacora/lab8/evidencia/...).
  Una cifra sin evidencia no puntúa. Las cifras del PPTX son de referencia: las tuyas serán parecidas, no iguales.
- 3 a 6 líneas por pregunta. No pegues salidas enteras: el archivo de evidencia ya las tiene.
- No borres los títulos: scripts/lab8/09-verificacion-final.sh comprueba que están todos.
-->

## Parte B · C01 · La sesión bloqueadora
1. En el árbol de `t8 bloqueos`, ¿quién bloqueaba, en qué estado (STATUS) y cuántos segundos llevaba así? ¿Cuántas sesiones esperaban y qué evento?

La que bloqueaba era la sesión 224 (la pantalla de Ana, usuario U8). Estaba INACTIVE, o sea, no hacía nada, y llevaba 18 segundos así con el UPDATE sin confirmar. Detrás había 3 sesiones esperando (las tres transferencias, SID 21, 58 y 176), las tres con el evento `enq: TX - row lock contention`. En V$LOCK se ve que la 224 tenía el TX en X(6) con BLOCK = 1 y las otras lo pedían en X(6).
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T163058Z_C01_diagnosticar.txt`

2. ¿Por qué no se arregla subiendo el aislamiento ni reiniciando la base? ¿Qué hace MAX_IDLE_BLOCKER_TIME y qué valor pusiste?

Porque el problema no es de la base, es que una persona dejó una transacción abierta y se fue. Cambiar el aislamiento no quita el bloqueo de la fila, y reiniciar la base es matar a todo el mundo para solucionar a uno solo. Lo correcto es matar solo a la sesión abandonada (con su SID y SERIAL#), y eso deshace su -10. MAX_IDLE_BLOCKER_TIME hace eso solo: si una sesión que bloquea a otras lleva más de X minutos sin hacer nada, Oracle la corta. Yo lo puse a 5 minutos.
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T163103Z_C01_solucionar.txt` y `docs/bitacora/lab8/evidencia/casos/20261203T163105Z_C01_validar.txt` (saldo 1015)


## Parte B · C02 · El interbloqueo (ORA-00060)
1. Copia las dos filas del grafo (*deadlock graph*) y explica qué tenía y qué pedía cada sesión.

```
TX-00010015-0000030A-CE1992F3-00000000   31  177  X   32274   86   58      X  1410
TX-000A001A-000005AC-CE1992F3-00000000   86   58  X    1410   31  177      X 32274
```
La sesión 177 tenía bloqueada una fila (la primera TX) y esperaba la de la 58. La sesión 58 tenía la otra fila y esperaba la de la 177. Cada una tenía justo lo que la otra necesitaba, así que ninguna podía avanzar. Es la transferencia 201->202 contra la 202->201.
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T163119Z_C02_diagnosticar.txt`

2. ¿Qué deshizo Oracle exactamente (la sentencia o la transacción)? ¿Por qué el orden fijo de bloqueo lo evita?

Oracle solo deshizo la sentencia que estaba esperando en la víctima (L1, 201->202), no toda la transacción. Después fue el manejador del procedimiento el que hizo ROLLBACK de todo. Quedaron 1020 / 980, que suman 2000, así que no se perdió dinero pero sí faltó una transferencia. Si todos bloquean las cuentas en el mismo orden (de menor a mayor id), nunca puede pasar que uno tenga la A y quiera la B mientras el otro tiene la B y quiere la A: el segundo simplemente espera un poco. Tras el cambio quedaron 1010 / 990 y ningún ORA-00060.
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T163116Z_C02_entender.txt` y `docs/bitacora/lab8/evidencia/casos/20261203T163128Z_C02_validar.txt`


## Parte B · C03 · La clave ajena sin índice
1. ¿Qué evento y qué petición (REQUEST) tenía el DELETE en 26ai, y sobre qué tabla apuntaba ROW_WAIT_OBJ#?

El DELETE (sesión 63, acción bajas) estaba en `enq: TX - row lock contention` y pedía el TX de la cafetería en modo S(4). Su ROW_WAIT_OBJ# apuntaba a MOVIMIENTO, que es la tabla hija, aunque el DELETE no toca ninguna fila de ahí. La cafetería (sesión 177) tenía MOVIMIENTO en RX(3) por su INSERT sin confirmar. La FK_MOV_CUENTA no tenía índice.
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T163144Z_C03_diagnosticar.txt`

2. Tiempo del DELETE antes y después del índice. ¿Por qué creaste el índice ONLINE?

Antes del índice el DELETE no terminaba: llevaba 5 segundos esperando y seguiría hasta que la cafetería confirmara (la cuenta 10003 tenía 0 movimientos). Después del índice tardó 0,00 s con el INSERT todavía abierto. El índice tardó 0,86 s en crearse. Lo hice ONLINE para no parar al resto mientras se crea: con ONLINE la gente puede seguir metiendo movimientos, y si no lo pones la tabla queda bloqueada durante la creación.
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T163141Z_C03_entender.txt`, `docs/bitacora/lab8/evidencia/casos/20261203T163149Z_C03_solucionar.txt` y `docs/bitacora/lab8/evidencia/casos/20261203T163158Z_C03_validar.txt`


## Parte B · C04 · La actualización perdida
1. Saldo esperado y saldo obtenido. Dibuja (en texto) la secuencia de lecturas y escrituras que pierde el ingreso.

Esperado 1300, obtenido 1100. Pasó esto:
```
I1 lee 1000 | I2 lee 1000 | I3 lee 1000     (nadie bloquea al leer)
... 1 s de antifraude en las tres ...
I1 escribe 1000+100 = 1100 y confirma
I2 escribe 1000+100 = 1100 y confirma   (pisa lo de I1)
I3 escribe 1000+100 = 1100 y confirma   (pisa lo de I2)
```
Las tres leyeron el mismo saldo viejo, así que dos ingresos se perdieron sin dar ningún error.
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T163211Z_C04_entender.txt` y `docs/bitacora/lab8/evidencia/casos/20261203T163213Z_C04_diagnosticar.txt` (ORA_ROWSCN 7591078)

2. Compara SELECT ... FOR UPDATE, UPDATE atómico y control optimista con versión: qué ganas y qué pierdes con cada uno.

- FOR UPDATE: bloquea la fila al leerla y los demás esperan. Ganas que siempre cuadra y puedes decidir con el valor leído, pero pierdes tiempo, porque los tres ingresos tardaron unos 3 s al ir en fila.
- UPDATE atómico (`saldo = saldo + 100`): es lo más simple y rápido, pero solo vale si no necesitas mirar el saldo antes para decidir algo.
- Optimista con versión: no bloqueas a nadie mientras piensas, pero si alguien cambió la fila antes que tú, tu UPDATE no hace nada y la aplicación tiene que reintentar.
Con FOR UPDATE quedó en 1300 y 0 errores. Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T163220Z_C04_validar.txt`


## Parte B · C09 · ORA-00054 y la cola de pagos
1. ¿Qué sesión, MODULE/ACTION y modo (LOCKED_MODE) tenía la tabla cuando falló el ALTER TABLE? ¿Cuánto valía DDL_LOCK_TIMEOUT?

La tabla PAGO_PENDIENTE la tenía la sesión 63, con MODULE L8-C09 y ACTION cobros, en modo RX(3). Estaba INACTIVE desde hacía 7 s con dos pagos reservados. DDL_LOCK_TIMEOUT valía 0, así que el ALTER TABLE no esperaba nada y fallaba al momento con ORA-00054.
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T163232Z_C09_diagnosticar.txt` y `docs/bitacora/lab8/evidencia/casos/20261203T163230Z_C09_entender.txt`

2. ¿Qué filas cogió el segundo cobrador con SKIP LOCKED y cuántos segundos esperó el ALTER TABLE con DDL_LOCK_TIMEOUT = 60? ¿Qué diferencia hay entre NOWAIT, WAIT n y SKIP LOCKED?

Con SKIP LOCKED el segundo cobrador cogió los pagos 3, 4, 5 y 6 y se saltó el 1 y el 2, que ya estaban cogidos. El ALTER TABLE con DDL_LOCK_TIMEOUT = 60 esperó 5,16 s, justo hasta que acabó el cobro, y luego cambió la columna. La diferencia es esta: NOWAIT falla al momento si la fila está ocupada, WAIT n espera como mucho n segundos y luego falla, y SKIP LOCKED no espera ni falla, simplemente se salta las filas ocupadas y coge las libres.
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T163241Z_C09_solucionar.txt` y `docs/bitacora/lab8/evidencia/casos/20261203T163243Z_C09_validar.txt`


## Parte B · C13 · SAVEPOINT y LOCK TABLE
1. Saldos de 501, 502 y 503 antes y después del arreglo. ¿Qué deshace ROLLBACK TO SAVEPOINT, qué deja y por qué la transacción sigue abierta?

Antes del arreglo quedaban 1000 / 1000 / 0, porque la comisión falló (ORA-02290) y el ROLLBACK se llevó también el pago. Después del arreglo quedan 900 / 1100 / 0 y una comisión pendiente (id_pago 7). ROLLBACK TO SAVEPOINT solo deshace lo que se hizo después del savepoint, que aquí es la comisión, y deja hecho el pago de antes. La transacción sigue abierta porque ROLLBACK TO no es un final: falta el COMMIT, que es el que confirma el pago.
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T163005Z_C13_entender.txt` y `docs/bitacora/lab8/evidencia/casos/20261203T163028Z_C13_validar.txt`

2. ¿Por qué S2, que ya esperaba la fila 502, siguió esperando tras el ROLLBACK TO, y S3 sí la obtuvo? ¿Qué modo TM tenía la tabla y por qué SHARE NOWAIT dio ORA-00054 y ROW SHARE no?

S2 ya estaba en la cola esperando a la transacción de S1, no a la fila en sí. Por eso, aunque el ROLLBACK TO soltó la fila 502, S2 siguió esperando (en mi prueba la sesión 224 seguía bloqueada por la 21) hasta que S1 terminó del todo. S3 llegó nueva, encontró la fila libre y la cogió al momento con NOWAIT. La tabla estaba en RX(3) por el UPDATE. SHARE (4) no es compatible con RX y por eso dio ORA-00054, mientras que ROW SHARE (2) sí convive con RX y entró sin problema.
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T163022Z_C13_diagnosticar.txt`


## Parte B · C14 · Lectura consistente del cuadre
1. DIFERENCIA con READ COMMITTED, con SERIALIZABLE y con READ ONLY. ¿Por qué cambia, si cada consulta es consistente por sí sola?

Con READ COMMITTED salió DIFERENCIA=500, con SERIALIZABLE salió 0 y con READ ONLY también 0. Cambia porque en READ COMMITTED cada SELECT hace su propia foto en el momento en que empieza: la primera suma se hizo antes del ingreso de 500 y la segunda después. Cada una está bien por separado, pero son de momentos distintos. Con SERIALIZABLE o READ ONLY las dos sumas usan la foto del principio de la transacción.
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T163251Z_C14_entender.txt`, `docs/bitacora/lab8/evidencia/casos/20261203T163257Z_C14_diagnosticar.txt` y `docs/bitacora/lab8/evidencia/casos/20261203T163303Z_C14_validar.txt`

2. ¿Qué error dio el UPDATE dentro de READ ONLY? ¿Qué precio tiene alargar una transacción de solo lectura (piensa en el undo y en ORA-01555)?

Dio ORA-01456 (no se puede hacer insert, delete ni update en una transacción READ ONLY). El precio es que, para enseñarte la foto antigua, Oracle tiene que tirar del undo. Cuanto más dure la transacción, más undo viejo necesita, y si ese undo ya se ha reutilizado el informe falla con ORA-01555. Por eso conviene que un informe READ ONLY sea lo más corto posible y acabe con COMMIT.
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T163257Z_C14_diagnosticar.txt`


## Parte C · C05 · ORA-01555
1. Tamaño del undo, AUTOEXTENSIBLE, UNDO_RETENTION y a qué segundo falló el informe. ¿Qué dicen MAXQUERYLEN y SSOLDERRCNT de V$UNDOSTAT?

El undo era UNDO_L8, de 10 MB y sin poder crecer (AUTOEXTENSIBLE = NO). UNDO_RETENTION estaba en 900 s. El informe falló a los 20,39 s con ORA-01555 en el segmento _SYSSMU14. Los lotes terminaron bien en 1,97 s. En V$UNDOSTAT, la franja de las 16:32 tiene SSOLDERRCNT = 1, que es justo el ORA-01555 del informe. MAXQUERYLEN salió 0 porque la franja todavía no se había cerrado cuando la miré, y la retención ajustada había bajado a 638 s, menos de los 900 que pedía. Casi todo el undo (9 MB) estaba UNEXPIRED.
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T164200Z_C05_entender.txt` y `docs/bitacora/lab8/evidencia/casos/20261203T164202Z_C05_diagnosticar.txt`

2. ¿Quién sufre el error y quién lo provoca? ¿Por qué RETENTION GUARANTEE no es gratis?

Lo sufre el que lee, el informe, que necesita el undo viejo para ver los datos como estaban al empezar. Lo provocan los que escriben, los lotes, que al confirmar cada 1000 filas dejan su undo libre para reutilizar y lo pisan. RETENTION GUARANTEE obliga a Oracle a no tocar el undo que está dentro de la retención. Eso protege al informe, pero si el undo se llena los que escriben ya no tienen sitio y fallan con ORA-30036. Lo arreglé dando espacio: 200 MB autoextensible y retención de 1800 s.
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T164205Z_C05_solucionar.txt` y `docs/bitacora/lab8/evidencia/casos/20261203T164229Z_C05_validar.txt`


## Parte C · C06 · ORA-30036
1. Bloques y MB de undo que necesitaba la carga (USED_UBLK) y tamaño del undo cuando falló.

La carga de 200000 filas necesitó 5651 bloques de undo (USED_UBLK), que son 44,1 MB. Cuando falló, el undo era UNDO_L8 de solo 10 MB, sin autoextensión y con 8,4 MB UNEXPIRED. Por eso dio ORA-30036 a los 0,86 s. Necesitaba más de 4 veces lo que había. En V$UNDOSTAT se ve SIN_ESPACIO (NOSPACEERRCNT) = 1.
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T164236Z_C06_entender.txt`, `docs/bitacora/lab8/evidencia/casos/20261203T164238Z_C06_diagnosticar.txt` y `docs/bitacora/lab8/evidencia/casos/20261203T164246Z_C06_validar.txt`

2. ¿Qué pasaría con la atomicidad si partieras la carga en lotes con COMMIT? ¿Cuándo lo aceptarías?

Si la parto en trozos con COMMIT, la carga deja de ser "todo o nada". Si falla a la mitad, se queda la mitad hecha y la otra mitad no, y hay que saber por dónde iba para seguir. Además, confirmar a menudo libera undo y eso puede hacer que un informe que esté leyendo la tabla falle con ORA-01555. Lo aceptaría si la carga se puede repetir sin problema (por ejemplo, marcando qué filas ya se hicieron) y no hay nadie leyendo esa tabla a la vez. Si no, prefiero darle espacio al undo.
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T164241Z_C06_solucionar.txt`


## Parte C · C12 · Recuperación de la instancia
1. ¿Qué valores tenían las cuentas 1 y 2 tras la caída y por qué una sobrevive y la otra no? Copia las líneas del alert log que lo prueban.

La cuenta 1 quedó en 1111 y la cuenta 2 en 1000. La 1 sobrevive porque se hizo COMMIT antes de la caída, y al confirmar su redo ya estaba escrito en disco. La 2 (2222) no se había confirmado, así que al arrancar se deshizo y volvió a 1000. Líneas del alert log:
```
Shutting down Oracle instance (abort) (OS id: 5578).
Instance terminated by USER, PID = 5578
16:43:08 Started redo application at
16:43:09 Completed redo application of 54.11MB
16:43:09 Completed crash recovery at
```
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T164305Z_C12_diagnosticar.txt`, `docs/bitacora/lab8/evidencia/casos/20261203T164315Z_C12_solucionar.txt` y `docs/bitacora/lab8/evidencia/casos/20261203T164318Z_C12_validar.txt`

2. ¿Qué parte hace el roll forward (redo) y qué parte el rollback (undo)? ¿Por qué no hubo que restaurar nada?

El roll forward vuelve a aplicar todo lo que hay en el redo (54,11 MB en mi caso), lo confirmado y lo no confirmado, para dejar los ficheros como estaban justo al caer. Luego se abre la base, y el rollback usa el undo para quitar lo que no se confirmó, como el 2222 de la cuenta 2. No hubo que restaurar nada porque los ficheros estaban bien: solo se cayó la instancia (la memoria y los procesos), no se perdió ningún disco. Con un STARTUP fue suficiente y Oracle lo hizo solo.
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T164315Z_C12_solucionar.txt` y `docs/bitacora/lab8/evidencia/casos/20261203T164319Z_C12_observar.txt`


## Parte C · C15 · Flashback, undo temporal y cambio de undo
1. SCN anotado, filas de la cuenta 77 antes del borrado, después y recuperadas con AS OF SCN. ¿Hasta cuándo habrías podido recuperarlas?

El SCN anotado fue 8599105. Antes del borrado la cuenta 77 tenía 20 movimientos, después 0, y con `AS OF SCN 8599105` volví a ver las 20 y las recuperé con un INSERT ... SELECT (20 rows created). Se podían recuperar mientras el undo de ese DELETE siguiera ahí, más o menos los 900 s de UNDO_RETENTION, que son unos 15 minutos. No está garantizado: si hiciera falta espacio, Oracle podría reutilizarlo antes y daría ORA-01555.
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T164323Z_C15_provocar.txt`, `docs/bitacora/lab8/evidencia/casos/20261203T164325Z_C15_entender.txt` y `docs/bitacora/lab8/evidencia/casos/20261203T164330Z_C15_solucionar.txt`

2. Redo generado por la carga en la tabla temporal con TEMP_UNDO_ENABLED = FALSE y = TRUE. Al cambiar UNDO_TABLESPACE, ¿qué estado tenían los segmentos del undo antiguo y del nuevo?

Con TEMP_UNDO_ENABLED = FALSE, meter 20000 filas en la tabla temporal generó 124776 bytes de redo. Con TRUE solo 280 bytes, porque el undo se va al tablespace temporal y no genera redo. Al cambiar UNDO_TABLESPACE a UNDO_L8B, los segmentos de UNDOTBS1 quedaron OFFLINE (10) y los de UNDO_L8B ONLINE (10). Solo puede haber un undo activo a la vez. Luego lo volví a dejar en UNDOTBS1 y borré UNDO_L8B.
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T164329Z_C15_diagnosticar.txt` y `docs/bitacora/lab8/evidencia/casos/20261203T164333Z_C15_validar.txt`


## Parte D · Incidente 1 · INC-806
- **Síntoma (con números):** A la cuenta 458 le llegaron tres ingresos de 100 € a la vez, partiendo de 1000. Tenía que acabar en 1300 y se quedó en 1100. No salió ningún error ni nadie se quedó esperando. Evidencia: `docs/bitacora/lab8/evidencia/incidentes/20261203T164609Z_INC-806_romper.txt` y el primer verificar en FALLO, `docs/bitacora/lab8/evidencia/incidentes/20261203T164613Z_INC-806_verificar.txt`.
- **Pasos del PB-8 seguidos (herramientas y vistas):** En el paso 0 lo clasifiqué como "resultado incorrecto sin error", que es el apartado D (anomalía). Como no había esperas, `t8 bloqueos` no iba a enseñar nada, así que fui directo al código: `SELECT line, text FROM dba_source WHERE owner='U8' AND name='INGRESAR'`. Comprobé además el saldo de la 458 (1100).
- **Causa raíz:** El procedimiento U8.INGRESAR lee el saldo sin bloquear la fila, espera 1 s (antifraude) y luego escribe `v_saldo + p_importe`. Los tres ingresos leyeron 1000 a la vez y los tres escribieron 1100, cada uno pisando al anterior. Es una actualización perdida (lost update), como en C04.
- **Arreglo aplicado (órdenes exactas) y por qué ese:** Cambié el SELECT del procedimiento por `SELECT saldo INTO v_saldo FROM u8.cuenta WHERE id_cuenta = p_cuenta FOR UPDATE;` (script `scripts/lab8/inc-806-arreglo.sql`, ejecutado con `docker exec -i oralab-26ai sqlplus -s / as sysdba < scripts/lab8/inc-806-arreglo.sql`). Elegí FOR UPDATE y no `saldo = saldo + x` porque el procedimiento hace comprobaciones con el saldo leído, así que necesita que ese valor sea el bueno hasta que escriba. No toqué el aislamiento: con SERIALIZABLE la app tendría que reintentar cuando salta ORA-08177.
- **Verificación (archivo de evidencia con todo OK):** `docs/bitacora/lab8/evidencia/incidentes/20261203T164633Z_INC-806_verificar.txt`: repite los tres ingresos a la vez y la cuenta 458 termina en 1300.
- **Prevención (qué evitaría que se repita) y qué precio aceptas:** Revisar el código buscando el patrón "leo, calculo fuera y escribo un valor fijo", y que toda lectura que luego se va a usar para escribir lleve FOR UPDATE (o que se sume directamente en el UPDATE). El precio es que los ingresos a la misma cuenta van en fila: los tres tardan unos 3 s en vez de 1. Lo acepto porque es mejor tardar un poco que perder dinero.

## Parte D · Incidente 2 · INC-808
- **Síntoma (con números):** `SELECT COUNT(*) FROM u8.v_campana` devolvía 0 clientes, sin ningún error, desde que alguien metió una fila en U8.SEGMENTO_VETADO. Tenían que salir 1200 (los ESTANDAR, porque el vetado es PREMIUM). Evidencia: `docs/bitacora/lab8/evidencia/incidentes/20261203T164639Z_INC-808_romper.txt` y el verificar en FALLO, `docs/bitacora/lab8/evidencia/incidentes/20261203T164641Z_INC-808_verificar.txt`.
- **Pasos del PB-8 seguidos (herramientas y vistas):** En el paso 0 era "resultado incorrecto sin error", apartado D (anomalía o NULL). Miré los datos con `SELECT segmento, COUNT(*) FROM u8.segmento_vetado GROUP BY segmento;` y había PREMIUM y también una fila con NULL. Luego leí la vista en `user_views`/`dba_views`, que usaba `segmento NOT IN (SELECT segmento FROM u8.segmento_vetado)`. También conté los clientes por segmento: ESTANDAR 1200, PREMIUM 600 y sin segmento 200.
- **Causa raíz:** NOT IN con un NULL en la lista. Para cada cliente Oracle pregunta "¿segmento <> PREMIUM y segmento <> NULL?". Comparar con NULL nunca da verdadero (da "no se sabe"), así que ninguna fila pasa el filtro y la vista sale vacía.
- **Arreglo aplicado (órdenes exactas) y por qué ese:** Rehíce la vista con NOT EXISTS y dejé fuera a los clientes sin segmento: `CREATE OR REPLACE VIEW u8.v_campana AS SELECT c.id_cliente, c.nombre FROM u8.cliente c WHERE c.segmento IS NOT NULL AND NOT EXISTS (SELECT 1 FROM u8.segmento_vetado v WHERE v.segmento = c.segmento);` (script `scripts/lab8/inc-808-arreglo.sql`). No borré el NULL porque es un dato de Marketing y lo usan para otra cosa. NOT EXISTS no tiene el problema porque solo busca si existe una fila que coincida: la fila del NULL nunca coincide con nada, así que simplemente no cuenta, en vez de estropear toda la comparación.
- **Verificación (archivo de evidencia con todo OK):** `docs/bitacora/lab8/evidencia/incidentes/20261203T164650Z_INC-808_verificar.txt`: la campaña tiene 1200 clientes y la tabla de vetados sigue teniendo su NULL (1).
- **Prevención (qué evitaría que se repita) y qué precio aceptas:** Usar NOT EXISTS en vez de NOT IN cuando la subconsulta pueda traer NULL, o poner `NOT NULL` en la columna SEGMENTO_VETADO.SEGMENTO si Marketing deja de necesitar ese NULL. El precio es casi nada: la consulta es un poco más larga de escribir, y si pusiera la restricción NOT NULL habría que hablarlo antes con Marketing.

## Parte E · Reflexión
1. De los once casos ★, ¿cuál se parece más a algo que hayas visto en una aplicación real o en tus prácticas? ¿Qué harías distinto ahora?

El que más me suena es C04, el de la actualización perdida, que además me tocó otra vez en el INC-806. En prácticas de otras asignaturas he hecho cosas del estilo "leo el stock, resto en el código y guardo el número", y nunca pensé qué pasa si dos personas lo hacen a la vez, porque probando yo solo siempre funcionaba. Lo que más me sorprendió es que no da ningún error: simplemente el número sale mal. Ahora, cuando tenga que leer un valor para luego cambiarlo, usaría `UPDATE ... SET x = x + 1` directamente o un `SELECT ... FOR UPDATE`, y probaría con varias sesiones a la vez y no solo con una.
Evidencia: `docs/bitacora/lab8/evidencia/casos/20261203T163211Z_C04_entender.txt` y `docs/bitacora/lab8/evidencia/incidentes/20261203T164633Z_INC-806_verificar.txt`

2. Un caso sin ★ (C07, C08, C10 o C11) que hayas hecho y qué aprendiste de él (opcional, cuenta para la certificación).

No hice los casos sin ★ como tales, pero el INC-808 es el mismo problema que C07 (NOT IN con un NULL), así que lo trabajé por ahí. Aprendí que con un solo NULL en la lista, NOT IN devuelve 0 filas y no avisa de nada, porque comparar con NULL no da ni verdadero ni falso. Desde ahora usaré NOT EXISTS cuando la subconsulta pueda traer NULL.
Evidencia: `docs/bitacora/lab8/evidencia/incidentes/20261203T164650Z_INC-808_verificar.txt`
