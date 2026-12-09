import '../core/network/api_client.dart';
import '../models/dashboard_model.dart';

class DashboardService {
  final ApiClient _apiClient;

  DashboardService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  /// Obtener métricas y datos del Dashboard
  Future<DashboardModel> getDashboardSummary() async {
    final response = await _apiClient.get('/estadisticas');
    if (response is! Map || response['ok'] != true || response['resumen'] is! Map) {
      throw FormatException('Respuesta de estadísticas inválida');
    }
    return DashboardModel.fromJson(Map<String, dynamic>.from(response));
  }
}
