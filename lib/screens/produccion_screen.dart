import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import '../services/all_services.dart';

class ProduccionScreen extends StatefulWidget {
  final AppUser user;
  const ProduccionScreen({super.key, required this.user});
  @override State<ProduccionScreen> createState() => _ProduccionScreenState();
}

class _ProduccionScreenState extends State<ProduccionScreen> {
  final _svc = ProduccionService();
  final _animalSvc = AnimalService();
  double _totalHoy = 0, _totalMes = 0;
  List<Map<String,dynamic>> _dailyChart = [];
  String? _filterAnimalId;
  List<Animal> _animals = [];

  @override
  void initState() { super.initState(); _loadStats(); _loadAnimals(); }

  Future<void> _loadStats() async {
    final hoy = await _svc.totalForDate(DateTime.now());
    final days = await _svc.dailyTotals(days: 30);
    final mes = days.fold(0.0, (s, d) => s + (d['liters'] as double));
    final chart = await _svc.dailyTotals(days: 14);
    if (mounted) setState(() { _totalHoy = hoy; _totalMes = mes; _dailyChart = chart; });
  }

  Future<void> _loadAnimals() async {
    final list = await _animalSvc.getActive().first;
    if (mounted) setState(() => _animals = list.where((a) => a.sex == 'hembra').toList());
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0', 'es_CO');
    return Column(children: [
      // Stats bar
      Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Column(children: [
          Row(children: [
            Expanded(child: _statBox('Hoy', '${_totalHoy.toStringAsFixed(1)} L', AppTheme.cyan, Icons.wb_sunny_outlined)),
            const SizedBox(width: 10),
            Expanded(child: _statBox('Este mes', '${_totalMes.toStringAsFixed(0)} L', AppTheme.primary, Icons.calendar_month_outlined)),
            const SizedBox(width: 10),
            Expanded(child: _statBox('Prom/día', '${(_totalMes / 30).toStringAsFixed(1)} L', AppTheme.green, Icons.trending_up_rounded)),
          ]),
          const SizedBox(height: 12),
          // 14-day mini chart
          if (_dailyChart.isNotEmpty) GCard(padding: const EdgeInsets.all(14), child: _chart14()),
          const SizedBox(height: 12),
          // Filter + Add
          Row(children: [
            Expanded(child: _animalFilter()),
            const SizedBox(width: 10),
            if (widget.user.canEdit)
              PrimaryButton(label: 'Registrar', icon: Icons.add_rounded, onTap: () => _showForm(context), small: true),
          ]),
          const SizedBox(height: 4),
        ]),
      ),
      Expanded(child: StreamBuilder<List<MilkRecord>>(
        stream: _filterAnimalId != null ? _svc.byAnimal(_filterAnimalId!) : _svc.getAll(),
        builder: (ctx, snap) {
          if (snap.hasError) return _error('${snap.error}');
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: AppTheme.primary, strokeWidth: 2));
          final records = snap.data!;
          if (records.isEmpty) return _empty('Sin registros de ordeño', 'Registra el primer ordeño del día');
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
            itemCount: records.length,
            itemBuilder: (ctx, i) => _recordCard(ctx, records[i]),
          );
        },
      )),
    ]);
  }

  Widget _animalFilter() => GestureDetector(
    onTap: () async {
      final all = [null, ..._animals.map((a) => a.id)];
      final labels = ['Todos los animales', ..._animals.map((a) => '${a.name} (${a.tagNumber})')];
      final idx = await showModalBottomSheet<int>(context: context,
        backgroundColor: AppTheme.surface,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (ctx) => ListView.builder(
          shrinkWrap: true,
          itemCount: labels.length,
          itemBuilder: (ctx, i) => ListTile(
            title: Text(labels[i], style: TextStyle(color: i == 0 && _filterAnimalId == null ? AppTheme.primary : AppTheme.textPrimary)),
            trailing: (i == 0 ? _filterAnimalId == null : _filterAnimalId == all[i]) ? Icon(Icons.check_circle_rounded, color: AppTheme.primary, size: 18) : null,
            onTap: () => Navigator.pop(ctx, i),
          ),
        ),
      );
      if (idx != null) setState(() => _filterAnimalId = all[idx]);
    },
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: AppTheme.surfaceAlt, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.border)),
      child: Row(children: [
        Icon(Icons.filter_list_rounded, size: 16, color: _filterAnimalId != null ? AppTheme.primary : AppTheme.textMuted),
        const SizedBox(width: 8),
        Expanded(child: Text(
          _filterAnimalId != null ? (_animals.firstWhere((a) => a.id == _filterAnimalId, orElse: () => _animals.first).name) : 'Todos los animales',
          style: TextStyle(color: _filterAnimalId != null ? AppTheme.primary : AppTheme.textSecondary, fontSize: 13),
        )),
        const Icon(Icons.chevron_right_rounded, size: 16, color: AppTheme.textMuted),
      ]),
    ),
  );

  Widget _chart14() {
    final maxVal = _dailyChart.fold(0.0, (m, d) => (d['liters'] as double) > m ? d['liters'] as double : m);
    final safeMax = maxVal == 0 ? 1.0 : maxVal;
    return Column(children: [
      Row(children: [
        const Text('Producción 14 días', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.w500)),
        const Spacer(),
        Text('Máx: ${maxVal.toStringAsFixed(0)} L', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
      ]),
      const SizedBox(height: 12),
      SizedBox(height: 60, child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: _dailyChart.map((d) {
          final liters = d['liters'] as double;
          final h = (52 * liters / safeMax).clamp(2.0, 52.0);
          final date = d['date'] as DateTime;
          final isToday = DateFormat('yyyyMMdd').format(date) == DateFormat('yyyyMMdd').format(DateTime.now());
          return Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
            Expanded(child: Align(alignment: Alignment.bottomCenter,
              child: Container(width: double.infinity, margin: const EdgeInsets.symmetric(horizontal: 1.5), height: h,
                decoration: BoxDecoration(color: isToday ? AppTheme.primary : AppTheme.cyan.withOpacity(0.35), borderRadius: const BorderRadius.vertical(top: Radius.circular(3)))),
            )),
            const SizedBox(height: 4),
            if (_dailyChart.indexOf(d) % 2 == 0)
              Text(DateFormat('dd').format(date), style: const TextStyle(color: AppTheme.textMuted, fontSize: 8))
            else
              const SizedBox(height: 10),
          ]));
        }).toList(),
      )),
    ]);
  }

  Widget _statBox(String label, String value, Color color, IconData icon) => GCard(
    padding: const EdgeInsets.all(12),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: color, size: 16),
      const SizedBox(height: 8),
      Text(value, style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w700)),
      Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 10)),
    ]),
  );

  Widget _recordCard(BuildContext ctx, MilkRecord r) {
    final animal = _animals.where((a) => a.id == r.animalId).firstOrNull;
    final fmt = NumberFormat('#,##0', 'es_CO');
    return GCard(
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        // Animal photo or initial
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(width: 44, height: 44,
            child: animal?.photoUrl != null
                ? Image.network(animal!.photoUrl!, fit: BoxFit.cover)
                : Container(color: AppTheme.cyan.withOpacity(0.15),
                    child: Center(child: Icon(Icons.pets_rounded, color: AppTheme.cyan, size: 20)))),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('${r.totalLiters.toStringAsFixed(1)} L', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(width: 8),
            GBadge(label: 'AM: ${r.milkLitersAM.toStringAsFixed(1)}', color: AppTheme.amber, fontSize: 10),
            const SizedBox(width: 4),
            GBadge(label: 'PM: ${r.milkLitersPM.toStringAsFixed(1)}', color: AppTheme.indigo, fontSize: 10),
          ]),
          const SizedBox(height: 4),
          Row(children: [
            Text(animal != null ? '${animal.name} · ${animal.tagNumber}' : 'Animal no encontrado',
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
            if (r.pricePerLiter > 0) ...[
              const SizedBox(width: 8),
              Text('\$${fmt.format(r.revenue)}', style: const TextStyle(color: AppTheme.green, fontSize: 11, fontWeight: FontWeight.w600)),
            ],
          ]),
          Text(DateFormat('dd MMM yyyy', 'es').format(r.date), style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
        ])),
        if (widget.user.canEdit)
          IconButton(icon: const Icon(Icons.delete_rounded, color: AppTheme.red, size: 18),
              onPressed: () => _confirmDelete(ctx, r.id)),
      ]),
    );
  }

  Future<void> _confirmDelete(BuildContext ctx, String id) async {
    final ok = await showDialog<bool>(context: ctx, builder: (c) => AlertDialog(
      title: const Text('Eliminar registro'),
      content: const Text('¿Confirmar eliminación de este ordeño?'),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AppTheme.red), onPressed: () => Navigator.pop(c, true), child: const Text('Eliminar'))],
    ));
    if (ok == true) { await _svc.delete(id); _loadStats(); }
  }

  Future<void> _showForm(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    String? animalId;
    final amCtrl = TextEditingController();
    final pmCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    DateTime date = DateTime.now();

    if (_animals.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Primero registra animales hembras activas')));
      return;
    }
    await showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: SingleChildScrollView(child: Form(key: formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SheetHandle(),
          const SizedBox(height: 16),
          const Text('Registrar ordeño', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          DropdownButtonFormField<String>(value: animalId,
            style: const TextStyle(color: AppTheme.textPrimary),
            decoration: const InputDecoration(labelText: 'Animal *', prefixIcon: Icon(Icons.pets_rounded, size: 18)),
            items: _animals.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} (${a.tagNumber})'))).toList(),
            onChanged: (v) => animalId = v,
            validator: (v) => v == null ? 'Selecciona un animal' : null),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: GField(amCtrl, 'Litros AM', Icons.wb_sunny_outlined, keyboardType: TextInputType.number)),
            const SizedBox(width: 12),
            Expanded(child: GField(pmCtrl, 'Litros PM', Icons.nightlight_outlined, keyboardType: TextInputType.number)),
          ]),
          const SizedBox(height: 12),
          GField(priceCtrl, 'Precio por litro (COP)', Icons.attach_money_rounded, keyboardType: TextInputType.number),
          const SizedBox(height: 12),
          GDatePicker(date: date, label: 'Fecha de ordeño', onTap: () async {
            final d = await _pickDate(ctx, date, first: DateTime(2020));
            if (d != null) setS(() => date = d);
          }),
          const SizedBox(height: 12),
          GField(notesCtrl, 'Observaciones (opcional)', Icons.notes_rounded, maxLines: 2),
          const SizedBox(height: 24),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final am = double.tryParse(amCtrl.text) ?? 0;
              final pm = double.tryParse(pmCtrl.text) ?? 0;
              if (am + pm <= 0) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ingresa al menos un valor de litros'))); return; }
              await _svc.save(MilkRecord(id: _id(), animalId: animalId!, date: date,
                  milkLitersAM: am, milkLitersPM: pm, pricePerLiter: double.tryParse(priceCtrl.text) ?? 0,
                  notes: notesCtrl.text.isEmpty ? null : notesCtrl.text));
              _loadStats();
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ordeño registrado correctamente')));
            },
            child: const Text('Registrar ordeño'),
          )),
        ]))),
      )),
    );
  }

  Widget _empty(String title, String sub) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    Icon(Icons.water_drop_outlined, color: AppTheme.textMuted, size: 48),
    const SizedBox(height: 12),
    Text(title, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 15, fontWeight: FontWeight.w500)),
    const SizedBox(height: 4),
    Text(sub, style: const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
  ]));

  Widget _error(String msg) => Center(child: Text('Error: $msg', style: const TextStyle(color: AppTheme.red)));
}

Future<DateTime?> _pickDate(BuildContext ctx, DateTime initial, {DateTime? first, DateTime? last}) =>
    showDatePicker(context: ctx, initialDate: initial,
      firstDate: first ?? DateTime(2000), lastDate: last ?? DateTime.now().add(const Duration(days: 730)),
      builder: (c, child) => Theme(data: Theme.of(c).copyWith(
        colorScheme: const ColorScheme.dark(primary: AppTheme.primary, surface: AppTheme.surfaceAlt),
      ), child: child!));

String _id() => DateTime.now().millisecondsSinceEpoch.toString();
