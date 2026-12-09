class MonthlyChartData {
  final String label;
  final double amount;

  MonthlyChartData({required this.label, required this.amount});

  factory MonthlyChartData.fromJson(Map<String, dynamic> json) {
    return MonthlyChartData(
      label: json['periodo']?.toString() ?? json['label']?.toString() ?? json['mes']?.toString() ?? '',
      amount: double.tryParse(json['amount']?.toString() ?? json['total']?.toString() ?? '0.0') ?? 0.0,
    );
  }
}

class DashboardModel {
  final double totalInvoiced;
  final double totalItbis;
  final int totalCount;
  final List<MonthlyChartData> chartData;

  DashboardModel({
    required this.totalInvoiced,
    required this.totalItbis,
    required this.totalCount,
    required this.chartData,
  });

  factory DashboardModel.fromJson(Map<String, dynamic> json) {
    final resumen = json['resumen'] is Map ? json['resumen'] as Map : json;
    List rawChart = [];
    if (json['por_mes'] is List) {
      rawChart = json['por_mes'];
    } else if (json['chartData'] is List) {
      rawChart = json['chartData'];
    } else if (json['grafico'] is List) {
      rawChart = json['grafico'];
    } else if (json['ventas_mensuales'] is List) {
      rawChart = json['ventas_mensuales'];
    }

    final parsedChart = rawChart
        .map((e) => MonthlyChartData.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    return DashboardModel(
      totalInvoiced: double.tryParse((resumen['total'] ?? resumen['totalInvoiced'])?.toString() ?? json['total_facturado']?.toString() ?? '0.0') ?? 0.0,
      totalItbis: double.tryParse((resumen['itbis'] ?? resumen['totalItbis'])?.toString() ?? json['total_itbis']?.toString() ?? '0.0') ?? 0.0,
      totalCount: int.tryParse((resumen['facturas'] ?? resumen['totalCount'])?.toString() ?? json['cantidad_facturas']?.toString() ?? '0') ?? 0,
      chartData: parsedChart,
    );
  }
}
