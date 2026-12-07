/// Configuración global del proyecto de Facturación Electrónica DGII TesteCF.
class AppConfig {
  /// Matrícula oficial del capitán/equipo.

  static const String captainMatricula = '20220001'; 

  /// URL Base de la API
  static const String baseUrl = 'https://factura.ia3x.com/apix';

  /// URL de documentación/mandato
  static const String mandateUrl = 'https://factura.ia3x.com/final/';

  /// Timeout por defecto para peticiones de red
  static const Duration requestTimeout = Duration(seconds: 20);
}
