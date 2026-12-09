import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/invoice_model.dart';
import '../../services/invoice_service.dart';
import 'invoice_detail_screen.dart';
import 'invoice_map_screen.dart';
import 'qr_verify_screen.dart';

class InvoiceListScreen extends StatefulWidget {
  const InvoiceListScreen({super.key});

  @override
  State<InvoiceListScreen> createState() => _InvoiceListScreenState();
}

class _InvoiceListScreenState extends State<InvoiceListScreen> {
  final InvoiceService _invoiceService = InvoiceService();

  final TextEditingController _searchController = TextEditingController();

  final ScrollController _scrollController = ScrollController();

  Timer? _debounce;

  List<InvoiceModel> _invoices = [];

  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;

  String? _error;
  String? _paginationError;

  int _currentPage = 1;
  int _requestId = 0;

  static const int _pageSize = 15;

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(_onScroll);
    _fetchInvoices();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();

    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    if (_scrollController.position.extentAfter < 200 &&
        _paginationError == null) {
      _loadMore();
    }
  }

  /// Obtener la primera página
  Future<void> _fetchInvoices() async {
    final requestId = ++_requestId;

    setState(() {
      _isLoading = true;
      _isLoadingMore = false;
      _error = null;
      _paginationError = null;
      _currentPage = 1;
      _hasMore = true;
      _invoices = [];
    });

    try {
      final list = await _invoiceService.getInvoices(
        page: 1,
        limit: _pageSize,
        query: _searchController.text.trim(),
      );

      if (!mounted || requestId != _requestId) return;

      setState(() {
        _invoices = list;
        _hasMore = list.length >= _pageSize;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted || requestId != _requestId) return;

      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  /// Cargar la siguiente página
  Future<void> _loadMore() async {
    if (_isLoading || _isLoadingMore || !_hasMore) {
      return;
    }

    final requestId = _requestId;
    final nextPage = _currentPage + 1;

    setState(() {
      _isLoadingMore = true;
      _paginationError = null;
    });

    try {
      final list = await _invoiceService.getInvoices(
        page: nextPage,
        limit: _pageSize,
        query: _searchController.text.trim(),
      );

      if (!mounted || requestId != _requestId) return;

      final existingIds = _invoices
          .where((invoice) => invoice.id != null)
          .map((invoice) => invoice.id)
          .toSet();

      final newInvoices = list.where((invoice) {
        return invoice.id == null || existingIds.add(invoice.id);
      }).toList();

      setState(() {
        _invoices.addAll(newInvoices);
        _currentPage = nextPage;
        _hasMore = list.length >= _pageSize && newInvoices.isNotEmpty;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted || requestId != _requestId) return;

      setState(() {
        _isLoadingMore = false;
        _paginationError = e.toString();
      });
    }
  }

  /// Esperar antes de realizar una búsqueda
  void _onSearchChanged(String value) {
    _debounce?.cancel();

    // Invalidar peticiones anteriores
    _requestId++;

    setState(() {
      _isLoading = true;
      _isLoadingMore = false;
    });

    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) {
        _fetchInvoices();
      }
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    _fetchInvoices();
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase().trim()) {
      case 'aceptado':
      case 'aprobado':
        return Colors.green;

      case 'rechazado':
        return Colors.red;

      case 'en proceso':
      case 'pendiente':
      case 'procesando':
      case 'aceptado condicional':
        return Colors.orange;

      default:
        return Colors.blue;
    }
  }

  Future<void> _openInvoice(InvoiceModel invoice) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => InvoiceDetailScreen(invoice: invoice)),
    );

    if (mounted) {
      _fetchInvoices();
    }
  }

  Widget _buildInvoiceCard(InvoiceModel invoice) {
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');
    final statusColor = _getStatusColor(invoice.status);

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),

        title: Row(
          children: [
            Expanded(
              child: Text(
                invoice.encf ?? 'Tipo ${invoice.encfType}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),

            const SizedBox(width: 8),

            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: statusColor),
                ),
                child: Text(
                  invoice.status,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),

        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),

            Text('Cliente: ${invoice.clientName}'),
            Text('RNC: ${invoice.clientRnc}'),

            Text('Fecha: ${dateFormat.format(invoice.createdAt)}'),

            const SizedBox(height: 4),

            Text(
              'TOTAL: RD\$ ${invoice.total.toStringAsFixed(2)}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.blueAccent,
                fontSize: 15,
              ),
            ),
          ],
        ),

        onTap: () => _openInvoice(invoice),
      ),
    );
  }

  Widget _buildPaginationFooter() {
    if (_isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_paginationError != null) {
      return Column(
        children: [
          const Text('No se pudieron cargar más facturas.'),
          TextButton(onPressed: _loadMore, child: const Text('Reintentar')),
        ],
      );
    }

    if (_hasMore) {
      return Center(
        child: TextButton(
          onPressed: _loadMore,
          child: const Text('Cargar más facturas'),
        ),
      );
    }

    return const Padding(
      padding: EdgeInsets.all(16),
      child: Center(child: Text('No hay más facturas')),
    );
  }

  Widget _buildInvoiceList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Error: $_error', textAlign: TextAlign.center),

              const SizedBox(height: 12),

              ElevatedButton(
                onPressed: _fetchInvoices,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    if (_invoices.isEmpty) {
      return RefreshIndicator(
        onRefresh: _fetchInvoices,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 100),
            Center(
              child: Text(
                _searchController.text.isEmpty
                    ? 'No hay facturas emitidas.'
                    : 'No se encontraron facturas.',
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchInvoices,
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        itemCount: _invoices.length + 1,
        itemBuilder: (context, index) {
          if (index == _invoices.length) {
            return _buildPaginationFooter();
          }

          return _buildInvoiceCard(_invoices[index]);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Facturas (e-CF)'),

        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'Verificar por QR',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const QrVerifyScreen()),
              );
            },
          ),

          IconButton(
            icon: const Icon(Icons.map_outlined),
            tooltip: 'Ver mapa de facturas cargadas',
            onPressed: _invoices.isEmpty
                ? null
                : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            InvoiceMapScreen(invoices: List.of(_invoices)),
                      ),
                    );
                  },
          ),
        ],
      ),

      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Buscar por eNCF, Cliente o RNC...',
                prefixIcon: const Icon(Icons.search),

                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: _clearSearch,
                      )
                    : null,

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),

          Expanded(child: _buildInvoiceList()),
        ],
      ),
    );
  }
}
