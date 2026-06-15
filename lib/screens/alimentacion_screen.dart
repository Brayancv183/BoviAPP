import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import '../services/all_services.dart';

// ═══════════════════════════════════════════════════════════════
// ALIMENTACIÓN
// ═══════════════════════════════════════════════════════════════
class AlimentacionScreen extends StatefulWidget {
  final AppUser user;
  const AlimentacionScreen({super.key, required this.user});
  @override State<AlimentacionScreen> createState() => _AlimentacionScreenState();
}

class _AlimentacionScreenState extends State<AlimentacionScreen> with SingleTickerProviderStateMixin {
  final _svc      = AlimentacionService();
  final _insSvc   = InsumoService();
  final _animSvc  = AnimalService();
  late TabController _tabs;
  double _costoMes = 0;
  List<Map<String, dynamic>> _breakdown = [];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _loadStats();
  }
  @override void dispose() { _tabs.dispose(); super.dispose(); }

  Future<void> _loadStats() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final r = await Future.wait([
      _svc.totalCostPeriod(start, now),
      _svc.feedTypeBreakdown(start, now),
    ]);
    if (mounted) setState(() {
      _costoMes  = r[0] as double;
      _breakdown = r[1] as List<Map<String, dynamic>>;
    });
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0', 'es_CO');
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: Column(children: [
        // Cost card + breakdown
        GCard(padding: const EdgeInsets.all(14), child: Column(children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Costo alimentación — mes actual', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
              const SizedBox(height: 4),
              Text('\$${fmt.format(_costoMes)}', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
            ])),
            Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: AppTheme.amber.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.grass_rounded, color: AppTheme.amber, size: 22)),
          ]),
          if (_breakdown.isNotEmpty) ...[
            const GDivider(),
            ..._breakdown.take(3).map((b) {
              final pct = _costoMes > 0 ? (b['cost'] as double) / _costoMes : 0.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Column(children: [
                  Row(children: [
                    Text(b['type'] as String, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                    const Spacer(),
                    Text('\$${fmt.format(b['cost'])}', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    Text('${(pct * 100).toStringAsFixed(0)}%', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                  ]),
                  const SizedBox(height: 4),
                  ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(
                    value: pct, minHeight: 4, backgroundColor: AppTheme.border,
                    valueColor: AlwaysStoppedAnimation(AppTheme.amber),
                  )),
                ]),
              );
            }),
          ],
        ])),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TabBar(
            controller: _tabs,
            labelColor: AppTheme.primary, unselectedLabelColor: AppTheme.textMuted,
            indicatorColor: AppTheme.primary, indicatorSize: TabBarIndicatorSize.label,
            labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            tabs: const [Tab(text: 'Registros'), Tab(text: 'Inventario')],
          )),
          const SizedBox(width: 10),
          if (widget.user.canEdit) PrimaryButton(
            label: 'Nuevo', icon: Icons.add_rounded, small: true,
            onTap: () => _tabs.index == 0 ? _showFeedForm(context) : _showInsumoForm(context),
            color: _tabs.index == 0 ? AppTheme.amber : AppTheme.primary,
          ),
        ]),
        const SizedBox(height: 4),
      ])),
      Expanded(child: TabBarView(controller: _tabs, children: [
        _feedList(),
        _insumoList(),
      ])),
    ]);
  }

  // ── Feed records list ────────────────────────────────────────
  Widget _feedList() => StreamBuilder<List<FeedingRecord>>(
    stream: _svc.getAll(),
    builder: (ctx, snap) {
      if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: AppTheme.primary, strokeWidth: 2));
      final records = snap.data!;
      if (records.isEmpty) return _empty('Sin registros de alimentación', 'Registra el primer suministro');
      return ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
        itemCount: records.length,
        itemBuilder: (ctx, i) => _feedCard(ctx, records[i]),
      );
    },
  );

  Widget _feedCard(BuildContext ctx, FeedingRecord r) {
    final fmt = NumberFormat('#,##0', 'es_CO');
    return GCard(
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        Container(width: 44, height: 44, decoration: BoxDecoration(color: AppTheme.amber.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.grass_rounded, color: AppTheme.amber, size: 20)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(r.feedType, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 3),
          Wrap(spacing: 10, children: [
            Text('${r.quantityKg.toStringAsFixed(1)} kg', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
            Text('\$${fmt.format(r.totalCost)}', style: const TextStyle(color: AppTheme.green, fontSize: 12, fontWeight: FontWeight.w600)),
            Text('\$${fmt.format(r.costPerKg)}/kg', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
          ]),
          Text(DateFormat('dd MMM yyyy', 'es').format(r.date), style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
        ])),
        if (widget.user.canEdit) GestureDetector(
          onTap: () async { await _svc.delete(r.id); _loadStats(); },
          child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.delete_outlined, color: AppTheme.red, size: 18)),
        ),
      ]),
    );
  }

  // ── Insumos list ─────────────────────────────────────────────
  Widget _insumoList() => StreamBuilder<List<Insumo>>(
    stream: _insSvc.getAll(),
    builder: (ctx, snap) {
      if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: AppTheme.primary, strokeWidth: 2));
      final insumos = snap.data!;
      if (insumos.isEmpty) return _empty('Sin insumos registrados', 'Agrega medicamentos, alimentos y herramientas');
      final lowStock = insumos.where((i) => i.isLowStock).length;
      return Column(children: [
        if (lowStock > 0)
          Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppTheme.red.withOpacity(0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.red.withOpacity(0.25))),
            child: Row(children: [
              const Icon(Icons.warning_rounded, color: AppTheme.red, size: 18),
              const SizedBox(width: 10),
              Text('$lowStock insumo${lowStock > 1 ? 's' : ''} con stock bajo o agotado',
                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w500)),
            ]),
          )),
        Expanded(child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
          itemCount: insumos.length,
          itemBuilder: (ctx, i) => _insumoCard(ctx, insumos[i]),
        )),
      ]);
    },
  );

  Widget _insumoCard(BuildContext ctx, Insumo ins) {
    final fmt = NumberFormat('#,##0', 'es_CO');
    final catColor = switch(ins.category) {
      InsumoCategory.medicamento => AppTheme.red,
      InsumoCategory.alimento    => AppTheme.green,
      InsumoCategory.herramienta => AppTheme.cyan,
      InsumoCategory.otro        => AppTheme.textSecondary,
    };
    final catIcon = switch(ins.category) {
      InsumoCategory.medicamento => Icons.medication_rounded,
      InsumoCategory.alimento    => AppTheme.amber == AppTheme.amber ? Icons.grass_rounded : Icons.grass_rounded,
      InsumoCategory.herramienta => Icons.handyman_rounded,
      InsumoCategory.otro        => Icons.inventory_2_rounded,
    };

    return GCard(
      padding: const EdgeInsets.all(14),
      border: Border.all(color: ins.isLowStock ? AppTheme.red.withOpacity(0.4) : AppTheme.border, width: ins.isLowStock ? 1.2 : 0.8),
      child: Row(children: [
        Container(width: 44, height: 44, decoration: BoxDecoration(color: catColor.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(catIcon, color: catColor, size: 20)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(ins.name, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600))),
            GBadge(label: ins.categoryLabel, color: catColor, fontSize: 10),
          ]),
          const SizedBox(height: 4),
          Row(children: [
            Text('${ins.quantity.toStringAsFixed(1)} ${ins.unit}', style: TextStyle(
              color: ins.isLowStock ? AppTheme.red : AppTheme.textSecondary, fontSize: 12, fontWeight: ins.isLowStock ? FontWeight.w600 : FontWeight.normal)),
            const SizedBox(width: 8),
            Text('Mín: ${ins.minStock.toStringAsFixed(0)}', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
            const SizedBox(width: 8),
            Text('\$${fmt.format(ins.costPerUnit)}/${ins.unit}', style: const TextStyle(color: AppTheme.green, fontSize: 11, fontWeight: FontWeight.w600)),
          ]),
          if (ins.isExpiringSoon && ins.expiryDate != null)
            Text('Vence: ${DateFormat('dd/MM/yyyy').format(ins.expiryDate!)}', style: const TextStyle(color: AppTheme.amber, fontSize: 11, fontWeight: FontWeight.w500)),
        ])),
        if (widget.user.canEdit) Column(mainAxisSize: MainAxisSize.min, children: [
          // Adjust quantity
          GestureDetector(
            onTap: () => _adjustQuantity(ctx, ins),
            child: Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: AppTheme.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.edit_rounded, color: AppTheme.primary, size: 16)),
          ),
          const SizedBox(height: 4),
          GestureDetector(
            onTap: () async { await _insSvc.delete(ins.id); },
            child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.delete_outlined, color: AppTheme.red, size: 16)),
          ),
        ]),
      ]),
    );
  }

  Future<void> _adjustQuantity(BuildContext ctx, Insumo ins) async {
    final ctrl = TextEditingController();
    String op = 'add';
    await showModalBottomSheet(context: ctx, isScrollControlled: true, backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (c) => StatefulBuilder(builder: (c, setS) => Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(c).viewInsets.bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SheetHandle(),
          const SizedBox(height: 16),
          Text('Ajustar stock: ${ins.name}', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
          Text('Stock actual: ${ins.quantity.toStringAsFixed(1)} ${ins.unit}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
          const SizedBox(height: 16),
          Row(children: [
            for (final o in [('add','Agregar',AppTheme.green), ('remove','Retirar',AppTheme.red)])
              Expanded(child: GestureDetector(
                onTap: () => setS(() => op = o.$1),
                child: AnimatedContainer(duration: const Duration(milliseconds: 180),
                  margin: EdgeInsets.only(right: o.$1 == 'add' ? 8 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(color: op == o.$1 ? o.$3.withOpacity(0.15) : AppTheme.surfaceAlt,
                    borderRadius: BorderRadius.circular(10), border: Border.all(color: op == o.$1 ? o.$3 : AppTheme.border)),
                  child: Center(child: Text(o.$2, style: TextStyle(color: op == o.$1 ? o.$3 : AppTheme.textMuted, fontWeight: FontWeight.w600))),
                ),
              )),
          ]),
          const SizedBox(height: 14),
          TextField(controller: ctrl, keyboardType: TextInputType.number,
            style: const TextStyle(color: AppTheme.textPrimary),
            decoration: InputDecoration(labelText: 'Cantidad (${ins.unit})', prefixIcon: const Icon(Icons.scale_rounded, size: 18))),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: op == 'add' ? AppTheme.green : AppTheme.red),
            onPressed: () async {
              final qty = double.tryParse(ctrl.text) ?? 0;
              if (qty <= 0) return;
              await _insSvc.adjustQuantity(ins.id, op == 'add' ? qty : -qty);
              if (c.mounted) Navigator.pop(c);
            },
            child: Text(op == 'add' ? 'Agregar stock' : 'Retirar stock', style: const TextStyle(color: Colors.white)),
          )),
        ]),
      )),
    );
  }

  Widget _empty(String title, String sub) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    Icon(Icons.inventory_2_outlined, color: AppTheme.textMuted, size: 48),
    const SizedBox(height: 12),
    Text(title, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 15, fontWeight: FontWeight.w500)),
    const SizedBox(height: 4),
    Text(sub, style: const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
  ]));

  // ── Forms ────────────────────────────────────────────────────
  Future<void> _showFeedForm(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final animals = await _animSvc.getActive().first;
    if (!context.mounted) return;
    String? animalId;
    final feedCtrl = TextEditingController();
    final kgCtrl   = TextEditingController();
    final costCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    DateTime date = DateTime.now();

    // Suggest from insumos
    final insumos = await _insSvc.getAll().first;
    final feedTypes = ['Pasto de corte', 'Pasto kikuyo', 'Concentrado', 'Sal mineralizada', 'Melaza', 'Ensilaje', 'Heno', ...insumos.where((i) => i.category == InsumoCategory.alimento).map((i) => i.name)].toSet().toList();

    if (!context.mounted) return;
    await showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: SingleChildScrollView(child: Form(key: formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SheetHandle(),
          const SizedBox(height: 16),
          const Text('Registrar alimentación', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          DropdownButtonFormField<String>(value: animalId, style: const TextStyle(color: AppTheme.textPrimary),
            decoration: const InputDecoration(labelText: 'Animal (opcional — dejar vacío = general)', prefixIcon: Icon(Icons.pets_rounded, size: 18)),
            items: [const DropdownMenuItem(value: null, child: Text('General / Todo el hato')),
              ...animals.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} (${a.tagNumber})')))],
            onChanged: (v) => animalId = v),
          const SizedBox(height: 12),
          // Quick-select feed type
          const Text('Tipo de alimento', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: feedTypes.take(6).map((t) => GestureDetector(
            onTap: () => setS(() => feedCtrl.text = t),
            child: AnimatedContainer(duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: feedCtrl.text == t ? AppTheme.amber.withOpacity(0.15) : AppTheme.surfaceAlt,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: feedCtrl.text == t ? AppTheme.amber : AppTheme.border),
              ),
              child: Text(t, style: TextStyle(color: feedCtrl.text == t ? AppTheme.amber : AppTheme.textSecondary, fontSize: 12)),
            ),
          )).toList()),
          const SizedBox(height: 8),
          GField(feedCtrl, 'Tipo de alimento *', Icons.grass_rounded, required: true),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: GField(kgCtrl, 'Cantidad (kg) *', Icons.scale_rounded, required: true, keyboardType: TextInputType.number)),
            const SizedBox(width: 10),
            Expanded(child: GField(costCtrl, 'Costo por kg *', Icons.attach_money_rounded, required: true, keyboardType: TextInputType.number)),
          ]),
          const SizedBox(height: 12),
          GDatePicker(date: date, label: 'Fecha', onTap: () async {
            final d = await _pickDate(ctx, date, first: DateTime(2020));
            if (d != null) setS(() => date = d);
          }),
          const SizedBox(height: 12),
          GField(notesCtrl, 'Observaciones (opcional)', Icons.notes_rounded, maxLines: 2),
          const SizedBox(height: 24),
          SizedBox(width: double.infinity, child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.amber),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              await _svc.save(FeedingRecord(id: _id(), animalId: animalId,
                  feedType: feedCtrl.text.trim(),
                  quantityKg: double.parse(kgCtrl.text),
                  costPerKg: double.parse(costCtrl.text),
                  date: date, notes: notesCtrl.text.isEmpty ? null : notesCtrl.text));
              _loadStats();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Registrar alimentación', style: TextStyle(color: Colors.white)),
          )),
        ]))),
      )),
    );
  }

  Future<void> _showInsumoForm(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl  = TextEditingController();
    final unitCtrl  = TextEditingController(text: 'kg');
    final qtyCtrl   = TextEditingController();
    final minCtrl   = TextEditingController();
    final costCtrl  = TextEditingController();
    final notesCtrl = TextEditingController();
    var category = InsumoCategory.alimento;
    DateTime? expiry;

    await showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: SingleChildScrollView(child: Form(key: formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SheetHandle(),
          const SizedBox(height: 16),
          const Text('Nuevo insumo', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          // Category
          Row(children: InsumoCategory.values.map((c) {
            final color = switch(c){ InsumoCategory.medicamento=>AppTheme.red, InsumoCategory.alimento=>AppTheme.green, InsumoCategory.herramienta=>AppTheme.cyan, InsumoCategory.otro=>AppTheme.textSecondary };
            final sel = category == c;
            return Expanded(child: GestureDetector(
              onTap: () => setS(() => category = c),
              child: AnimatedContainer(duration: const Duration(milliseconds: 150),
                margin: EdgeInsets.only(right: c != InsumoCategory.otro ? 6 : 0),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(color: sel ? color.withOpacity(0.15) : AppTheme.surfaceAlt,
                  borderRadius: BorderRadius.circular(10), border: Border.all(color: sel ? color : AppTheme.border, width: sel ? 1.2 : 0.8)),
                child: Center(child: Text(switch(c){ InsumoCategory.medicamento=>'Medic.', InsumoCategory.alimento=>'Alim.', InsumoCategory.herramienta=>'Herram.', InsumoCategory.otro=>'Otro' },
                    style: TextStyle(color: sel ? color : AppTheme.textMuted, fontSize: 11, fontWeight: FontWeight.w600))),
              ),
            ));
          }).toList()),
          const SizedBox(height: 14),
          GField(nameCtrl, 'Nombre del insumo *', Icons.inventory_2_rounded, required: true),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: GField(unitCtrl, 'Unidad (kg, L, und…)', Icons.straighten_rounded)),
            const SizedBox(width: 10),
            Expanded(child: GField(qtyCtrl, 'Stock inicial *', Icons.scale_rounded, required: true, keyboardType: TextInputType.number)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: GField(minCtrl, 'Stock mínimo', Icons.warning_rounded, keyboardType: TextInputType.number)),
            const SizedBox(width: 10),
            Expanded(child: GField(costCtrl, 'Costo por unidad', Icons.attach_money_rounded, keyboardType: TextInputType.number)),
          ]),
          const SizedBox(height: 12),
          GDatePicker(date: expiry, label: 'Fecha de vencimiento (opcional)', onTap: () async {
            final d = await _pickDate(ctx, expiry ?? DateTime.now().add(const Duration(days: 365)),
                first: DateTime.now(), last: DateTime.now().add(const Duration(days: 3650)));
            if (d != null) setS(() => expiry = d);
          }),
          const SizedBox(height: 12),
          GField(notesCtrl, 'Notas (opcional)', Icons.notes_rounded, maxLines: 2),
          const SizedBox(height: 24),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              await _insSvc.save(Insumo(id: _id(), name: nameCtrl.text.trim(),
                  unit: unitCtrl.text.trim().isEmpty ? 'kg' : unitCtrl.text.trim(),
                  category: category,
                  quantity: double.tryParse(qtyCtrl.text) ?? 0,
                  minStock: double.tryParse(minCtrl.text) ?? 0,
                  costPerUnit: double.tryParse(costCtrl.text) ?? 0,
                  expiryDate: expiry, notes: notesCtrl.text.isEmpty ? null : notesCtrl.text));
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Insumo registrado')));
            },
            child: const Text('Guardar insumo'),
          )),
        ]))),
      )),
    );
  }
}

Future<DateTime?> _pickDate(BuildContext ctx, DateTime initial, {DateTime? first, DateTime? last}) =>
    showDatePicker(context: ctx, initialDate: initial,
      firstDate: first ?? DateTime(2000), lastDate: last ?? DateTime.now().add(const Duration(days: 730)),
      builder: (c, child) => Theme(data: Theme.of(c).copyWith(
        colorScheme: const ColorScheme.dark(primary: AppTheme.primary, surface: AppTheme.surfaceAlt)), child: child!));

String _id() => DateTime.now().millisecondsSinceEpoch.toString();
