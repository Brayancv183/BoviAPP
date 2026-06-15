import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import '../services/all_services.dart';

class ReportesScreen extends StatefulWidget {
  final AppUser user;
  const ReportesScreen({super.key, required this.user});
  @override State<ReportesScreen> createState() => _ReportesScreenState();
}

class _ReportesScreenState extends State<ReportesScreen> {
  bool _generating = false;
  String _generatingLabel = '';

  final _animSvc  = AnimalService();
  final _prodSvc  = ProduccionService();
  final _finSvc   = FinanzaService();
  final _sanSvc   = SanidadService();
  final _insSvc   = InsumoService();
  final _repSvc   = ReproduccionService();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 60),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Reportes y exportación', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
        const SizedBox(height: 4),
        const Text('Genera reportes en PDF para compartir, archivar o presentar al ICA', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
        const SizedBox(height: 24),

        if (_generating) ...[
          GCard(padding: const EdgeInsets.all(24), child: Column(children: [
            const CircularProgressIndicator(color: AppTheme.primary, strokeWidth: 2),
            const SizedBox(height: 16),
            Text('Generando: $_generatingLabel', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
          ])),
          const SizedBox(height: 16),
        ],

        _sectionTitle('Inventario'),
        _reportCard('Inventario ganadero completo', 'Lista con raza, edad, peso, categoría, potrero y estado de todos los animales', Icons.pets_rounded, AppTheme.green, _reportAnimales),
        _reportCard('Animales en producción', 'Solo vacas activas en ordeño con promedio de litros y categoría', Icons.water_drop_rounded, AppTheme.cyan, _reportProduccion),
        const SizedBox(height: 8),

        _sectionTitle('Sanidad'),
        _reportCard('Historial sanitario', 'Vacunas, enfermedades y tratamientos registrados con costos', Icons.medical_services_rounded, AppTheme.red, _reportSanidad),
        _reportCard('Vacunas próximas (14 días)', 'Alerta de animales con vacuna vencida o próxima a vencer', Icons.vaccines_rounded, AppTheme.amber, _reportVacunas),
        const SizedBox(height: 8),

        _sectionTitle('Producción'),
        _reportCard('Producción mensual de leche', 'Litros por animal, totales diarios, promedio y comparativo AM/PM', Icons.water_drop_rounded, AppTheme.primary, _reportProduccion),
        const SizedBox(height: 8),

        _sectionTitle('Finanzas'),
        _reportCard('Estado financiero del mes', 'Ingresos, gastos, balance neto y distribución por categoría', Icons.account_balance_wallet_rounded, AppTheme.green, _reportFinanciero),
        const SizedBox(height: 8),

        _sectionTitle('Insumos y alimentación'),
        _reportCard('Inventario de insumos', 'Stock actual, alertas de bajo stock y fechas de vencimiento', Icons.inventory_2_rounded, AppTheme.orange, _reportInsumos),
        const SizedBox(height: 8),

        _sectionTitle('Reproducción'),
        _reportCard('Resumen reproductivo', 'Partos, inseminaciones, celos y próximos partos esperados', Icons.child_care_rounded, AppTheme.purple, _reportReproduccion),
        const SizedBox(height: 24),

        // Footer note
        GCard(padding: const EdgeInsets.all(14), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.info_outline_rounded, color: AppTheme.primary, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text('Los reportes se generan en formato PDF y pueden compartirse por WhatsApp, email o imprimirse directamente. Los datos reflejan la información actual de Firestore.',
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12, height: 1.5))),
        ])),
      ]),
    );
  }

  Widget _sectionTitle(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(label.toUpperCase(), style: const TextStyle(color: AppTheme.textMuted, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.2)),
  );

  Widget _reportCard(String title, String description, IconData icon, Color color, Future<void> Function() onTap) => GestureDetector(
    onTap: _generating ? null : () => _run(title, onTap),
    child: Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradient,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border, width: 0.8),
      ),
      child: Row(children: [
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 22)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 3),
          Text(description, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11, height: 1.4)),
        ])),
        const SizedBox(width: 8),
        Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
          child: Icon(Icons.picture_as_pdf_rounded, color: color, size: 18)),
      ]),
    ),
  );

  Future<void> _run(String label, Future<void> Function() task) async {
    setState(() { _generating = true; _generatingLabel = label; });
    try { await task(); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: AppTheme.red)); }
    finally { if (mounted) setState(() { _generating = false; _generatingLabel = ''; }); }
  }

  // ── PDF helpers ───────────────────────────────────────────────
  static pw.Widget _header(String title, String subtitle) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
    pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
      pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text('Ganaderia App', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColors.blueGrey900)),
        pw.Text(title, style: const pw.TextStyle(fontSize: 13, color: PdfColors.grey700)),
      ]),
      pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
        pw.Text('Generado:', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500)),
        pw.Text(DateFormat('dd/MM/yyyy HH:mm', 'es_CO').format(DateTime.now()), style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
      ]),
    ]),
    pw.SizedBox(height: 4),
    if (subtitle.isNotEmpty) pw.Text(subtitle, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
    pw.Divider(color: PdfColors.blue700, thickness: 1.5),
    pw.SizedBox(height: 8),
  ]);

  static pw.Widget _kpiRow(List<(String, String)> items) => pw.Row(children: items.map((i) =>
    pw.Expanded(child: pw.Container(
      margin: const pw.EdgeInsets.only(right: 6),
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(color: PdfColors.grey50, border: pw.Border.all(color: PdfColors.grey300, width: 0.5), borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6))),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text(i.$1, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
        pw.Text(i.$2, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
      ]),
    ))
  ).toList());

  static pw.Widget _footer() => pw.Container(
    alignment: pw.Alignment.center,
    padding: const pw.EdgeInsets.only(top: 8),
    decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300, width: 0.5))),
    child: pw.Text('Sistema de Administracion Ganadera — Ganaderia App',
        style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500)),
  );

  // ── Reports ───────────────────────────────────────────────────
  Future<void> _reportAnimales() async {
    final animals = await _animSvc.getAll().first;
    final activos  = animals.where((a) => a.status == AnimalStatus.activo).length;
    final hembras  = animals.where((a) => a.sex == 'hembra').length;
    final avgPeso  = animals.isEmpty ? 0.0 : animals.fold(0.0, (s, a) => s + a.weight) / animals.length;

    final pdf = pw.Document();
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(30),
      header: (ctx) => pw.Column(children: [
        _header('Inventario Ganadero Completo', 'Finca El Paraiso — ${DateFormat('MMMM yyyy', 'es_CO').format(DateTime.now())}'),
        _kpiRow([('Total animales', '${animals.length}'), ('Activos', '$activos'), ('Hembras', '$hembras'), ('Peso promedio', '${avgPeso.toStringAsFixed(0)} kg')]),
        pw.SizedBox(height: 10),
      ]),
      footer: (ctx) => pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        _footer(),
        pw.Text('Pag. ${ctx.pageNumber}/${ctx.pagesCount}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500)),
      ]),
      build: (ctx) => [
        pw.TableHelper.fromTextArray(
          headers: ['Nombre', 'Arete', 'Tipo', 'Raza', 'Sexo', 'Edad', 'Peso', 'Categoria', 'Potrero', 'Estado'],
          data: animals.map((a) => [a.name, a.tagNumber, a.typeLabel, a.breed,
            a.sex == 'hembra' ? 'H' : 'M', a.ageLabel, '${a.weight.toStringAsFixed(0)} kg',
            a.categoryLabel, a.potrero ?? '-', a.statusLabel]).toList(),
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 8),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.blue800),
          cellStyle: const pw.TextStyle(fontSize: 8),
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey50),
          columnWidths: {0: const pw.FlexColumnWidth(1.5), 1: const pw.FlexColumnWidth(1.2), 2: const pw.FlexColumnWidth(1), 3: const pw.FlexColumnWidth(1.3), 4: const pw.FlexColumnWidth(0.6), 5: const pw.FlexColumnWidth(0.9), 6: const pw.FlexColumnWidth(0.8), 7: const pw.FlexColumnWidth(1.5), 8: const pw.FlexColumnWidth(0.9), 9: const pw.FlexColumnWidth(0.9)},
        ),
      ],
    ));
    await Printing.layoutPdf(onLayout: (_) => pdf.save(), name: 'inventario_ganadero.pdf');
  }

  Future<void> _reportProduccion() async {
    final records = await _prodSvc.getAll().first;
    final now = DateTime.now();
    final month = records.where((r) => r.date.month == now.month && r.date.year == now.year).toList();
    final total = month.fold(0.0, (s, r) => s + r.totalLiters);
    final avg = month.isNotEmpty ? total / month.length : 0.0;
    final max = month.isEmpty ? 0.0 : month.map((r) => r.totalLiters).reduce((a, b) => a > b ? a : b);

    final pdf = pw.Document();
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.all(30),
      header: (ctx) => pw.Column(children: [
        _header('Produccion Mensual de Leche', '${DateFormat('MMMM yyyy', 'es_CO').format(now)}'),
        _kpiRow([('Total litros mes', '${total.toStringAsFixed(1)} L'), ('Registros', '${month.length}'), ('Promedio/registro', '${avg.toStringAsFixed(1)} L'), ('Maximo dia', '${max.toStringAsFixed(1)} L')]),
        pw.SizedBox(height: 10),
      ]),
      footer: (ctx) => pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [_footer(), pw.Text('Pag. ${ctx.pageNumber}/${ctx.pagesCount}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500))]),
      build: (ctx) => [
        pw.TableHelper.fromTextArray(
          headers: ['Fecha', 'Animal ID', 'Ordenho AM (L)', 'Ordenho PM (L)', 'Total (L)', 'Precio/L', 'Ingreso COP', 'Notas'],
          data: month.map((r) => [
            DateFormat('dd/MM/yyyy').format(r.date), r.animalId.substring(0, r.animalId.length > 8 ? 8 : r.animalId.length),
            r.milkLitersAM.toStringAsFixed(1), r.milkLitersPM.toStringAsFixed(1), r.totalLiters.toStringAsFixed(1),
            r.pricePerLiter > 0 ? '\$${NumberFormat('#,##0').format(r.pricePerLiter)}' : '-',
            r.pricePerLiter > 0 ? '\$${NumberFormat('#,##0').format(r.revenue)}' : '-',
            r.notes ?? '',
          ]).toList(),
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 8),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.teal800),
          cellStyle: const pw.TextStyle(fontSize: 8),
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey50),
        ),
      ],
    ));
    await Printing.layoutPdf(onLayout: (_) => pdf.save(), name: 'produccion_leche.pdf');
  }

  Future<void> _reportSanidad() async {
    final events = await _sanSvc.getAll().first;
    final vacunas = events.where((e) => e.eventType == HealthEventType.vaccine).length;
    final enfermedades = events.where((e) => e.eventType == HealthEventType.disease).length;
    final tratamientos = events.where((e) => e.eventType == HealthEventType.treatment).length;
    final costoTotal = events.fold(0.0, (s, e) => s + e.cost);
    final fmt = NumberFormat('#,##0', 'es_CO');

    final pdf = pw.Document();
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.all(30),
      header: (ctx) => pw.Column(children: [
        _header('Historial Sanitario', 'Todos los eventos registrados en el sistema'),
        _kpiRow([('Vacunas', '$vacunas'), ('Enfermedades', '$enfermedades'), ('Tratamientos', '$tratamientos'), ('Costo total', '\$${fmt.format(costoTotal)}')]),
        pw.SizedBox(height: 10),
      ]),
      footer: (ctx) => pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [_footer(), pw.Text('Pag. ${ctx.pageNumber}/${ctx.pagesCount}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500))]),
      build: (ctx) => [
        pw.TableHelper.fromTextArray(
          headers: ['Fecha', 'Tipo', 'Descripcion', 'Producto', 'Dosis', 'Veterinario', 'Costo', 'Prox. dosis'],
          data: events.map((e) => [
            DateFormat('dd/MM/yyyy').format(e.date), e.typeLabel, e.description, e.productName,
            e.dose, e.vetName, '\$${fmt.format(e.cost)}',
            e.nextDueDate != null ? DateFormat('dd/MM/yyyy').format(e.nextDueDate!) : '-',
          ]).toList(),
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 8),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.red800),
          cellStyle: const pw.TextStyle(fontSize: 8),
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey50),
        ),
      ],
    ));
    await Printing.layoutPdf(onLayout: (_) => pdf.save(), name: 'historial_sanitario.pdf');
  }

  Future<void> _reportVacunas() async {
    final upcoming = await _sanSvc.upcomingVaccines(days: 14);
    if (upcoming.isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No hay vacunas proximas en 14 dias')));
      return;
    }
    final pdf = pw.Document();
    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.all(30),
      build: (ctx) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        _header('Alerta de Vacunas Proximas', 'Animales con vacunacion pendiente en los proximos 14 dias'),
        pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(color: PdfColors.amber50, border: pw.Border.all(color: PdfColors.amber700, width: 0.8), borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4))),
          child: pw.Text('${upcoming.length} vacuna(s) pendiente(s). Gestionar con el veterinario inmediatamente.',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.amber900)),
        ),
        pw.SizedBox(height: 16),
        pw.TableHelper.fromTextArray(
          headers: ['Animal ID', 'Descripcion', 'Producto', 'Veterinario', 'Proxima dosis', 'Dias restantes'],
          data: upcoming.map((e) => [
            e.animalId.substring(0, e.animalId.length > 8 ? 8 : e.animalId.length),
            e.description, e.productName, e.vetName,
            e.nextDueDate != null ? DateFormat('dd/MM/yyyy').format(e.nextDueDate!) : '-',
            '${e.daysUntilNext} dias',
          ]).toList(),
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 9),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.amber800),
          cellStyle: const pw.TextStyle(fontSize: 9),
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
        ),
        pw.Spacer(),
        _footer(),
      ]),
    ));
    await Printing.layoutPdf(onLayout: (_) => pdf.save(), name: 'vacunas_proximas.pdf');
  }

  Future<void> _reportFinanciero() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final summary = await _finSvc.summary(start, now);
    final expBreak = await _finSvc.categoryBreakdown(start, now, TransactionType.expense);
    final incBreak = await _finSvc.categoryBreakdown(start, now, TransactionType.income);
    final fmt = NumberFormat('#,##0', 'es_CO');
    final ing = summary['ingresos'] ?? 0;
    final gas = summary['gastos']   ?? 0;
    final bal = summary['balance']  ?? 0;
    final margen = ing > 0 ? bal / ing * 100 : 0.0;

    final pdf = pw.Document();
    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.all(30),
      build: (ctx) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        _header('Estado Financiero', '${DateFormat('MMMM yyyy', 'es_CO').format(now)} — Finca El Paraiso'),
        _kpiRow([('Total Ingresos', '\$${fmt.format(ing)}'), ('Total Gastos', '\$${fmt.format(gas)}'), ('Balance Neto', '\$${fmt.format(bal)}'), ('Margen', '${margen.toStringAsFixed(1)}%')]),
        pw.SizedBox(height: 16),
        if (incBreak.isNotEmpty) ...[
          pw.Text('Desglose de Ingresos', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: ['Categoria', 'Monto COP', '% del total'],
            data: (incBreak.entries.toList()..sort((a,b) => b.value.compareTo(a.value))).map((e) => [e.key, '\$${fmt.format(e.value)}', ing > 0 ? '${(e.value/ing*100).toStringAsFixed(1)}%' : '0%']).toList(),
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 9),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.green800),
            cellStyle: const pw.TextStyle(fontSize: 9),
          ),
          pw.SizedBox(height: 12),
        ],
        if (expBreak.isNotEmpty) ...[
          pw.Text('Desglose de Gastos', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: ['Categoria', 'Monto COP', '% del total'],
            data: (expBreak.entries.toList()..sort((a,b) => b.value.compareTo(a.value)))
                .map((e) => [e.key, '\$${fmt.format(e.value)}', gas > 0 ? '${(e.value/gas*100).toStringAsFixed(1)}%' : '0%']).toList(),
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 9),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.red800),
            cellStyle: const pw.TextStyle(fontSize: 9),
          ),
          pw.SizedBox(height: 12),
        ],
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(color: bal >= 0 ? PdfColors.green50 : PdfColors.red50,
            border: pw.Border.all(color: bal >= 0 ? PdfColors.green600 : PdfColors.red600, width: 0.8),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4))),
          child: pw.Text(bal >= 0
              ? 'La finca presenta balance positivo. Considere reinvertir en mejoras productivas o expansion del hato.'
              : 'La finca presenta balance negativo. Revise categorias de mayor gasto y optimice costos operativos.',
              style: const pw.TextStyle(fontSize: 10)),
        ),
        pw.Spacer(),
        _footer(),
      ]),
    ));
    await Printing.layoutPdf(onLayout: (_) => pdf.save(), name: 'reporte_financiero.pdf');
  }

  Future<void> _reportInsumos() async {
    final insumos = await _insSvc.getAll().first;
    final lowStock = insumos.where((i) => i.isLowStock).toList();
    final expiring = insumos.where((i) => i.isExpiringSoon).toList();
    final fmt = NumberFormat('#,##0', 'es_CO');

    final pdf = pw.Document();
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.all(30),
      header: (ctx) => pw.Column(children: [
        _header('Inventario de Insumos', 'Medicamentos, alimentos y herramientas'),
        _kpiRow([('Total insumos', '${insumos.length}'), ('Stock bajo', '${lowStock.length}'), ('Por vencer', '${expiring.length}'), ('', '')]),
        pw.SizedBox(height: 10),
      ]),
      footer: (ctx) => pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [_footer(), pw.Text('Pag. ${ctx.pageNumber}/${ctx.pagesCount}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500))]),
      build: (ctx) => [
        if (lowStock.isNotEmpty) ...[
          pw.Container(padding: const pw.EdgeInsets.all(8), margin: const pw.EdgeInsets.only(bottom: 10),
            decoration: pw.BoxDecoration(color: PdfColors.red50, border: pw.Border.all(color: PdfColors.red400)),
            child: pw.Text('ALERTA: ${lowStock.length} insumo(s) con stock bajo o agotado', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.red800))),
        ],
        pw.TableHelper.fromTextArray(
          headers: ['Nombre', 'Categoria', 'Stock', 'Unidad', 'Stock Min', 'Costo/U', 'Estado', 'Vencimiento'],
          data: insumos.map((i) => [
            i.name, i.categoryLabel, i.quantity.toStringAsFixed(1), i.unit,
            i.minStock.toStringAsFixed(0), '\$${fmt.format(i.costPerUnit)}',
            i.isLowStock ? 'BAJO' : 'OK',
            i.expiryDate != null ? DateFormat('dd/MM/yyyy').format(i.expiryDate!) : '-',
          ]).toList(),
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 8),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.orange800),
          cellStyle: const pw.TextStyle(fontSize: 8),
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey50),
        ),
      ],
    ));
    await Printing.layoutPdf(onLayout: (_) => pdf.save(), name: 'inventario_insumos.pdf');
  }

  Future<void> _reportReproduccion() async {
    final events = await _repSvc.getAll().first;
    final partosProx = await _repSvc.partosProximos(days: 30);
    final resumen = await _repSvc.resumenMes();

    final pdf = pw.Document();
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.all(30),
      header: (ctx) => pw.Column(children: [
        _header('Resumen Reproductivo', '${DateFormat('MMMM yyyy', 'es_CO').format(DateTime.now())}'),
        _kpiRow([('Celos mes', '${resumen['celo'] ?? 0}'), ('Inseminaciones', '${resumen['inseminacion'] ?? 0}'), ('Partos mes', '${resumen['parto'] ?? 0}'), ('Prox. partos', '${partosProx.length}')]),
        pw.SizedBox(height: 10),
      ]),
      footer: (ctx) => pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [_footer(), pw.Text('Pag. ${ctx.pageNumber}/${ctx.pagesCount}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500))]),
      build: (ctx) => [
        if (partosProx.isNotEmpty) ...[
          pw.Text('Partos Esperados — Proximos 30 dias', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: ['Animal ID', 'Fecha inseminacion', 'Fecha parto esperada', 'Dias restantes', 'Raza padre', 'Prenez confirmada'],
            data: partosProx.map((e) => [
              e.animalId.substring(0, e.animalId.length > 8 ? 8 : e.animalId.length),
              DateFormat('dd/MM/yyyy').format(e.date),
              e.fechaParto != null ? DateFormat('dd/MM/yyyy').format(e.fechaParto!) : '-',
              e.fechaParto != null ? '${e.fechaParto!.difference(DateTime.now()).inDays}' : '-',
              e.padreRaza ?? '-',
              e.prenezConfirmada ? 'Si' : 'No',
            ]).toList(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 8),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.purple800),
            cellStyle: const pw.TextStyle(fontSize: 8),
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
            oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey50),
          ),
          pw.SizedBox(height: 16),
        ],
        pw.Text('Todos los eventos reproductivos', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 6),
        pw.TableHelper.fromTextArray(
          headers: ['Fecha', 'Tipo', 'Animal ID', 'Observaciones', 'Prenez conf.', 'Peso nacim.'],
          data: events.map((e) => [
            DateFormat('dd/MM/yyyy').format(e.date), e.typeLabel,
            e.animalId.substring(0, e.animalId.length > 8 ? 8 : e.animalId.length),
            e.observaciones ?? '-', e.prenezConfirmada ? 'Si' : 'No',
            e.pesoNacimiento > 0 ? '${e.pesoNacimiento.toStringAsFixed(1)} kg' : '-',
          ]).toList(),
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 8),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.indigo800),
          cellStyle: const pw.TextStyle(fontSize: 8),
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey50),
        ),
      ],
    ));
    await Printing.layoutPdf(onLayout: (_) => pdf.save(), name: 'reporte_reproductivo.pdf');
  }
}
