<!--
PLANTILLA de docs/PLAN-AGENTES.md para repartir trabajo entre agentes en paralelo.

Cómo usarla:
  1. Copia este archivo al repo como docs/PLAN-AGENTES.md. Es local: no se commitea
     (comprueba con `git check-ignore -v docs/PLAN-AGENTES.md`).
  2. Sustituye el ejemplo, que es ficticio, y borra este comentario.
  3. Cada encargo se pega tal cual en un agente sin contexto previo: tiene que bastarse solo.
     Para las reglas de ingeniería remite a AGENTS.md; no las repitas.
  4. Cuando las olas estén fusionadas, vacía el archivo: un plan viejo confunde.

Las reglas del reparto están en el README, "Planifica antes de paralelizar".
-->

# Plan de agentes · <NOMBRE_PROYECTO>

| Ola | Agente | Tarea | Rama | Puerto | IDs reservados |
|---|---|---|---|---|---|
| 1 | A | Eliminar producto desde la API | `feat/eliminar-producto` | 8001 | RF-3 |
| 1 | B | Nombre de producto sin distinguir mayúsculas | `fix/nombre-duplicado` | 8002 | RF-2 CA2 |
| 2 | C | Botón de eliminar en el panel de administración | `feat/boton-eliminar` | 8003 | RF-5 |

C empieza solo cuando el PR de A esté fusionado en `main`. El merge lo hace una persona.

A y B tocan `docs/REQUERIMIENTOS.md`: quien se fusione después actualiza su rama.

## Encargo A

```text
Repo: <ruta-del-repo>
Rama: feat/eliminar-producto, en un worktree propio desde main actualizado.
Sigue AGENTS.md.

PROBLEMA
No hay forma de eliminar un producto: hoy solo se puede crear y listar.

CRITERIOS DE ACEPTACIÓN
1. DELETE /api/productos/{id} sin token válido responde 401.
2. Con un id inexistente responde 404.
3. Tras eliminarlo, el producto deja de aparecer en GET /api/productos.
4. Los pedidos que lo incluían conservan su línea con nombre y precio originales.

REQUERIMIENTOS (texto aprobado; regístralo antes del código)
RF-3 "Eliminar producto (admin)" con los criterios de arriba.

ARCHIVOS
<archivos que se espera tocar, incluidos tests y docs/REQUERIMIENTOS.md>

TRAMPAS COMPROBADAS
<Lo que se vio al leer el código y haría fallar un intento ingenuo. Ej.: "las líneas de
pedido referencian al producto: un borrado físico rompe el CA4".>

FUERA DE ALCANCE
El panel de administración (es la tarea C).

VALIDACIÓN
- <COMANDO_TEST> en verde, con tests del caso feliz y de cada error.
- Levanta la app en el puerto 8001, con datos de prueba, y comprueba los criterios con
  peticiones reales.

ENTREGA
Commit, push y PR hacia main. No fusiones.
```
