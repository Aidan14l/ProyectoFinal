# Funcionalidades extra

Además de los requisitos principales, la aplicación incluye:

- **Modo oscuro:** selección de tema claro, oscuro o del sistema.
- **Modo offline:** consulta de datos previamente descargados, como clientes, productos, facturas, estadísticas y borradores. Incluye búsqueda local de clientes y productos, detalles, comunidad y hasta cinco PDF descargados previamente (máximo 2 MB por PDF). Los datos guardados pueden estar desactualizados. Las operaciones de escritura, verificación fiscal y conversión actual requieren internet. Los fallos de red muestran mensajes comprensibles sin reintentar escrituras automáticamente.
- **Escaneo QR:** lectura y verificación de comprobantes mediante la cámara.
- **Tasas de cambio:** conversión de montos mediante la API.
- **Borradores y proformas:** creación, edición, consulta de PDF y emisión de facturas guardadas.
- **Productos y servicios:** clasificación de los ítems en el catálogo, borradores y facturas.
- **Mi empresa:** configuración de datos comerciales y logo para los PDF, adaptado a un lienzo horizontal de 400 × 160 px.
- **Visor PDF:** consulta de comprobantes dentro de la aplicación.
- **Tipos 44 y 45:** emisión con datos del receptor y validación previa mediante la API.
- **Notas de débito:** emisión de e-CF 33 sobre una factura existente.
- **Firma dibujada:** captura de firma y envío como adjunto de una factura.

## Validación pendiente

Las funcionalidades están incorporadas en el código, pero requieren pruebas en el dispositivo y con la API. Se deben confirmar especialmente los requisitos fiscales de los tipos 44 y 45. La caché local no está cifrada.

## Control de límites de la API

Todas las peticiones de ApiClient comparten límites locales de 120 llamadas/minuto, 20 logins/minuto y 10 emisiones/minuto o 200 por 24 horas. Incluye notas y emisión desde borradores. Ante HTTP 429 se bloquean nuevas peticiones durante Retry-After o reintentar_en (60 segundos por defecto). No se reintentan emisiones automáticamente. Los contadores son de la sesión de ejecución de la app; el servidor controla las cuotas reales entre dispositivos y reinicios.
