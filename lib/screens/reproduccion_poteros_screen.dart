import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import '../services/all_services.dart';

// ═══════════════════════════════════════════════════════════════
// REPRODUCCIÓN
// ═══════════════════════════════════════════════════════════════
class ReproduccionScreen extends StatefulWidget {
  final AppUser user;
  const ReproduccionScreen({super.key, required this.user});
  @override State<ReproduccionScreen> createState() => _ReproduccionScreenState();
}

class _ReproduccionScreenState extends State<ReproduccionScreen> with SingleTickerProviderStateMixin {
  final _svc     = ReproduccionService();
  final _animSvc = AnimalService();
  late TabController _tabs;
  Map<String, int> _counts = {};
  List<ReproduccionEvent> _partosProx = [];
  int _tabIdx = 0;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 5, vsync: this)..addListener(() => setState(() => _tabIdx = _tabs.index));
    _loadStats();
  }
  @override void dispose() { _tabs.dispose(); super.dispose(); }

  Future<void> _loadStats() async {
    final r = await Future.wait([_svc.resumenMes(), _svc.partosProximos(days: 30)]);
    if (mounted) setState(() {
      _counts     = r[0] as Map<String, int>;
      _partosProx = r[1] as List<ReproduccionEvent>;
    });
  }

  final _typeLabels = ['Celos', 'Inseminaciones', 'Preñeces', 'Partos', 'Destetes'];
  final _types = [ReproduccionType.celo, ReproduccionType.inseminacion, ReproduccionType.confirmacionPrenez, ReproduccionType.parto, ReproduccionType.destete];
  final _colors = [AppTheme.purple, AppTheme.primary, AppTheme.green, AppTheme.amber, AppTheme.cyan];

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: Column(children: [
        // KPI row
        Row(children: [
          Expanded(child: _kpi('Celos mes', _counts['celo']?.toString() ?? '0', AppTheme.purple)),
          const SizedBox(width: 8),
          Expanded(child: _kpi('Inseminaciones', _counts['inseminacion']?.toString() ?? '0', AppTheme.primary)),
          const SizedBox(width: 8),
          Expanded(child: _kpi('Partos mes', _counts['parto']?.toString() ?? '0', AppTheme.amber)),
          const SizedBox(width: 8),
          Expanded(child: _kpi('Próximos partos', _partosProx.length.toString(), AppTheme.green,
              urgent: _partosProx.isNotEmpty)),
        ]),
        if (_partosProx.isNotEmpty) ...[
          const SizedBox(height: 10),
          _partoBanner(),
        ],
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TabBar(
            controller: _tabs, isScrollable: true, tabAlignment: TabAlignment.start,
            labelColor: AppTheme.primary, unselectedLabelColor: AppTheme.textMuted,
            indicatorColor: AppTheme.primary, indicatorSize: TabBarIndicatorSize.label,
            labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
            tabs: List.generate(_typeLabels.length, (i) => Tab(text: _typeLabels[i])),
          )),
          if (widget.user.canEdit)
            PrimaryButton(label: 'Nuevo', icon: Icons.add_rounded, onTap: () => _showForm(context), small: true, color: AppTheme.purple),
        ]),
        const SizedBox(height: 4),
      ])),
      Expanded(child: StreamBuilder<List<ReproduccionEvent>>(
        stream: _svc.getAll(),
        builder: (ctx, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: AppTheme.primary, strokeWidth: 2));
          final filtered = snap.data!.where((e) => e.type == _types[_tabIdx]).toList();
          if (filtered.isEmpty) return _empty(_typeLabels[_tabIdx].toLowerCase());
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
            itemCount: filtered.length,
            itemBuilder: (ctx, i) => _eventCard(ctx, filtered[i], _colors[_tabIdx]),
          );
        },
      )),
    ]);
  }

  Widget _kpi(String label, String val, Color c, {bool urgent = false}) => GCard(
    padding: const EdgeInsets.all(10),
    border: Border.all(color: urgent ? c.withOpacity(0.4) : AppTheme.border, width: urgent ? 1.2 : 0.8),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(val, style: TextStyle(color: c, fontSize: 18, fontWeight: FontWeight.w700)),
      Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 9)),
    ]),
  );

  Widget _partoBanner() => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: AppTheme.amber.withOpacity(0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.amber.withOpacity(0.25))),
    child: Row(children: [
      const Icon(Icons.child_care_rounded, color: AppTheme.amber, size: 18),
      const SizedBox(width: 10),
      Expanded(child: Text('${_partosProx.length} parto${_partosProx.length > 1 ? 's' : ''} esperado${_partosProx.length > 1 ? 's' : ''} en los próximos 30 días',
          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w500))),
      GBadge(label: '${_partosProx.first.fechaParto != null ? _partosProx.first.fechaParto!.difference(DateTime.now()).inDays : 0}d próximo', color: AppTheme.amber, fontSize: 10),
    ]),
  );

  Widget _eventCard(BuildContext ctx, ReproduccionEvent e, Color color) {
    final diasGest = e.diasGestacion;
    return GCard(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(_typeIcon(e.type), color: color, size: 17)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e.typeLabel, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            Text(DateFormat('dd MMM yyyy', 'es').format(e.date), style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
          ])),
          if (e.prenezConfirmada) GBadge(label: 'Preñez confirmada', color: AppTheme.green, fontSize: 10),
          if (widget.user.canEdit) ...[
            const SizedBox(width: 8),
            GestureDetector(onTap: () async { await _svc.delete(e.id); _loadStats(); },
              child: const Icon(Icons.delete_outlined, color: AppTheme.red, size: 18)),
          ],
        ]),
        if (e.observaciones?.isNotEmpty == true || e.padreRaza?.isNotEmpty == true || e.fechaParto != null) ...[
          const GDivider(),
          Wrap(spacing: 14, runSpacing: 6, children: [
            if (e.padreRaza?.isNotEmpty == true) _meta(Icons.male_rounded, 'Raza padre: ${e.padreRaza!}'),
            if (e.fechaParto != null) _meta(Icons.event_rounded, 'Parto esperado: ${DateFormat('dd/MM/yyyy').format(e.fechaParto!)}', color: AppTheme.amber),
            if (diasGest > 0) _meta(Icons.timer_outlined, '$diasGest días de gestación'),
            if (e.pesoNacimiento > 0) _meta(Icons.scale_rounded, 'Peso nacimiento: ${e.pesoNacimiento.toStringAsFixed(1)} kg'),
            if (e.observaciones?.isNotEmpty == true) _meta(Icons.notes_rounded, e.observaciones!),
          ]),
        ],
      ]),
    );
  }

  IconData _typeIcon(ReproduccionType t) => switch(t) {
    ReproduccionType.celo => Icons.favorite_rounded,
    ReproduccionType.inseminacion => Icons.science_rounded,
    ReproduccionType.confirmacionPrenez => Icons.check_circle_rounded,
    ReproduccionType.parto => Icons.child_care_rounded,
    ReproduccionType.destete => Icons.no_meals_rounded,
  };

  Widget _meta(IconData icon, String text, {Color? color}) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 12, color: color ?? AppTheme.textMuted),
    const SizedBox(width: 4),
    Text(text, style: TextStyle(color: color ?? AppTheme.textSecondary, fontSize: 12)),
  ]);

  Widget _empty(String label) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    Icon(Icons.pets_outlined, color: AppTheme.textMuted, size: 48),
    const SizedBox(height: 12),
    Text('Sin registros de $label', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 15)),
  ]));

  Future<void> _showForm(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final animals = await _animSvc.getActive().first;
    final toros   = animals.where((a) => a.sex == 'macho').toList();
    final hembras = animals.where((a) => a.sex == 'hembra').toList();
    if (hembras.isEmpty) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No hay hembras activas registradas'))); return; }
    if (!context.mounted) return;

    String? animalId, toroId;
    var type = ReproduccionType.celo;
    final obsCtrl  = TextEditingController();
    final razaCtrl = TextEditingController();
    final pesoCtrl = TextEditingController();
    DateTime date = DateTime.now();
    DateTime? fechaParto;
    bool prenezConfirmada = false;

    await showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: SingleChildScrollView(child: Form(key: formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SheetHandle(),
          const SizedBox(height: 16),
          const Text('Evento reproductivo', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          DropdownButtonFormField<String>(value: animalId, style: const TextStyle(color: AppTheme.textPrimary),
            decoration: const InputDecoration(labelText: 'Hembra *', prefixIcon: Icon(Icons.female_rounded, size: 18)),
            items: hembras.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} (${a.tagNumber})'))).toList(),
            onChanged: (v) => animalId = v, validator: (v) => v == null ? 'Requerido' : null),
          const SizedBox(height: 14),
          // Type grid
          const Text('Tipo de evento', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: ReproduccionType.values.map((t) {
            final sel = type == t;
            final color = _colors[_types.indexOf(t)];
            return GestureDetector(
              onTap: () => setS(() => type = t),
              child: AnimatedContainer(duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: sel ? color.withOpacity(0.15) : AppTheme.surfaceAlt,
                  borderRadius: BorderRadius.circular(20), border: Border.all(color: sel ? color : AppTheme.border, width: sel ? 1.2 : 0.8)),
                child: Text(t.typeLabel, style: TextStyle(color: sel ? color : AppTheme.textMuted, fontSize: 12, fontWeight: sel ? FontWeight.w600 : FontWeight.w400)),
              ),
            );
          }).toList()),
          const SizedBox(height: 14),
          GDatePicker(date: date, label: 'Fecha del evento', onTap: () async {
            final d = await _pickDate(ctx, date, first: DateTime(2015));
            if (d != null) setS(() => date = d);
          }),
          if (type == ReproduccionType.inseminacion || type == ReproduccionType.celo) ...[
            const SizedBox(height: 12),
            if (toros.isNotEmpty)
              DropdownButtonFormField<String>(value: toroId, style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(labelText: 'Toro / Donante (opcional)', prefixIcon: Icon(Icons.male_rounded, size: 18)),
                items: [const DropdownMenuItem(value: null, child: Text('No especificado')),
                  ...toros.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} (${a.tagNumber})')))],
                onChanged: (v) => toroId = v),
            const SizedBox(height: 12),
            GField(razaCtrl, 'Raza del padre (IA)', Icons.pets_rounded),
          ],
          if (type == ReproduccionType.inseminacion || type == ReproduccionType.confirmacionPrenez) ...[
            const SizedBox(height: 12),
            GDatePicker(date: fechaParto, label: 'Fecha de parto esperada (opcional)', onTap: () async {
              final d = await _pickDate(ctx, fechaParto ?? date.add(const Duration(days: 285)),
                  first: DateTime.now(), last: DateTime.now().add(const Duration(days: 365)));
              if (d != null) setS(() => fechaParto = d);
            }),
            const SizedBox(height: 10),
            SwitchListTile(
              value: prenezConfirmada, activeColor: AppTheme.green,
              title: const Text('Preñez confirmada por ecografía', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
              onChanged: (v) => setS(() => prenezConfirmada = v),
              contentPadding: EdgeInsets.zero,
            ),
          ],
          if (type == ReproduccionType.parto) ...[
            const SizedBox(height: 12),
            GField(pesoCtrl, 'Peso del ternero al nacer (kg)', Icons.scale_rounded, keyboardType: TextInputType.number),
          ],
          const SizedBox(height: 12),
          GField(obsCtrl, 'Observaciones', Icons.notes_rounded, maxLines: 2),
          const SizedBox(height: 24),
          SizedBox(width: double.infinity, child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.purple),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              await _svc.save(ReproduccionEvent(id: _id(), animalId: animalId!, type: type, date: date,
                  toroId: toroId, observaciones: obsCtrl.text.trim().isEmpty ? null : obsCtrl.text.trim(),
                  padreRaza: razaCtrl.text.trim().isEmpty ? null : razaCtrl.text.trim(),
                  prenezConfirmada: prenezConfirmada, fechaParto: fechaParto,
                  pesoNacimiento: double.tryParse(pesoCtrl.text) ?? 0));
              _loadStats();
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Evento registrado')));
            },
            child: const Text('Guardar evento', style: TextStyle(color: Colors.white)),
          )),
        ]))),
      )),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// POTREROS
// ═══════════════════════════════════════════════════════════════
class PotrerosScreen extends StatefulWidget {
  final AppUser user;
  const PotrerosScreen({super.key, required this.user});
  @override State<PotrerosScreen> createState() => _PotrerosScreenState();
}

class _PotrerosScreenState extends State<PotrerosScreen> {
  final _svc = PotreroService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Potrero>>(
      stream: _svc.getAll(),
      builder: (ctx, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: AppTheme.primary, strokeWidth: 2));
        final potreros = snap.data!;
        final disponibles  = potreros.where((p) => p.status == PotreroStatus.disponible).length;
        final ocupados     = potreros.where((p) => p.status == PotreroStatus.ocupado).length;
        final descanso     = potreros.where((p) => p.status == PotreroStatus.descanso).length;
        final totalHa      = potreros.fold(0.0, (s, p) => s + p.areaHa);
        final totalUA      = potreros.fold(0.0, (s, p) => s + p.capacidadUA);

        return Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), child: Column(children: [
            // Stats
            Row(children: [
              Expanded(child: _kpi('Total', '${potreros.length}', AppTheme.primary, Icons.grid_view_rounded)),
              const SizedBox(width: 8),
              Expanded(child: _kpi('Disponibles', '$disponibles', AppTheme.green, Icons.check_circle_outline_rounded)),
              const SizedBox(width: 8),
              Expanded(child: _kpi('Ocupados', '$ocupados', AppTheme.amber, Icons.people_rounded)),
              const SizedBox(width: 8),
              Expanded(child: _kpi('Descanso', '$descanso', AppTheme.cyan, Icons.nature_rounded)),
            ]),
            const SizedBox(height: 10),
            GCard(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), child: Row(children: [
              _infoChip(Icons.straighten_rounded, '${totalHa.toStringAsFixed(1)} ha totales', AppTheme.textSecondary),
              const SizedBox(width: 16),
              _infoChip(Icons.pets_rounded, '${totalUA.toStringAsFixed(0)} UA capacidad total', AppTheme.textSecondary),
            ])),
            const SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              if (widget.user.canEdit)
                PrimaryButton(label: 'Nuevo potrero', icon: Icons.add_rounded, onTap: () => _showForm(context), small: true, color: AppTheme.green),
            ]),
            const SizedBox(height: 4),
          ])),
          if (potreros.isEmpty)
            Expanded(child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.landscape_outlined, color: AppTheme.textMuted, size: 48),
              const SizedBox(height: 12),
              const Text('Sin potreros registrados', style: TextStyle(color: AppTheme.textSecondary, fontSize: 15)),
              const SizedBox(height: 4),
              const Text('Agrega el primer potrero de la finca', style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
            ])))
          else
            Expanded(child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
              itemCount: potreros.length,
              itemBuilder: (ctx, i) => _potreroCard(ctx, potreros[i]),
            )),
        ]);
      },
    );
  }

  Widget _kpi(String label, String val, Color c, IconData icon) => GCard(
    padding: const EdgeInsets.all(10),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: c, size: 14),
      const SizedBox(height: 6),
      Text(val, style: TextStyle(color: c, fontSize: 18, fontWeight: FontWeight.w700)),
      Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 9)),
    ]),
  );

  Widget _infoChip(IconData icon, String label, Color c) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 14, color: c),
    const SizedBox(width: 6),
    Text(label, style: TextStyle(color: c, fontSize: 12)),
  ]);

  Widget _potreroCard(BuildContext ctx, Potrero p) {
    final statusColor = switch(p.status) {
      PotreroStatus.disponible   => AppTheme.green,
      PotreroStatus.ocupado      => AppTheme.amber,
      PotreroStatus.descanso     => AppTheme.cyan,
      PotreroStatus.mantenimiento=> AppTheme.red,
    };

    return GCard(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(color: statusColor.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(Icons.grass_rounded, color: statusColor, size: 18)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.name, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
            Text('${p.areaHa.toStringAsFixed(1)} ha  ·  Cap: ${p.capacidadUA.toStringAsFixed(0)} UA', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
          ])),
          GBadge(label: p.statusLabel, color: statusColor),
          if (widget.user.canEdit) ...[
            const SizedBox(width: 8),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, color: AppTheme.textMuted, size: 20),
              onSelected: (v) {
                if (v == 'edit') _showForm(ctx, potrero: p);
                if (v == 'delete') _confirmDelete(ctx, p.id);
                if (v == 'rotar') _rotar(ctx, p);
              },
              itemBuilder: (c) => [
                const PopupMenuItem(value: 'edit', child: Text('Editar')),
                const PopupMenuItem(value: 'rotar', child: Text('Cambiar estado')),
                const PopupMenuItem(value: 'delete', child: Text('Eliminar', style: TextStyle(color: AppTheme.red))),
              ],
            ),
          ],
        ]),
        // Occupancy bar
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('Ocupación: ${p.animalesActuales} / ${p.capacidadUA.toStringAsFixed(0)} UA',
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
              const Spacer(),
              Text('${(p.ocupacionPct * 100).toStringAsFixed(0)}%',
                  style: TextStyle(color: p.ocupacionPct > 0.9 ? AppTheme.red : AppTheme.textMuted, fontSize: 11, fontWeight: FontWeight.w600)),
            ]),
            const SizedBox(height: 4),
            ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(
              value: p.ocupacionPct, minHeight: 5, backgroundColor: AppTheme.border,
              valueColor: AlwaysStoppedAnimation(p.ocupacionPct > 0.9 ? AppTheme.red : p.ocupacionPct > 0.7 ? AppTheme.amber : AppTheme.green),
            )),
          ])),
        ]),
        if (p.currentCrop?.isNotEmpty == true || p.nextRotation != null) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 14, runSpacing: 4, children: [
            if (p.currentCrop?.isNotEmpty == true)
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.eco_rounded, size: 12, color: AppTheme.green),
                const SizedBox(width: 4),
                Text('Pasto: ${p.currentCrop!}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
              ]),
            if (p.nextRotation != null)
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.autorenew_rounded, size: 12, color: AppTheme.cyan),
                const SizedBox(width: 4),
                Text('Rotación: ${DateFormat('dd/MM/yy').format(p.nextRotation!)}',
                    style: TextStyle(color: p.nextRotation!.isBefore(DateTime.now()) ? AppTheme.amber : AppTheme.textSecondary, fontSize: 11)),
              ]),
          ]),
        ],
      ]),
    );
  }

  Future<void> _rotar(BuildContext ctx, Potrero p) async {
    final newStatus = await showModalBottomSheet<PotreroStatus>(context: ctx,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (c) => Column(mainAxisSize: MainAxisSize.min, children: [
        const SheetHandle(), const SizedBox(height: 12),
        const Padding(padding: EdgeInsets.all(16), child: Text('Cambiar estado del potrero', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w700))),
        ...PotreroStatus.values.map((s) {
          final c2 = switch(s){ PotreroStatus.disponible=>AppTheme.green, PotreroStatus.ocupado=>AppTheme.amber, PotreroStatus.descanso=>AppTheme.cyan, PotreroStatus.mantenimiento=>AppTheme.red };
          return ListTile(
            leading: Icon(Icons.circle, color: c2, size: 12),
            title: Text(switch(s){ PotreroStatus.disponible=>'Disponible', PotreroStatus.ocupado=>'Ocupado', PotreroStatus.descanso=>'En descanso', PotreroStatus.mantenimiento=>'Mantenimiento' }),
            onTap: () => Navigator.pop(c, s),
          );
        }),
        const SizedBox(height: 16),
      ]),
    );
    if (newStatus != null) await _svc.rotar(p.id, newStatus.name);
  }

  Future<void> _confirmDelete(BuildContext ctx, String id) async {
    final ok = await showDialog<bool>(context: ctx, builder: (c) => AlertDialog(
      title: const Text('Eliminar potrero'),
      content: const Text('Esta acción no puede deshacerse.'),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AppTheme.red), onPressed: () => Navigator.pop(c, true), child: const Text('Eliminar'))],
    ));
    if (ok == true) await _svc.delete(id);
  }

  Future<void> _showForm(BuildContext context, {Potrero? potrero}) async {
    final isEdit = potrero != null;
    final formKey = GlobalKey<FormState>();
    final nameCtrl  = TextEditingController(text: potrero?.name ?? '');
    final areaCtrl  = TextEditingController(text: potrero?.areaHa.toString() ?? '');
    final capCtrl   = TextEditingController(text: potrero?.capacidadUA.toString() ?? '');
    final cropCtrl  = TextEditingController(text: potrero?.currentCrop ?? '');
    final notesCtrl = TextEditingController(text: potrero?.notes ?? '');
    final animCtrl  = TextEditingController(text: potrero?.animalesActuales.toString() ?? '0');
    var status      = potrero?.status ?? PotreroStatus.disponible;
    DateTime? nextRotation = potrero?.nextRotation;

    await showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: SingleChildScrollView(child: Form(key: formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SheetHandle(),
          const SizedBox(height: 16),
          Text(isEdit ? 'Editar potrero' : 'Nuevo potrero', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          GField(nameCtrl, 'Nombre del potrero *', Icons.grass_rounded, required: true),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: GField(areaCtrl, 'Área (ha) *', Icons.straighten_rounded, required: true, keyboardType: TextInputType.number)),
            const SizedBox(width: 10),
            Expanded(child: GField(capCtrl, 'Capacidad (UA) *', Icons.pets_rounded, required: true, keyboardType: TextInputType.number)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: GField(animCtrl, 'Animales actuales', Icons.people_rounded, keyboardType: TextInputType.number)),
            const SizedBox(width: 10),
            Expanded(child: GField(cropCtrl, 'Tipo de pasto', Icons.eco_rounded)),
          ]),
          const SizedBox(height: 12),
          // Status
          const Text('Estado', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: PotreroStatus.values.map((s) {
            final c = switch(s){ PotreroStatus.disponible=>AppTheme.green, PotreroStatus.ocupado=>AppTheme.amber, PotreroStatus.descanso=>AppTheme.cyan, PotreroStatus.mantenimiento=>AppTheme.red };
            final label = switch(s){ PotreroStatus.disponible=>'Disponible', PotreroStatus.ocupado=>'Ocupado', PotreroStatus.descanso=>'Descanso', PotreroStatus.mantenimiento=>'Mantenimiento' };
            final sel = status == s;
            return GestureDetector(
              onTap: () => setS(() => status = s),
              child: AnimatedContainer(duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(color: sel ? c.withOpacity(0.15) : AppTheme.surfaceAlt,
                  borderRadius: BorderRadius.circular(20), border: Border.all(color: sel ? c : AppTheme.border, width: sel ? 1.2 : 0.8)),
                child: Text(label, style: TextStyle(color: sel ? c : AppTheme.textMuted, fontSize: 12, fontWeight: sel ? FontWeight.w600 : FontWeight.w400)),
              ),
            );
          }).toList()),
          const SizedBox(height: 12),
          GDatePicker(date: nextRotation, label: 'Próxima rotación (opcional)', onTap: () async {
            final d = await _pickDate(ctx, nextRotation ?? DateTime.now().add(const Duration(days: 30)), first: DateTime.now());
            if (d != null) setS(() => nextRotation = d);
          }),
          const SizedBox(height: 12),
          GField(notesCtrl, 'Notas (opcional)', Icons.notes_rounded, maxLines: 2),
          const SizedBox(height: 24),
          SizedBox(width: double.infinity, child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.green),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final p2 = Potrero(id: potrero?.id ?? _id(), name: nameCtrl.text.trim(),
                  status: status, areaHa: double.parse(areaCtrl.text),
                  capacidadUA: double.parse(capCtrl.text),
                  currentCrop: cropCtrl.text.trim().isEmpty ? null : cropCtrl.text.trim(),
                  nextRotation: nextRotation,
                  notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
                  animalesActuales: int.tryParse(animCtrl.text) ?? 0);
              if (isEdit) await _svc.update(p2); else await _svc.save(p2);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(isEdit ? 'Actualizar potrero' : 'Guardar potrero', style: const TextStyle(color: Colors.white)),
          )),
        ]))),
      )),
    );
  }
}

// ─── Helpers ─────────────────────────────────────────────────
Future<DateTime?> _pickDate(BuildContext ctx, DateTime initial, {DateTime? first, DateTime? last}) =>
    showDatePicker(context: ctx, initialDate: initial,
      firstDate: first ?? DateTime(2000), lastDate: last ?? DateTime.now().add(const Duration(days: 730)),
      builder: (c, child) => Theme(data: Theme.of(c).copyWith(
        colorScheme: const ColorScheme.dark(primary: AppTheme.primary, surface: AppTheme.surfaceAlt)), child: child!));

String _id() => DateTime.now().millisecondsSinceEpoch.toString();

extension on ReproduccionType {
  String get typeLabel => switch(this){ ReproduccionType.celo=>'Celo detectado', ReproduccionType.inseminacion=>'Inseminación', ReproduccionType.confirmacionPrenez=>'Confirmación preñez', ReproduccionType.parto=>'Parto', ReproduccionType.destete=>'Destete' };
}
