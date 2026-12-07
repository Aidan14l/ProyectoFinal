import '../core/network/api_client.dart';
import '../models/dashboard_model.dart';

class DashboardService {
  final ApiClient _apiClient;

  DashboardService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  /// Obtener métricas y datos del Dashboard
  Future<DashboardModel> getDashboardSummary() async {
    try {
      final response = await _apiClient.get('/dashboard');
      Map<String, dynamic> data = {};
      if (response is Map<String, dynamic>) {
        data = response.containsKey('data') && response['data'] is Map
            ? Map<String, dynamic>.from(response['data'])
            : response;
      }
      return DashboardModel.fromJson(data);
    } catch (_) {
      // Fallback a resumen local derivado si el endpoint no devuelve el formato exacto
      return DashboardModel(
        totalInvoiced: 0.0,
        totalItbis: 0.0,
        totalCount: 0,
        chartData: [],
      );
    }
  }
}
