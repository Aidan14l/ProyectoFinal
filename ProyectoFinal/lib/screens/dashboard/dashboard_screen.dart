import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../models/dashboard_model.dart';
import '../../services/dashboard_service.dart';

class DashboardScreen extends StatefulWidget {
  final Function(int) onNavigateToTab;

  const DashboardScreen({super.key, required this.onNavigateToTab});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DashboardService _dashboardService = DashboardService();
  DashboardModel? _dashboardData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final data = await _dashboardService.getDashboardSummary();
      if (!mounted) return;
      setState(() {
        _dashboardData = data;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: color.withAlpha(40),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(color: Colors.grey[600], fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Facturación'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchData,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchData,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          physics: const AlwaysScrollableScrollPhysics(),
          child: _isLoading
              ? const SizedBox(height: 300, child: Center(child: CircularProgressIndicator()))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Tarjetas de Resumen
                    _buildStatCard(
                      title: 'Total Facturado',
                      value: 'RD\$ ${_dashboardData?.totalInvoiced.toStringAsFixed(2) ?? "0.00"}',
                      icon: Icons.attach_money_rounded,
                      color: Colors.blueAccent,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            title: 'ITBIS Recaudado',
                            value: 'RD\$ ${_dashboardData?.totalItbis.toStringAsFixed(2) ?? "0.00"}',
                            icon: Icons.account_balance_wallet_outlined,
                            color: Colors.green,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildStatCard(
                            title: 'Facturas Emitidas',
                            value: '${_dashboardData?.totalCount ?? 0}',
                            icon: Icons.receipt_long_outlined,
                            color: Colors.orange,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Gráfico Real fl_chart
                    Card(
                      elevation: 3,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Ventas por Período (RD\$)',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              height: 220,
                              child: _dashboardData == null || _dashboardData!.chartData.isEmpty
                                  ? BarChart(
                                      BarChartData(
                                        barGroups: [
                                          BarChartGroupData(x: 1, barRods: [BarChartRodData(toY: 15000, color: Colors.blueAccent)]),
                                          BarChartGroupData(x: 2, barRods: [BarChartRodData(toY: 28000, color: Colors.blueAccent)]),
                                          BarChartGroupData(x: 3, barRods: [BarChartRodData(toY: 42000, color: Colors.blueAccent)]),
                                          BarChartGroupData(x: 4, barRods: [BarChartRodData(toY: 35000, color: Colors.blueAccent)]),
                                        ],
                                        titlesData: FlTitlesData(
                                          bottomTitles: AxisTitles(
                                            sideTitles: SideTitles(
                                              showTitles: true,
                                              getTitlesWidget: (val, meta) {
                                                switch (val.toInt()) {
                                                  case 1:
                                                    return const Text('Sem 1', style: TextStyle(fontSize: 11));
                                                  case 2:
                                                    return const Text('Sem 2', style: TextStyle(fontSize: 11));
                                                  case 3:
                                                    return const Text('Sem 3', style: TextStyle(fontSize: 11));
                                                  case 4:
                                                    return const Text('Sem 4', style: TextStyle(fontSize: 11));
                                                  default:
                                                    return const Text('');
                                                }
                                              },
                                            ),
                                          ),
                                          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                        ),
                                        borderData: FlBorderData(show: false),
                                      ),
                                    )
                                  : BarChart(
                                      BarChartData(
                                        barGroups: _dashboardData!.chartData.asMap().entries.map((entry) {
                                          return BarChartGroupData(
                                            x: entry.key,
                                            barRods: [
                                              BarChartRodData(
                                                toY: entry.value.amount,
                                                color: Colors.blueAccent,
                                                width: 16,
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                            ],
                                          );
                                        }).toList(),
                                        titlesData: FlTitlesData(
                                          bottomTitles: AxisTitles(
                                            sideTitles: SideTitles(
                                              showTitles: true,
                                              getTitlesWidget: (val, meta) {
                                                final idx = val.toInt();
                                                if (idx >= 0 && idx < _dashboardData!.chartData.length) {
                                                  return Text(_dashboardData!.chartData[idx].label,
                                                      style: const TextStyle(fontSize: 10));
                                                }
                                                return const Text('');
                                              },
                                            ),
                                          ),
                                          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                        ),
                                        borderData: FlBorderData(show: false),
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Accesos Rápidos
                    const Text('Acciones Rápidas', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => widget.onNavigateToTab(1), // Tab Emitir Factura
                            icon: const Icon(Icons.add_task_rounded),
                            label: const Text('Emitir e-CF'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => widget.onNavigateToTab(3), // Tab Clientes
                            icon: const Icon(Icons.person_add_alt_1_rounded),
                            label: const Text('Clientes'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
