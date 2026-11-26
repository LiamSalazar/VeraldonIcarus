# Dominio funcional

El [modelo canónico](modelo.txt) define identidad, módulo, columnas, relaciones y unicidad. Los registros privados se identifican por organización e ID. Los timestamps se guardan en UTC y la hora local se calcula con zona IANA. La revisión optimista aumenta con cada mutación. Las entidades con ciclo explícito usan [máquinas](estados.txt). Los registros de versiones, decisiones y eventos se conservan según reglas de retención. Los vínculos con referencias textuales son procedencia externa o punteros de proyección sin autoridad para efectuar mutaciones.

## Glosario

| Concepto | Interpretación operacional |
|---|---|
| Peligro | Condición o actividad con potencial de daño, inicialmente candidata hasta confirmar su origen. |
| Consecuencia | Resultado posible del peligro bajo un contexto explícito. |
| Evento | Hecho ocurrido con fuente y precisión temporal; un relato puede requerir corroboración. |
| Condición operacional | Contexto de tarea, ambiente, equipo, organización o tiempo. |
| Factor contribuyente | Explicación sometida a revisión; conservar hechos, declaraciones e hipótesis separados. |
| Control | Barrera con objetivo, alcance y efecto esperado. Su aplicación es verificable. |
| Acción correctiva/preventiva | Trabajo asignado para corregir o prevenir una condición, con evidencia y plazo trazable. |
| Riesgo | Resultado autorizado por consecuencia, matriz activa, celda y justificación. |
| Eficacia | Resultado contrastado contra un criterio mediante evidencia y verificación independiente. |
| Riesgo residual | Reevaluación posterior que conserva evaluación anterior y evidencia de controles. |
| Cobertura | Disponibilidad y calidad de observaciones y exposición. Cero confirmado exige cobertura. |
| Constancia | Evidencia verificable de actuación oficial asociada al expediente y versión exacta. |

## Invariantes de servicio

1. Aprobar metodología requiere alcance y manual vigentes, escalas completas, toda combinación de la matriz, regla de autoridad y constancia. El cálculo se resuelve por celda en servidor. Para aceptar, se vuelve a comprobar vigencia, alcance y delegación en la misma transacción. Una nueva revisión enlaza la anterior por consecuencia. Se preserva matriz, política, identificador de decisión y sello de tiempos.
2. Aplicar un control y ejecutar una acción genera evidencias independientes. Definir criterio y método antes de la verificación. Registrar eficaz, ineficaz o inconcluso. Un cierre exige resolver hallazgos activos, riesgo residual cuando aplique y toda falla de control según disposición autorizada. Una falla nueva reabre trabajo y preserva todas las decisiones.
3. Reportar comienza con política local, modo permitido y campos obligatorios. Tras recepción, corregir por evento. Folio público por sí solo carece de autoridad. El secreto de captura y el de seguimiento tienen propósitos distintos. El acceso a identidad protegida requiere bóveda, justificación, auditoría y MFA.
4. Mantener historial de revisiones respecto a aplicabilidad, hallazgo, reporte y expediente. Evidencia localizada, revisión interna, presentación y aprobación oficial tienen guardas diferentes. Se congelan los datos a los que refiere cada constancia.
5. Separar dato desconocido, sin observaciones y cero confirmado. Un denominador no válido impide la tasa. Un antecedente externo sólo puede sustentar una identificación local revisada. La caída de IA deja operativos reportes, riesgos, tareas, documentación y exportaciones.
6. Negar por defecto. Evaluar pertenencia, ámbito, objeto, clasificación y campo en cada solicitud. Roles acumulables, con denegación por conflicto. La suplencia requiere vigencia dentro del otorgamiento superior, aprobación independiente y revocación. Un administrador de organización no recibe derechos de aceptación, verificación ni acceso a identidad por implicación.
7. Resolver guardas, actualización optimista, bitácora y outbox en una transacción. Fallo de permiso, versión, vínculo, configuración o evidencia deja intactos los registros de negocio. La auditoría de intento denegado se registra por canal separado.

## Modelo conceptual y flujos

```mermaid
flowchart LR
  R[Reporte u observación] --> H[Identificación confirmada y peligro]
  H --> I[Investigación cuando procede]
  H --> C[Consecuencia]
  I --> C
  C --> A[Evaluación inicial y decisión]
  A --> M[Control y acción]
  M --> V[Verificación independiente]
  V --> B[Reevaluación residual]
  B --> X[Cierre autorizado]
  V -->|Ineficaz o inconclusa| M
  X -->|Evidencia nueva| H
```

| Flujo | Entrada y actor | Transiciones y salidas | Excepción y evidencia |
|---|---|---|---|
| Alta | Administrador con autorización de alta, organización y base | Borrador, activación general y puertas separadas | Sin manual puede trabajar en borradores. Auditar políticas y configuraciones. AC-21, AC-27 |
| Captura | Técnico por sesión o QR vigente, narrativa y campos locales | Borrador, recepción, folio y seguimiento | Reintentar con la misma clave. Cuarentena para archivos. Evento ReportSubmitted. AC-01–04, AC-19, AC-22–25 |
| Investigación | Investigador asignado y origen revisado | Cronología, hallazgos, conclusión versionada y aprobación | Devolver por evidencia insuficiente. Audit FindingConfirmed. AC-09, AC-26 |
| Decisión y CAPA | Evaluador, autoridad, dueño, verificador independiente | Inicial, aceptación, acciones, comprobación y residual | Sin política activa, fallo de control o conflicto bloquea avance. Eventos RiskAssessmentApproved, EffectivenessVerified y ActionReopened. AC-05–08 |
| Regulatorio y documentos | Responsable SMS y registro de revisión | Aplicabilidad, brechas, versiones, presentación y constancia | Conservar canal explícito y revisión humana. OfficialFilingEvidenceAttached. AC-15, AC-28–32, AC-37 |
| Garantía y promoción | Auditor, dirección, responsable SMS | Hallazgos, cambios, formación, simulacros y acuerdos | N/A motivado, denominador ausente visible y acuerdos con responsable. AC-12–14, AC-34 |
| Datos e inteligencia | Operador de importación, revisor y permiso de fuentes | Previsualizar, reconciliar y revisar antecedentes o sugerencias | Sin presupuesto o base autorizada, abstenerse. Mantener linaje por lote, cita y versión. AC-10–11, AC-16, AC-33, AC-35, AC-38 |

El [catálogo de invariantes](invariantes.txt) asigna mecanismo y prueba a las reglas críticas. PostgreSQL usa las aristas de [estados](estados.txt) para controlar las transiciones. El [mapa semántico](../api/cobertura.json) vincula cada transición a HTTP o a un proceso interno. Ver [integridad backend](../architecture/backend-integridad.md).
