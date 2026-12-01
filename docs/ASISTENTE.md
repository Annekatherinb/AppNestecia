# Asistente AppNestecia

El panel de ayuda usa reglas locales en lib/assistant. El texto se conserva en memoria mientras se mantiene abierto el panel. Las consultas de progreso leen las curvas y los indicadores del usuario autenticado mediante la sesión de ApiService. Las preguntas del chat nunca se envían a esos endpoints.

Para ampliar el vocabulario, añade las variantes a keywords.dart, implementa la intención en engine.dart y añade las respuestas en app_es.arb y app_en.arb. Ejecuta flutter gen-l10n y flutter test. Las curvas reflejan los resultados guardados. La interpretación clínica corresponde al tutor.

Un futuro motor remoto requeriría autorización institucional previa, evaluación de privacidad y una implementación de AssistantEngine que llame al backend propio. Las claves del proveedor permanecerían en el servidor.
