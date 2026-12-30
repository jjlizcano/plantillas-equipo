# Encargo de `<repo>/<ID>` · <resultado esperado>

El Supervisor completa esta plantilla en la raíz privada, en `<repo>/encargos/<ID>-v<N>.md`. Sustituye los campos, elimina la ayuda y conserva cada versión sin modificarla. El plan forma parte del encargo.

| Campo | Valor |
|---|---|
| Identidad | <proyecto, repositorio exacto, ID, versión, fecha y origen> |
| Coordinación | <persona responsable, raíz privada, chat del proyecto, sistema y referencia de ficha o clave de búsqueda> |
| Partida | <rama base y SHA completo> |
| Trabajo | <rama y ruta del worktree persistente fuera de la sesión> |
| Riesgo y entrega | <simple, normal o crítico> · <local o PR y rama destino> |
| Cierre | <entrega local verificada, PR listo para decisión o integración confirmada> |

## Resultado y límites

- **Necesidad** — <comportamiento actual, evidencia y resultado esperado para quien lo usa>.
- **Alcance** — <archivos permitidos, incluidas pruebas y secciones de documentación, exclusiones y operaciones prohibidas>.
- **Requisitos** — <RF nuevo, ajuste, defecto, errata o motivo por el que no aplica>. Si el proyecto exige registro previo, incluye el texto para aprobación y pide al Implementador evidencia fechada del registro antes de programar.

## Criterios y validación

| ID | Condición y acción | Resultado observable | Prueba y evidencia |
|---|---|---|---|
| CA-01 | <caso principal> | <efecto medible> | <pasos y resultado esperado> |
| CA-02 | <caso límite> | <qué se conserva> | <prueba de regresión> |

Define comandos antes de cada commit, pruebas aisladas con datos ficticios y controles obligatorios del SHA final. Incluye la validación humana exigida. Separa solo las comprobaciones expresamente posteriores a la entrega e indica responsable y fecha o condición.

## Plan

Para algo simple basta una acción con su prueba. Si hay más de tres criterios o cinco archivos, divide en subtareas secuenciales o justifica mantener el conjunto unido. En trabajo crítico añade riesgos, condiciones de parada, prueba de fallo y recuperación aislada.

| Orden | Subtarea y criterios | Archivos | Evidencia para avanzar |
|---|---|---|---|
| 1 | <acción y CA> | <rutas> | <resultado previo> |
| 2 | <acción dependiente y CA> | <rutas> | <resultado integrado> |

## Responsables y permisos

Indica proveedor, modelo y esfuerzo por rol. Adapta estos ejemplos al riesgo antes de solicitar aprobación. Mantén el esfuerzo documental incluso si el resultado es SIN IMPACTO.

| Riesgo | Implementador | Revisor independiente | Documentador |
|---|---|---|---|
| Textos o configuración sencilla | medio | medio | medio |
| Lógica | medio | alto | medio |
| Seguridad, dinero, datos, migraciones o duda | alto | alto | alto |

Designa al único Implementador que escribe e integra, delimita la auditoría en otra sesión y aplica el [estándar documental](ESTANDAR-DOCUMENTADOR.md). El Orquestador registra responsables y modelos efectivos. Ante indisponibilidad, detén la asignación. Toda sustitución requiere autorización y solo la persona responsable puede indicar otro proveedor para esa tarea.

Las casillas describen permisos solicitados. Solo la decisión verificable de la persona responsable los concede. Detén la acción si falta el permiso necesario.

- [ ] Crear o reutilizar la rama y el worktree indicados tras comprobar base, ruta y trabajo ajeno.
- [ ] Editar solo lo autorizado y probar en aislamiento.
- [ ] Crear commits locales y corregir dentro de los límites acordados.
- [ ] Solo para PR, subir la rama indicada y abrir o actualizar un único PR.

El Orquestador resuelve permisos ordinarios delegables y el Supervisor las excepciones delegables dentro del alcance. En cada caso verifica y registra acción, agente, ruta, versión y efectos. Reserva a la persona responsable los permisos personales, decisiones legales, económicas o irreversibles, fusión y despliegue. Sin cambios globales, ampliación de permisos ni evasión de controles.

## Aprobación y entrega

Cerrado el archivo, calcula el SHA-256 de sus bytes. Fuera del archivo, presenta la copia exacta con repositorio, ID, versión, huella, alcance, permisos y modalidad. Para PR incluye cifra comprobada de PR abiertos y fecha, incluso si son cero. Sin cifra, aplaza la solicitud de publicación. En local indica que no aplica.

Conserva en la ficha la copia y las referencias verificables a solicitud y respuesta humana (enlaces o chat con fecha y hora de ambas). Sigue el procedimiento del [Supervisor](SUPERVISOR.md) y del [Orquestador](ORQUESTADOR.md). Adjunta SHA completos, diferencias, comandos, resultados por criterio, informes y pendientes. Ningún criterio obligatorio sin evidencia permite cerrar.

**Ejemplo ficticio.** En el catálogo de una biblioteca, la entrega local solo permite editar la guía y crear commits en su rama. Primero corrige el título de «Préstamos» y comprueba su ancla. Después actualiza el índice en la misma rama y verifica que el enlace llega a esa sección. Entrega el SHA y el recorrido probado sin publicar.
