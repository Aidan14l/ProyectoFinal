import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../models/client_model.dart';
import '../invoices/emit_invoice_screen.dart' show SelectedInvoiceItem;

class ProformaPdf {
  static Future<void> printProforma({
    required BuildContext context,
    required String encfType,
    required ClientModel? client,
    required List<SelectedInvoiceItem> items,
    required double subtotal,
    required double itbis,
    required double total,
  }) async {
    final doc = pw.Document();
    final fmt = NumberFormat.currency(locale: 'es_DO', symbol: 'RD\$', decimalDigits: 2);
    final date = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context c) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('PROFORMA (No fiscal)',
                  style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),
              pw.Text('Tipo e-CF: $encfType'),
              pw.Text('Fecha: $date'),
              pw.Text('Cliente: ${client?.name ?? 'Consumidor final'}'),
              pw.Text('RNC: ${client?.rnc ?? '-'}'),
              pw.Divider(),
              pw.TableHelper.fromTextArray(
                headers: ['Producto', 'Cant.', 'Precio', 'ITBIS', 'Total'],
                data: items
                    .map((i) => [
                  i.product.name,
                  '${i.quantity}',
                  fmt.format(i.product.price),
                  fmt.format(i.itbis),
                  fmt.format(i.total),
                ])
                    .toList(),
              ),
              pw.SizedBox(height: 12),
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('Subtotal: ${fmt.format(subtotal)}'),
                    pw.Text('ITBIS: ${fmt.format(itbis)}'),
                    pw.Text('TOTAL: ${fmt.format(total)}',
                        style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => doc.save());
  }
}