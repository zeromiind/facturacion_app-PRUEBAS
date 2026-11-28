import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class KitchenTicketItem {
  const KitchenTicketItem({
    required this.quantity,
    required this.description,
  });

  final double quantity;
  final String description;
}

class KitchenTicketData {
  const KitchenTicketData({
    required this.orderLabel,
    required this.tableLabel,
    required this.issuedAt,
    required this.items,
    this.companyName = '',
    this.waiterName = '',
    this.guestCount,
    this.notes,
  });

  final String orderLabel;
  final String tableLabel;
  final DateTime issuedAt;
  final List<KitchenTicketItem> items;
  final String companyName;
  final String waiterName;
  final int? guestCount;
  final String? notes;
}

String _qty(double value) =>
    value % 1 == 0 ? value.toStringAsFixed(0) : value.toStringAsFixed(2);

int _lineCount(String text, {int charactersPerLine = 26}) =>
    math.max(1, (text.length / charactersPerLine).ceil());

PdfPageFormat kitchenTicketPageFormat(KitchenTicketData data) {
  final itemLines = data.items.fold<int>(
    0,
    (count, item) =>
        count + _lineCount('${_qty(item.quantity)} x ${item.description}') + 1,
  );
  final detailLines =
      14 +
      (data.companyName.trim().isEmpty ? 0 : 1) +
      (data.waiterName.trim().isEmpty ? 0 : 1) +
      (data.guestCount == null ? 0 : 1) +
      ((data.notes ?? '').trim().isEmpty ? 0 : 3);
  final estimatedLines = detailLines + itemLines;
  // Thermal tickets grow with content: give each estimated line enough height
  // so a single order always fits on one continuous sheet.
  return PdfPageFormat(
    80 * PdfPageFormat.mm,
    math.max(240.0, estimatedLines * 16.0 + 100),
    marginAll: 5,
  );
}

Future<pw.Font> _loadFont(String asset) async {
  final data = await rootBundle.load(asset);
  return pw.Font.ttf(data.buffer.asByteData());
}

Future<Uint8List> buildKitchenTicketPdf(KitchenTicketData data) async {
  // Embed Unicode fonts so accented Spanish characters (á, é, ñ, S/) print
  // correctly instead of falling back to Helvetica's non-Unicode encoding.
  final regular = await _loadFont('assets/fonts/arial.ttf');
  final bold = await _loadFont('assets/fonts/arialbd.ttf');

  final issuedAt = data.issuedAt;
  final date =
      '${issuedAt.day.toString().padLeft(2, '0')}/'
      '${issuedAt.month.toString().padLeft(2, '0')}/'
      '${issuedAt.year}';
  final time =
      '${issuedAt.hour.toString().padLeft(2, '0')}:'
      '${issuedAt.minute.toString().padLeft(2, '0')}';
  final table = data.tableLabel.trim().isEmpty ? '—' : data.tableLabel.trim();
  final order = data.orderLabel.trim().isEmpty ? '—' : data.orderLabel.trim();
  final notes = (data.notes ?? '').trim();

  pw.TextStyle style(double size, {bool boldText = false}) => pw.TextStyle(
    font: boldText ? bold : regular,
    fontSize: size,
  );

  pw.Widget dashedDivider() => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 4),
    child: pw.Row(
      children: [
        pw.Expanded(
          child: pw.Container(height: 0.7, color: PdfColors.grey600),
        ),
      ],
    ),
  );

  pw.Widget detailRow(String label, String value) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 1),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: style(9, boldText: true)),
        pw.Text(value, style: style(9)),
      ],
    ),
  );

  final document = pw.Document();

  document.addPage(
    pw.Page(
      pageFormat: kitchenTicketPageFormat(data),
      build: (context) => pw.Padding(
        padding: const pw.EdgeInsets.all(5),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
        // ---- Header -------------------------------------------------------
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.symmetric(vertical: 6),
          decoration: const pw.BoxDecoration(color: PdfColors.black),
          child: pw.Text(
            'C O M A N D A',
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              font: bold,
              fontSize: 15,
              color: PdfColors.white,
            ),
          ),
        ),
        if (data.companyName.trim().isNotEmpty) ...[
          pw.SizedBox(height: 4),
          pw.Text(
            data.companyName.trim().toUpperCase(),
            textAlign: pw.TextAlign.center,
            style: style(8, boldText: true),
          ),
        ],
        pw.SizedBox(height: 8),

        // ---- Order number (hero) ------------------------------------------
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.symmetric(vertical: 6),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.black, width: 1.2),
          ),
          child: pw.Column(
            children: [
              pw.Text(
                'PEDIDO',
                style: style(8, boldText: true),
              ),
              pw.SizedBox(height: 2),
              pw.Text(order, style: style(18, boldText: true)),
            ],
          ),
        ),
        pw.SizedBox(height: 8),

        // ---- Metadata -----------------------------------------------------
        detailRow('MESA', table),
        if (data.waiterName.trim().isNotEmpty)
          detailRow('MOZO', data.waiterName.trim()),
        if (data.guestCount != null)
          detailRow('COMENSALES', '${data.guestCount}'),
        detailRow('FECHA', date),
        detailRow('HORA', time),
        dashedDivider(),

        // ---- Items --------------------------------------------------------
        pw.Text(
          'PRODUCTOS',
          style: style(9, boldText: true),
        ),
        pw.SizedBox(height: 3),
        for (final item in data.items)
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 3),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Container(
                  width: 38,
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  decoration: const pw.BoxDecoration(
                    color: PdfColors.grey300,
                  ),
                  child: pw.Text(
                    '${_qty(item.quantity)}x',
                    textAlign: pw.TextAlign.center,
                    style: style(12, boldText: true),
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  child: pw.Text(
                    item.description,
                    style: style(12, boldText: true),
                  ),
                ),
              ],
            ),
          ),

        // ---- Notes --------------------------------------------------------
        if (notes.isNotEmpty) ...[
          dashedDivider(),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(6),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey700, width: 0.8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('OBSERVACIONES', style: style(9, boldText: true)),
                pw.SizedBox(height: 3),
                pw.Text(notes, style: style(10)),
              ],
            ),
          ),
        ],

        dashedDivider(),

        // ---- Footer -------------------------------------------------------
        pw.SizedBox(height: 4),
        pw.Text(
          'Preparar y servir',
          textAlign: pw.TextAlign.center,
          style: style(10, boldText: true),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          'Impreso: $date $time',
          textAlign: pw.TextAlign.center,
          style: style(8),
        ),
          ],
        ),
      ),
    ),
  );
  return document.save();
}

Future<void> printKitchenTicket(KitchenTicketData data) async {
  final bytes = await buildKitchenTicketPdf(data);
  await Printing.layoutPdf(
    name: 'Comanda_${data.orderLabel.replaceAll(RegExp(r'[^\w-]'), '_')}',
    format: kitchenTicketPageFormat(data),
    dynamicLayout: false,
    onLayout: (_) async => bytes,
  );
}
