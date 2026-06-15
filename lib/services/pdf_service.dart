import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../models.dart';

class PdfService {
  static final _fmt = NumberFormat('#,##0', 'es_CO');
  static final _dateFmt = DateFormat('dd/MM/yyyy HH:mm', 'es_CO');
  static final _shortDate = DateFormat('dd/MM/yyyy', 'es_CO');

  // ─── Header reusable ─────────────────────────────────────
  static pw.Widget _header(String title, String subtitle) {
    return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text('🐄 Ganadería App',
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColors.green900)),
          pw.Text(title,
              style: const pw.TextStyle(fontSize: 14, color: PdfColors.grey700)),
        ]),
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
          pw.Text('Generado:', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
          pw.Text(_dateFmt.format(DateTime.now()), style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800)),
        ]),
      ]),
      pw.SizedBox(height: 4),
      pw.Text(subtitle, style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey600)),
      pw.Divider(color: PdfColors.green800, thickness: 1.5),
    ]);
  }

  static pw.Widget _footer() => pw.Container(
    alignment: pw.Alignment.center,
    padding: const pw.EdgeInsets.only(top: 8),
    decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300, width: 0.5))),
    child: pw.Text('Sistema de Administración Ganadera — Todos los derechos reservados',
        style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500)),
  );

  static pw.Widget _kpiBox(String label, String value, {PdfColor? color}) =>
      pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 8),
        padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: color ?? PdfColors.green800, width: 0.8),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
          color: PdfColors.grey50,
        ),
        child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
          pw.Text(value, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: color ?? PdfColors.green800)),
        ]),
      );

  // ─── Animal report ────────────────────────────────────────
  static Future<void> generateAnimalReport(List<Animal> animals) async {
    final activos  = animals.where((a) => a.status == AnimalStatus.activo).length;
    final hembras  = animals.where((a) => a.sex == 'hembra').length;
    final machos   = animals.where((a) => a.sex == 'macho').length;
    final avgPeso  = animals.isEmpty ? 0.0 : animals.fold(0.0, (s, a) => s + a.weight) / animals.length;

    final pdf = pw.Document();
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      header: (ctx) => pw.Column(children: [
        _header('Inventario Ganadero', 'Listado completo de animales registrados en el sistema'),
        pw.SizedBox(height: 12),
        pw.Row(children: [
          pw.Expanded(child: _kpiBox('Total animales', '${animals.length}')),
          pw.SizedBox(width: 8),
          pw.Expanded(child: _kpiBox('Activos', '$activos')),
          pw.SizedBox(width: 8),
          pw.Expanded(child: _kpiBox('Hembras / Machos', '$hembras / $machos')),
          pw.SizedBox(width: 8),
          pw.Expanded(child: _kpiBox('Peso prom.', '${avgPeso.toStringAsFixed(0)} kg')),
        ]),
        pw.SizedBox(height: 12),
      ]),
      footer: (ctx) => pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        _footer(),
        pw.Text('Pág. ${ctx.pageNumber} / ${ctx.pagesCount}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500)),
      ]),
      build: (ctx) => [
        pw.TableHelper.fromTextArray(
          headers: ['Nombre', 'Arete', 'Tipo', 'Raza', 'Sexo', 'Edad', 'Peso (kg)', 'Potrero', 'Estado'],
          data: animals.map((a) => [
            a.name, a.tagNumber, a.typeLabel, a.breed,
            a.sex == 'hembra' ? 'Hembra' : 'Macho',
            a.ageLabel, a.weight.toStringAsFixed(0),
            a.potrero ?? '—', a.statusLabel,
          ]).toList(),
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 9),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.green800),
          cellAlignment: pw.Alignment.centerLeft,
          cellStyle: const pw.TextStyle(fontSize: 9),
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey50),
        ),
      ],
    ));
    await Printing.layoutPdf(onLayout: (_) => pdf.save(), name: 'inventario_ganadero.pdf');
  }

  // ─── Milk production report ───────────────────────────────
  static Future<void> generateProductionReport(List<MilkRecord> records, double totalLiters) async {
    final pdf = pw.Document();
    final avgPerRecord = records.isEmpty ? 0.0 : totalLiters / records.length;
    final maxRecord = records.isEmpty ? 0.0 : records.map((r) => r.totalLiters).reduce((a, b) => a > b ? a : b);

    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (ctx) => [
        _header('Reporte de Producción Lechera', 'Registros de ordeño — mes en curso'),
        pw.SizedBox(height: 12),
        pw.Row(children: [
          pw.Expanded(child: _kpiBox('Total litros', '${totalLiters.toStringAsFixed(1)} L')),
          pw.SizedBox(width: 8),
          pw.Expanded(child: _kpiBox('Registros', '${records.length}')),
          pw.SizedBox(width: 8),
          pw.Expanded(child: _kpiBox('Promedio', '${avgPerRecord.toStringAsFixed(1)} L')),
          pw.SizedBox(width: 8),
          pw.Expanded(child: _kpiBox('Máximo día', '${maxRecord.toStringAsFixed(1)} L')),
        ]),
        pw.SizedBox(height: 16),
        pw.TableHelper.fromTextArray(
          headers: ['Fecha', 'Animal ID', 'AM (L)', 'PM (L)', 'Total (L)', 'Notas'],
          data: records.map((r) => [
            _shortDate.format(r.date),
            r.animalId.length > 8 ? r.animalId.substring(0, 8) : r.animalId,
            r.milkLitersAM.toStringAsFixed(1),
            r.milkLitersPM.toStringAsFixed(1),
            r.totalLiters.toStringAsFixed(1),
            r.notes ?? '',
          ]).toList(),
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 9),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.cyan900),
          cellStyle: const pw.TextStyle(fontSize: 9),
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey50),
        ),
        pw.SizedBox(height: 24),
        _footer(),
      ],
    ));
    await Printing.layoutPdf(onLayout: (_) => pdf.save(), name: 'produccion_leche.pdf');
  }

  // ─── Finance report ───────────────────────────────────────
  static Future<void> generateFinanceReport(double ingresos, double gastos, double balance) async {
    final pdf = pw.Document();
    final margen = ingresos > 0 ? (balance / ingresos * 100) : 0.0;

    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (ctx) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        _header('Reporte Financiero', 'Resumen de ingresos y gastos del período'),
        pw.SizedBox(height: 20),
        _kpiBox('Total Ingresos', '\$${_fmt.format(ingresos)}', color: PdfColors.green800),
        _kpiBox('Total Gastos', '\$${_fmt.format(gastos)}', color: PdfColors.red800),
        _kpiBox('Balance Neto', '\$${_fmt.format(balance)}', color: balance >= 0 ? PdfColors.green900 : PdfColors.red900),
        _kpiBox('Margen de rentabilidad', '${margen.toStringAsFixed(1)}%',
            color: margen >= 0 ? PdfColors.green800 : PdfColors.red800),
        pw.SizedBox(height: 24),
        pw.Container(
          padding: const pw.EdgeInsets.all(14),
          decoration: pw.BoxDecoration(color: PdfColors.grey100, borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6))),
          child: pw.Text(
            balance >= 0
                ? 'La finca presenta un balance positivo para el período. Se recomienda reinvertir el excedente en mejoras productivas.'
                : 'La finca presenta un balance negativo para el período. Revisar categorías de mayor gasto para optimizar costos.',
            style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey800),
          ),
        ),
        pw.Spacer(),
        _footer(),
      ]),
    ));
    await Printing.layoutPdf(onLayout: (_) => pdf.save(), name: 'reporte_financiero.pdf');
  }
}
