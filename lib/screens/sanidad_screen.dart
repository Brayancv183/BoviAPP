import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import '../services/all_services.dart';

class SanidadScreen extends StatefulWidget {
  final AppUser user;
  const SanidadScreen({super.key, required this.user});
  @override State<SanidadScreen> createState() => _SanidadScreenState();
}

class _SanidadScreenState extends State<SanidadScreen> with SingleTickerProviderStateMixin {
  final _svc = SanidadService();
  final _animalSvc = AnimalService();
  late TabController _tabs;
  int _tabIdx = 0;
  List<HealthEvent> _upcoming = [];
  Map<String,int> _counts = {};
  double _costoMes = 0;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this)..addListener(() => setState(() => _tabIdx = _tabs.index));
    _loadStats();
  }
  @override void dispose() { _tabs.dispose(); super.dispose(); }

  Future<void> _loadStats() async {
    final now = DateTime.now();
    final r = await Future.wait([
      _svc.upcomingVaccines(days: 14),
      _svc.typeCounts(),
      _svc.totalCostPeriod(DateTime(now.year, now.month, 1), now),
    ]);
    if (mounted) setState(() {
      _upcoming = r[0] as List<HealthEvent>;
      _counts   = r[1] as Map<String,int>;
      _costoMes = r[2] as double;
    });
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0', 'es_CO');
    return Column(children: [
      // Stats
      Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: Column(children: [
        Row(children: [
          Expanded(child: _statBox('Vacunas', _counts['vaccine']?.toString() ?? '0', AppTheme.green, Icons.vaccines_outlined)),
          const SizedBox(width: 8),
          Expanded(child: _statBox('Enfermedades', _counts['disease']?.toString() ?? '0', AppTheme.red, Icons.sick_outlined)),
          const SizedBox(width: 8),
          Expanded(child: _statBox('Tratamientos', _counts['treatment']?.toString() ?? '0', AppTheme.amber, Icons.healing_outlined)),
          const SizedBox(width: 8),
          Expanded(child: _statBox('Costo mes', '\$${fmt.format(_costoMes)}', AppTheme.primary, Icons.monetization_on_outlined)),
        ]),
        if (_upcoming.isNotEmpty) ...[
          const SizedBox(height: 10),
          _upcomingBanner(),
        ],
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TabBar(
            controller: _tabs,
            labelColor: AppTheme.primary, unselectedLabelColor: AppTheme.textMuted,
            indicatorColor: AppTheme.primary, indicatorSize: TabBarIndicatorSize.label,
            labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            tabs: [
              Tab(child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Text('Vacunas'),
                if ((_counts['vaccine'] ?? 0) > 0) ...[const SizedBox(width: 6), _countBadge(_counts['vaccine']!, AppTheme.green)],
              ])),
              Tab(child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Text('Enfermedades'),
                if ((_counts['disease'] ?? 0) > 0) ...[const SizedBox(width: 6), _countBadge(_counts['disease']!, AppTheme.red)],
              ])),
              Tab(child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Text('Tratamientos'),
                if ((_counts['treatment'] ?? 0) > 0) ...[const SizedBox(width: 6), _countBadge(_counts['treatment']!, AppTheme.amber)],
              ])),
            ],
          )),
          const SizedBox(width: 10),
          if (widget.user.canEdit)
            PrimaryButton(label: 'Nuevo', icon: Icons.add_rounded, onTap: () => _showForm(context), small: true),
        ]),
        const SizedBox(height: 4),
      ])),
      Expanded(child: StreamBuilder<List<HealthEvent>>(
        stream: _svc.getAll(),
        builder: (ctx, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: AppTheme.primary, strokeWidth: 2));
          final typeFilter = [HealthEventType.vaccine, HealthEventType.disease, HealthEventType.treatment][_tabIdx];
          final filtered = snap.data!.where((e) => e.eventType == typeFilter).toList();
          if (filtered.isEmpty) return _empty(_tabIdx);
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
            itemCount: filtered.length,
            itemBuilder: (ctx, i) => _eventCard(ctx, filtered[i]),
          );
        },
      )),
    ]);
  }

  Widget _countBadge(int n, Color c) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(color: c.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
    child: Text('$n', style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w700)),
  );

  Widget _statBox(String label, String val, Color c, IconData icon) => GCard(
    padding: const EdgeInsets.all(10),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: c, size: 14),
      const SizedBox(height: 6),
      Text(val, style: TextStyle(color: c, fontSize: 13, fontWeight: FontWeight.w700)),
      Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 9)),
    ]),
  );

  Widget _upcomingBanner() => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: AppTheme.amber.withOpacity(0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.amber.withOpacity(0.25))),
    child: Row(children: [
      const Icon(Icons.notifications_active_rounded, color: AppTheme.amber, size: 18),
      const SizedBox(width: 10),
      Expanded(child: Text('${_upcoming.length} vacuna${_upcoming.length > 1 ? 's' : ''} vence${_upcoming.length == 1 ? '' : 'n'} en los próximos 14 días',
          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w500))),
      GBadge(label: '${_upcoming.first.daysUntilNext}d próxima', color: AppTheme.amber, fontSize: 10),
    ]),
  );

  Widget _eventCard(BuildContext ctx, HealthEvent e) {
    final color = switch(e.eventType) {
      HealthEventType.vaccine => AppTheme.green,
      HealthEventType.disease => AppTheme.red,
      HealthEventType.treatment => AppTheme.amber,
    };
    final icon = switch(e.eventType) {
      HealthEventType.vaccine => Icons.vaccines_rounded,
      HealthEventType.disease => Icons.sick_rounded,
      HealthEventType.treatment => Icons.healing_rounded,
    };
    final urgent = e.isUpcoming && e.daysUntilNext <= 7;
    final fmt = NumberFormat('#,##0', 'es_CO');

    return GCard(
      padding: const EdgeInsets.all(14),
      border: Border.all(color: urgent ? AppTheme.amber.withOpacity(0.4) : AppTheme.border, width: urgent ? 1.2 : 0.8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 17)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e.description, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            Text(e.typeLabel, style: TextStyle(color: color, fontSize: 11)),
          ])),
          if (urgent) GBadge(label: '${e.daysUntilNext}d', color: AppTheme.amber),
          if (widget.user.canEdit) ...[
            const SizedBox(width: 8),
            GestureDetector(onTap: () => _confirmDelete(ctx, e.id),
              child: const Icon(Icons.delete_outlined, color: AppTheme.red, size: 18)),
          ],
        ]),
        const GDivider(),
        Wrap(spacing: 14, runSpacing: 6, children: [
          _meta(Icons.medication_rounded, e.productName),
          _meta(Icons.colorize_rounded, 'Dosis: ${e.dose}'),
          _meta(Icons.person_rounded, e.vetName),
          _meta(Icons.attach_money_rounded, '\$${fmt.format(e.cost)}', color: AppTheme.green),
          _meta(Icons.calendar_today_rounded, DateFormat('dd/MM/yyyy').format(e.date)),
          if (e.nextDueDate != null)
            _meta(Icons.event_available_rounded, 'Prox: ${DateFormat('dd/MM/yyyy').format(e.nextDueDate!)}',
                color: urgent ? AppTheme.amber : null),
        ]),
      ]),
    );
  }

  Widget _meta(IconData icon, String text, {Color? color}) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 12, color: color ?? AppTheme.textMuted),
    const SizedBox(width: 4),
    Text(text, style: TextStyle(color: color ?? AppTheme.textSecondary, fontSize: 12)),
  ]);

  Widget _empty(int tab) {
    final labels = ['vacunas', 'enfermedades', 'tratamientos'];
    return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.health_and_safety_outlined, color: AppTheme.textMuted, size: 48),
      const SizedBox(height: 12),
      Text('Sin ${labels[tab]} registradas', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 15)),
    ]));
  }

  Future<void> _confirmDelete(BuildContext ctx, String id) async {
    final ok = await showDialog<bool>(context: ctx, builder: (c) => AlertDialog(
      title: const Text('Eliminar evento'),
      content: const Text('Esta acción no puede deshacerse.'),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AppTheme.red), onPressed: () => Navigator.pop(c, true), child: const Text('Eliminar'))],
    ));
    if (ok == true) { await _svc.delete(id); _loadStats(); }
  }

  Future<void> _showForm(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final animals = await _animalSvc.getActive().first;
    if (animals.isEmpty) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Primero registra animales'))); return; }
    if (!context.mounted) return;

    String? animalId;
    var type = HealthEventType.vaccine;
    final descCtrl = TextEditingController();
    final prodCtrl = TextEditingController();
    final doseCtrl = TextEditingController();
    final vetCtrl  = TextEditingController();
    final costCtrl = TextEditingController();
    DateTime date = DateTime.now();
    DateTime? nextDue;

    await showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: SingleChildScrollView(child: Form(key: formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SheetHandle(),
          const SizedBox(height: 16),
          const Text('Evento sanitario', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          DropdownButtonFormField<String>(value: animalId, style: const TextStyle(color: AppTheme.textPrimary),
            decoration: const InputDecoration(labelText: 'Animal *', prefixIcon: Icon(Icons.pets_rounded, size: 18)),
            items: animals.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} (${a.tagNumber})'))).toList(),
            onChanged: (v) => animalId = v, validator: (v) => v == null ? 'Requerido' : null),
          const SizedBox(height: 14),
          // Type selector
          Row(children: HealthEventType.values.map((t) {
            final c = switch(t){ HealthEventType.vaccine=>AppTheme.green, HealthEventType.disease=>AppTheme.red, HealthEventType.treatment=>AppTheme.amber };
            final sel = type == t;
            return Expanded(child: GestureDetector(
              onTap: () => setS(() => type = t),
              child: AnimatedContainer(duration: const Duration(milliseconds: 180),
                margin: EdgeInsets.only(right: t != HealthEventType.treatment ? 8 : 0),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(color: sel ? c.withOpacity(0.15) : AppTheme.surfaceAlt,
                  borderRadius: BorderRadius.circular(10), border: Border.all(color: sel ? c : AppTheme.border, width: sel ? 1.2 : 0.8)),
                child: Center(child: Text(t.typeLabel, style: TextStyle(color: sel ? c : AppTheme.textMuted, fontSize: 12, fontWeight: FontWeight.w600))),
              ),
            ));
          }).toList()),
          const SizedBox(height: 14),
          GField(descCtrl, 'Descripción *', Icons.description_rounded, required: true),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: GField(prodCtrl, type == HealthEventType.vaccine ? 'Nombre vacuna' : 'Medicamento', Icons.medication_rounded)),
            const SizedBox(width: 10),
            Expanded(child: GField(doseCtrl, 'Dosis', Icons.colorize_rounded)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: GField(vetCtrl, 'Veterinario *', Icons.person_rounded, required: true)),
            const SizedBox(width: 10),
            Expanded(child: GField(costCtrl, 'Costo', Icons.attach_money_rounded, keyboardType: TextInputType.number)),
          ]),
          const SizedBox(height: 12),
          GDatePicker(date: date, label: 'Fecha del evento', onTap: () async {
            final d = await _pickDate(ctx, date, first: DateTime(2000));
            if (d != null) setS(() => date = d);
          }),
          if (type == HealthEventType.vaccine) ...[
            const SizedBox(height: 10),
            GDatePicker(date: nextDue, label: 'Próxima dosis (opcional)', onTap: () async {
              final d = await _pickDate(ctx, nextDue ?? DateTime.now().add(const Duration(days: 180)),
                  first: DateTime.now(), last: DateTime.now().add(const Duration(days: 1095)));
              if (d != null) setS(() => nextDue = d);
            }),
          ],
          const SizedBox(height: 24),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              await _svc.save(HealthEvent(id: _id(), animalId: animalId!, eventType: type, date: date,
                  description: descCtrl.text.trim(), productName: prodCtrl.text.trim(),
                  dose: doseCtrl.text.trim(), nextDueDate: nextDue,
                  cost: double.tryParse(costCtrl.text) ?? 0, vetName: vetCtrl.text.trim()));
              _loadStats();
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Evento registrado')));
            },
            child: const Text('Guardar evento'),
          )),
        ]))),
      )),
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────
Future<DateTime?> _pickDate(BuildContext ctx, DateTime initial, {DateTime? first, DateTime? last}) =>
    showDatePicker(context: ctx, initialDate: initial,
      firstDate: first ?? DateTime(2000), lastDate: last ?? DateTime.now().add(const Duration(days: 730)),
      builder: (c, child) => Theme(data: Theme.of(c).copyWith(
        colorScheme: const ColorScheme.dark(primary: AppTheme.primary, surface: AppTheme.surfaceAlt)), child: child!));

String _id() => DateTime.now().millisecondsSinceEpoch.toString();

extension on HealthEventType {
  String get typeLabel => switch(this){ HealthEventType.vaccine=>'Vacuna', HealthEventType.disease=>'Enfermedad', HealthEventType.treatment=>'Tratamiento' };
}
