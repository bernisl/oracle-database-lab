He leído la política de uso de IA de la asignatura.


# Declaración de uso de IA · Lab 8 · E058


## Entrada 1
- **Herramienta:** Claude
- **Prompt (literal, copiado tal cual):**
```text
Explícame en palabras sencillas qué diferencia hay entre ORA-01555 y ORA-30036 en Oracle y qué columnas de V$UNDOSTAT ayudan a ver cada uno.
```
- **Código recibido (el fragmento, o la ruta del archivo donde está):**
```sql
SELECT begin_time, end_time, maxquerylen, ssolderrcnt, nospaceerrcnt FROM v$undostat;
```
- **Dónde lo usé (parte, script o pregunta):** Parte C, casos C05 y C06
- **Propósito (para qué lo necesitaba):** aclarar la diferencia entre ambos errores de undo antes de interpretar mis salidas
- **Qué hace (con mis palabras; línea a línea si es SQL corto):** muestra por franjas de tiempo la consulta más larga (MAXQUERYLEN), los fallos por instantánea antigua del lector (SSOLDERRCNT) y los fallos por falta de espacio del escritor (NOSPACEERRCNT)
- **Evidencia de ejecución:** docs/bitacora/lab8/evidencia/casos/ (salidas de C05 y C06)


## Entrada 2
- **Herramienta:** Claude
- **Prompt (literal, copiado tal cual):**
```text
¿Por qué un DELETE en una tabla padre puede quedarse esperando si hay un INSERT sin confirmar en una tabla hija con una clave ajena sin índice?
```
- **Código recibido (el fragmento, o la ruta del archivo donde está):**
```sql
CREATE INDEX idx_mov_id_cuenta ON u8.movimiento(id_cuenta) ONLINE;
```
- **Dónde lo usé (parte, script o pregunta):** Parte B, caso C03
- **Propósito (para qué lo necesitaba):** entender por qué ocurría el bloqueo sin compartir filas y cómo crear el índice sin cortar las operaciones en curso
- **Qué hace (con mis palabras; línea a línea si es SQL corto):** crea un índice sobre la columna de clave ajena ID_CUENTA de la tabla MOVIMIENTO en modo ONLINE para permitir comprobar hijos sin bloquear transacciones abiertas
- **Evidencia de ejecución:** docs/bitacora/lab8/evidencia/casos/ (salidas de C03)


## Entrada 3
- **Herramienta:** Claude
- **Prompt (literal, copiado tal cual):**
```text
Si un comando o script del laboratorio me da un fallo o no encuentro una orden, ¿qué debo revisar primero sin tocar la base de datos?
```
- **Código recibido (el fragmento, o la ruta del archivo donde está):**
```bash
caso8 --lista
caso8 --preparar
```
- **Dónde lo usé (parte, script o pregunta):** Partes A a E (dudas puntuales sobre comandos y salidas en terminal)
- **Propósito (para qué lo necesitaba):** comprobar qué órdenes del kit usar cuando tenía dudas con la ejecución o necesitaba devolver el banco U8 al estado inicial
- **Qué hace (con mis palabras; línea a línea si es SQL corto):** lista los casos disponibles del laboratorio (caso8 --lista) y restaura el banco U8 y la configuración inicial si algún paso quedó a medias (caso8 --preparar)
- **Evidencia de ejecución:** docs/bitacora/lab8/evidencia/09-verificacion-final.txt
