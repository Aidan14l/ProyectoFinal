class MonthlyChartData {
  final String label;
  final double amount;

  MonthlyChartData({required this.label, required this.amount});

  factory MonthlyChartData.fromJson(Map<String, dynamic> json) {
    return MonthlyChartData(
      label: json['label']?.toString() ?? json['mes']?.toString() ?? '',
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
    List rawChart = [];
    if (json['chartData'] is List) {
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
      totalInvoiced: double.tryParse(json['totalInvoiced']?.toString() ?? json['total_facturado']?.toString() ?? '0.0') ?? 0.0,
      totalItbis: double.tryParse(json['totalItbis']?.toString() ?? json['total_itbis']?.toString() ?? '0.0') ?? 0.0,
      totalCount: int.tryParse(json['totalCount']?.toString() ?? json['cantidad_facturas']?.toString() ?? '0') ?? 0,
      chartData: parsedChart,
    );
  }
}
