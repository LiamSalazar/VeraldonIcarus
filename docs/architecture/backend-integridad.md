# Línea base backend y límites de confianza

## Autenticación y ámbito

Validar firma, emisor, sujeto, audiencia, vigencia, nivel MFA y revocación aplicable de OIDC. La identidad global usa la pareja exacta issuer y subject. El broker de identidad obtiene IDs de pertenencias activas del principal verificado. Los listados de organizaciones reúnen las proyecciones permitidas desde cada ámbito en transacciones independientes. El plano de control provisiona una organización y su invitación inicial mediante un flujo auditable, sin acceso operacional implícito para administradores de plataforma.

El contexto procede de una membresía activa, un encargo de worker autenticado o un propósito público validado. El selector HTTP y el UUID carecen de autoridad. Una credencial pública incluye un sobre autenticado de tenant, versión de llave y propósito. Verificarlo antes de fijar SET LOCAL icarus.tenant_id como parámetro. El broker de identidad fija además el contexto restringido del principal. El pool usa transacciones explícitas y descarta ámbito y rol al terminar. Revalidar ámbito del trabajador al obtener objetos y al publicar. Probar reutilización del pool con alternancia de organizaciones y ambos caminos de terminación.

RLS protege frente a omisiones de filtrado. Quien tenga ejecución SQL arbitraria con credencial de servicio puede cambiar su variable de contexto. El perímetro incluye red privada, autenticación del servicio, SQL parametrizado, rotación, composición de roles y pruebas de pool. Brokers y runtime coordinan transacciones mediante un login de orquestación con sólo los roles necesarios. La API general carece de pertenencia a roles de custodia, invitaciones, captura y cargas. Los brokers de invitación y captura carecen de acceso general al directorio operacional.

El dueño DDL es NOLOGIN, los roles de aplicación son NOBYPASSRLS, se fuerza RLS y se revoca EXECUTE por defecto. Los helpers SECURITY DEFINER tienen propósito estrecho, ruta fija y ACL explícita. El runtime carece de ejecución directa sobre los triggers de custodia. La bitácora es append-only frente a roles de ejecución. Operadores con control DDL, del clúster o de llaves pertenecen al perímetro privilegiado y requieren auditoría independiente.

## Captura y custodia

| Campo | Normalización y condición |
|---|---|
| Narrativa | Entrada factual obligatoria con contenido no vacío y límite. Clasificación, investigación, sugerencias y conclusiones se guardan aparte. |
| Asunto | Opcional. Si falta, generar un título determinista por folio y registrar procedencia derivada en recepción, sin copiar narrativa. |
| Modalidad | Explícita, enumerada y permitida por política efectiva aprobada y versionada. Preservar modalidad original. |
| Fecha | Ausencia equivale a desconocida. Aceptar instante con offset, día civil o mes. Conservar precisión y zona aplicable sin inventar hora. Estampar la recepción aparte. |
| Ubicación | Puede desconocerse. QR fija ámbito, ubicación declarada es independiente. Validar área, base y equipo. |
| Valoración preliminar y consecuencia | Opcionales y atribuidas al notificante. La valoración formal requiere matriz activa y autoridad. |
| Adjuntos | Opcionales salvo regla local aprobada. Reserva ligada al principal y contenido acotado por tipo, bytes y hash. Vínculo original antes de recepción; después se registra ampliación. |

Identificado exige identidad declarada o verificada en la bóveda. El canal QR sólo recibe identidad declarada, y el canal autenticado puede resolver identidad OIDC y guardar esa procedencia. Confidencial admite contacto bajo la política y acceso restringido por caso. Anónimo carece de asociación de identidad. Omitir principal OIDC y metadatos de red persistentes del expediente anónimo. Una descripción o evidencia podría identificar indirectamente al autor, por lo que se aplican minimización, redacción controlada y retención. Los controles antiabuso pueden usar señales efímeras seudonimizadas fuera del expediente.

Las correcciones requieren responsable, fecha, motivo y campos permitidos. El original y sus vínculos se conservan tras la reapertura. Una revelación de identidad verifica custodio, MFA reciente, motivo y ámbito. Auditar antes de divulgar, sin valores revelados en trazas. La búsqueda, exportación ordinaria, RAG y telemetría excluyen datos de custodia. Probar redacción y revisión de narrativas y adjuntos en F06/F16. El seguimiento devuelve folio, estado y mensajes aprobados.

## Credenciales por propósito

- **QR físico.** Identificador de ubicación estable. Secreto por generación con 32 bytes aleatorios como mínimo. Usar CSPRNG y HMAC-SHA-256 por propósito con llave versionada. La rotación con versión revoca la generación anterior e invalida sus sesiones. Mostrar el secreto en emisión, conservarlo cifrado sólo durante el replay autorizado y excluirlo de consultas administrativas.
- **Intercambio QR.** Bloquear generación, comprobar vigencia y revocación, aplicar cuota y emitir sesión de hasta 15 minutos. Repetir resultado cifrado con la misma clave mientras la sesión sea válida. Una nueva emisión requiere nueva clave. Usar errores uniformes y límites por origen, tenant y credencial.
- **Sesión de captura.** Secreto separado, ámbito heredado y un reporte. Bloquear generación y sesión en ese orden. Revisar replay antes de crear filas. Si se descubre un replay tras preparar filas, revertir el intento completo y devolver el acuse original bajo autorización vigente. Conservar el acuse cifrado durante la ventana de replay y eliminarlo mediante retención controlada.
- **Seguimiento.** Secreto separado, ligado al reporte y tenant, expiración y revocación por política. Comprobar propósito antes de leer y limitar la proyección.
- **Reserva.** Principal de sesión o miembro, URL PUT breve y objeto privado. Bloquear reserva, revisar elegibilidad, verificar tamaño, tipo, clave y checksum. Sólo el scanner modifica estado del archivo. Expirar reservas inconclusas y limpiar objetos sin referencia.
- **Invitación.** Token corto y HMAC segregado, tenant y pareja exacta OIDC esperada. Entregar por canal controlado, fuera de lecturas administrativas. Bloquear pertenencia y luego invitación. Consumo o rechazo atómicos. Reemitir revoca la pendiente, conserva el destinatario y emite nuevo digest. Replay sólo por mismo principal, acción y clave cuando el estado de pertenencia permite devolver el resultado anterior. Las nuevas aceptaciones vencidas se rechazan.

Excluir secretos de logs, errores, URLs persistentes, exports y servicios externos. Si el enlace físico transporta un secreto, sacarlo del historial y excluirlo de referrers sobre TLS. Evitar caché de respuestas de custodia y secretos.

## Límites transaccionales

| Comando | Orden y evidencia |
|---|---|
| Recepción | Resolver principal y política. Bloquear sesión o deduplicación. Revisar reservas, guardar borrador, adjuntos e identidad procedente. Sellar, consumir y registrar acuse, bitácora y outbox en la misma unidad. |
| Invitación | Validar OIDC aun con pertenencia invitada. Bloquear pertenencia e invitación. Revisar vigencia después de tomar locks. Consumir y activar juntos. Cada grant requiere permiso concedible y ámbito; la pertenencia anterior no concede acceso. |
| Riesgo | Bloquear evaluación, matriz, política y autoridad en orden estable. Revisar rol, ámbito y suplencia. Cubrir dependencias mutables con bloqueo o SERIALIZABLE y replay. Insertar decisión, sellar evaluación y registrar bitácora y outbox de forma atómica. Reevaluar con nuevo ID y antecedente de la misma consecuencia. |
| CAPA | Resolver autorización, independencia y evidencia limpia. Bloquear expediente, acciones y verificaciones en orden. Resolver todo fallo según política y acto autorizado antes de cerrar. Reabrir con nuevo registro y reevaluación cuando corresponda. |
| Documentación | Versión optimista, cadena por documento y nueva revisión para sustitución. Validar constancia, versión, tipo, autoridad, evidencia y archivo aprobado. |
| Idempotencia | Clave por tenant, principal y operación. Hash de método, ruta resuelta, recurso, precondición y cuerpo canónico. Bloquear registro, rechazar contenido distinto y persistir resultado en la misma unidad. Revalidar permiso de replay. |
| Outbox | Cambio, evento durable y auditoría en una transacción. Worker usa lease y versión de fencing, reintenta con backoff y claves estables. Consumir al menos una vez con deduplicación idempotente. Efecto fuera del sistema indeterminado exige conciliación o idempotencia del proveedor. |

El SQL de referencia verifica invariantes fundamentales y evita regresiones de estado. Permiso concedible, ACL por objeto y campo, cierre CAPA, validación oficial y atención del outbox se ejecutarán en los servicios de sus fases. Los controles se asignan en el [mapa semántico](../api/cobertura.json). La integración de históricos usa conciliación y conserva sellos.

Los borradores autenticados usan una relación de propietario efímera en custodia. La transacción de recepción retira ese vínculo antes de sellar. El worker conserva el payload del outbox y usa lease con token de fencing. Los consumidores registran un único acuse durable por consumidor y evento.
