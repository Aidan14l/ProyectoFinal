# Facturación Electrónica

Aplicación móvil desarrollada en Flutter para la emisión y gestión de facturas electrónicas utilizando la API proporcionada para el proyecto final de Introducción al Desarrollo de Aplicaciones Móviles del ITLA.

La aplicación permite gestionar clientes, productos y servicios, emitir comprobantes fiscales electrónicos y consultar su estado ante la Dirección General de Impuestos Internos (DGII) en el ambiente de pruebas TesteCF.

## Tecnologías utilizadas

- Flutter y Dart
- REST API
- Provider
- SharedPreferences
- Flutter Secure Storage
- Flutter Map
- Geolocator
- Mobile Scanner
- FL Chart

## Funcionalidades principales

### Autenticación y usuarios

- Registro e inicio de sesión.
- Recuperación y cambio de contraseña.
- Almacenamiento seguro del token.
- Persistencia de la sesión.
- Gestión del perfil y foto del usuario.

### Clientes y productos

- Registro, edición y eliminación de clientes.
- Consulta de RNC mediante la DGII.
- Registro, edición y eliminación de productos y servicios.
- Búsqueda de clientes y productos.
- Gestión de precios e ITBIS.

### Emisión de facturas

- Selección del tipo de comprobante electrónico.
- Selección de clientes, productos y cantidades.
- Cálculo automático del subtotal, ITBIS y total.
- Validación de los montos mediante la API.
- Obtención de la ubicación GPS del dispositivo.
- Emisión de facturas electrónicas.
- Seguimiento del estado de los comprobantes ante la DGII.

### Consulta y gestión de facturas

- Historial de facturas con búsqueda y paginación.
- Visualización del detalle de cada factura.
- Descarga y visualización de PDF.
- Compartir facturas como archivo o enlace temporal.
- Verificación de comprobantes mediante códigos QR y e-NCF.
- Mapa con la ubicación de las facturas emitidas.
- Adjuntos fotográficos.
- Emisión de notas de crédito y débito.

### Dashboard y comunidad

- Total facturado.
- Total de ITBIS.
- Cantidad de facturas emitidas.
- Gráficos y estadísticas.
- Consulta de noticias.
- Acceso a videos.
- Foro de preguntas y respuestas.

## Funcionalidades extras

| Funcionalidad | Descripción |
|---|---|
| Modo oscuro | Permite seleccionar entre tema claro, oscuro o automático. |
| Modo offline | Consulta de información previamente almacenada en caché. |
| Escaneo QR | Verificación de comprobantes utilizando la cámara. |
| Tasas de cambio | Consulta de tasas y conversión de monedas. |
| Borradores y proformas | Permite preparar facturas antes de emitirlas. |
| Productos y servicios | Clasificación de los ítems según su tipo. |
| Mi empresa | Personalización de los datos y logo del negocio. |
| Visor PDF | Visualización de comprobantes dentro de la aplicación. |
| Facturas 44 y 45 | Emisión de comprobantes especiales y gubernamentales. |
| Notas de débito | Permite realizar aumentos o correcciones sobre facturas emitidas. |
| Firma dibujada | Permite agregar firmas manuales como adjuntos. |

El modo offline permite consultar información previamente descargada. Las operaciones que requieren comunicación con la API necesitan conexión a internet.

## Tipos de comprobantes soportados

| Código | Comprobante |
|---|---|
| 31 | Crédito Fiscal Electrónico |
| 32 | Consumo Electrónico |
| 33 | Nota de Débito Electrónica |
| 34 | Nota de Crédito Electrónica |
| 44 | Regímenes Especiales Electrónico |
| 45 | Gubernamental Electrónico |

Los comprobantes de tipo 44 se procesan con una tasa de ITBIS de 0%, sin modificar los impuestos originales de los productos almacenados en el catálogo.

## Estructura del proyecto

El código está organizado en diferentes módulos, separando las pantallas, servicios, modelos y proveedores para facilitar su mantenimiento.

```text
lib/
├── core/
├── models/
├── providers/
├── screens/
├── services/
├── widgets/
└── main.dart

assets/
android/
pubspec.yaml
```

## Instalación y ejecución

### Requisitos

- Flutter SDK.
- Dart SDK.
- Android Studio o Visual Studio Code.
- Dispositivo Android o emulador.

### Clonar el repositorio

```bash
git clone https://github.com/Aidan14l/ProyectoFinal.git
cd ProyectoFinal
```

### Instalar las dependencias

```bash
flutter pub get
```

### Ejecutar la aplicación

```bash
flutter run
```

### Generar el APK

```bash
flutter build apk --release
```

El APK generado se encuentra en:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Integración con la API

La aplicación utiliza la API de facturación electrónica proporcionada para el proyecto.

- [API de facturación](https://factura.ia3x.com/apix)
- [Documentación de la API](https://factura.ia3x.com/apix/docs)
- [Mandato del proyecto](https://factura.ia3x.com/final/)

Antes del inicio de sesión, las solicitudes utilizan la matrícula del capitán en el header `Authorization`. Después del inicio de sesión, se utiliza el token obtenido desde la API, almacenado de forma segura.

También se implementó el manejo de errores de conexión, sesiones expiradas y límites de peticiones.

## Seguridad y control de peticiones

- Almacenamiento seguro del token de autenticación.
- Manejo de errores HTTP 401 y 429.
- Control de los límites de solicitudes a la API.
- Tiempo de espera ante errores de límite de peticiones.
- Validación de formularios.
- Prevención de emisiones duplicadas.
- Obtención de la ubicación real del dispositivo al emitir comprobantes.

## Integrantes

| Nombre | Matrícula |
|---|---|
| Henry Abrahan Romero Mejia | 2022-1007 |
| Aidan Samuel Sierra Pichardo | 2024-1112 |
| Solin Alexander Mordan Acosta | 2023-0209 |
| Alan Javier Garcia Rivas | 2024-0040 |
| Ashley Elizabeth Pérez Vinicio | 2021-1573 |
| Angel Junior Olaverria Castillo | 2024-1178 |

## Enlaces de entrega

- [Repositorio del proyecto](https://github.com/Aidan14l/ProyectoFinal)
- [Archivo de entrega 1](https://drive.google.com/file/d/1J0DrT7ouCmtK5zTxg8ZXzahKiU3dEDCC/view?usp=sharing)
- [Archivo de entrega 2](https://drive.google.com/file/d/1pob8-akuL2iFKWm8uYekGCHvRdgq2BWb/view?usp=sharing)

## Información académica

**Institución:** Instituto Tecnológico de las Américas (ITLA).

**Asignatura:** Introducción al Desarrollo de Aplicaciones Móviles.

**Docente:** Amadis Suarez Genao.

**Fecha de entrega:** 9 de diciembre de 2026.

## Nota

Este proyecto fue desarrollado con fines académicos. Los comprobantes fiscales electrónicos se emiten en el ambiente de pruebas TesteCF de la DGII y no corresponden al ambiente de producción.

---

Desarrollado por estudiantes de Desarrollo de Software del ITLA — 2026.
