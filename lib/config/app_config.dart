/// Configuración global del proyecto de Facturación Electrónica 
class AppConfig {
  /// Matrícula oficial del capitán/equipo.
  /// Modificar este valor si se requiere usar otra matrícula
  
  static const String captainMatricula = '20241112'; 

  /// URL Base de la API
  static const String baseUrl = 'https://factura.ia3x.com/apix';

  /// URL de documentación/mandato
  static const String mandateUrl = 'https://factura.ia3x.com/final/';

  /// Timeout por defecto para peticiones de red
  static const Duration requestTimeout = Duration(seconds: 20);
}
