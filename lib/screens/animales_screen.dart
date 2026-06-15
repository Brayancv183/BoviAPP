import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import '../services/all_services.dart';

class AnimalesScreen extends StatefulWidget {
  final AppUser user;
  const AnimalesScreen({super.key, required this.user});
  @override State<AnimalesScreen> createState() => _AnimalesScreenState();
}

class _AnimalesScreenState extends State<AnimalesScreen> {
  final _svc = AnimalService();
  String _search = '';
  String _filterStatus = 'todos';
  String _filterSex = 'todos';

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      // Search + filters
      Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), child: Column(children: [
        Row(children: [
          Expanded(child: TextField(
            onChanged: (v) => setState(() => _search = v.toLowerCase()),
            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Buscar por nombre, arete o raza…',
              prefixIcon: const Icon(Icons.search_rounded, size: 18, color: AppTheme.textMuted),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              isDense: true,
            ),
          )),
          const SizedBox(width: 10),
          if (widget.user.canEdit)
            PrimaryButton(label: 'Nuevo', icon: Icons.add_rounded, onTap: () => _showForm(context), small: true),
        ]),
        const SizedBox(height: 10),
        // Status filter chips
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          for (final s in [('todos','Todos'), ('activo','Activos'), ('secado','Secados'), ('vendido','Vendidos'), ('muerto','Muertos')])
            GestureDetector(
              onTap: () => setState(() => _filterStatus = s.$1),
              child: AnimatedContainer(duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: _filterStatus == s.$1 ? AppTheme.primary.withOpacity(0.15) : AppTheme.surfaceAlt,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _filterStatus == s.$1 ? AppTheme.primary : AppTheme.border),
                ),
                child: Text(s.$2, style: TextStyle(color: _filterStatus == s.$1 ? AppTheme.primary : AppTheme.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            ),
          const SizedBox(width: 8),
          for (final s in [('todos',''), ('hembra','Hembras'), ('macho','Machos')])
            if (s.$1 != 'todos') GestureDetector(
              onTap: () => setState(() => _filterSex = s.$1 == _filterSex ? 'todos' : s.$1),
              child: AnimatedContainer(duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: _filterSex == s.$1 ? AppTheme.purple.withOpacity(0.15) : AppTheme.surfaceAlt,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _filterSex == s.$1 ? AppTheme.purple : AppTheme.border),
                ),
                child: Text(s.$2, style: TextStyle(color: _filterSex == s.$1 ? AppTheme.purple : AppTheme.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            ),
        ])),
      ])),
      // List
      Expanded(child: StreamBuilder<List<Animal>>(
        stream: _svc.getAll(),
        builder: (ctx, snap) {
          if (snap.hasError) return Center(child: Text('Error: ${snap.error}', style: const TextStyle(color: AppTheme.red)));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: AppTheme.primary, strokeWidth: 2));
          var animals = snap.data!;
          if (_filterStatus != 'todos') animals = animals.where((a) => a.status.name == _filterStatus).toList();
          if (_filterSex != 'todos') animals = animals.where((a) => a.sex == _filterSex).toList();
          if (_search.isNotEmpty) animals = animals.where((a) =>
              a.name.toLowerCase().contains(_search) || a.tagNumber.toLowerCase().contains(_search) ||
              a.breed.toLowerCase().contains(_search)).toList();
          if (animals.isEmpty) return _empty();

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
            itemCount: animals.length,
            itemBuilder: (ctx, i) => _animalCard(ctx, animals[i]),
          );
        },
      )),
    ]);
  }

  Widget _animalCard(BuildContext ctx, Animal a) {
    final sexColor = a.sex == 'hembra' ? AppTheme.purple : AppTheme.primary;
    final statusColor = switch(a.status) {
      AnimalStatus.activo => AppTheme.green, AnimalStatus.vendido => AppTheme.amber,
      AnimalStatus.muerto => AppTheme.red,   AnimalStatus.secado  => AppTheme.cyan,
    };
    return GestureDetector(
      onTap: () => _showDetail(ctx, a),
      child: GCard(padding: EdgeInsets.zero, child: Row(children: [
        // Photo
        ClipRRect(
          borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
          child: SizedBox(width: 76, height: 76,
            child: a.photoUrl != null
                ? Image.network(a.photoUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _photoFallback(a, sexColor))
                : _photoFallback(a, sexColor),
          ),
        ),
        Expanded(child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(a.name, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)),
              GBadge(label: a.statusLabel, color: statusColor, fontSize: 10),
            ]),
            const SizedBox(height: 3),
            Text('${a.tagNumber}  ·  ${a.breed}  ·  ${a.ageLabel}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11), overflow: TextOverflow.ellipsis),
            const SizedBox(height: 6),
            Row(children: [
              _chip(Icons.scale_rounded, '${a.weight.toStringAsFixed(0)} kg', AppTheme.textMuted),
              const SizedBox(width: 10),
              _chip(a.sex == 'hembra' ? Icons.female_rounded : Icons.male_rounded,
                  a.sex == 'hembra' ? 'Hembra' : 'Macho', sexColor),
              if (a.potrero != null) ...[
                const SizedBox(width: 10),
                _chip(Icons.grass_rounded, a.potrero!, AppTheme.green),
              ],
            ]),
          ]),
        )),
        if (widget.user.canEdit) Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            _iconBtn(Icons.edit_rounded, AppTheme.primary, () => _showForm(ctx, animal: a)),
            const SizedBox(height: 4),
            _iconBtn(Icons.delete_outlined, AppTheme.red, () => _confirmDelete(ctx, a)),
          ]),
        ),
      ])),
    );
  }

  Widget _photoFallback(Animal a, Color c) => Container(
    color: c.withOpacity(0.12),
    child: Center(child: Text(a.name.isNotEmpty ? a.name[0].toUpperCase() : '?',
        style: TextStyle(color: c, fontSize: 26, fontWeight: FontWeight.w700))),
  );

  Widget _chip(IconData icon, String label, Color c) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 11, color: c), const SizedBox(width: 3),
    Text(label, style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w500)),
  ]);

  Widget _iconBtn(IconData icon, Color c, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(padding: const EdgeInsets.all(7), decoration: BoxDecoration(color: c.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Icon(icon, color: c, size: 16)),
  );

  Widget _empty() => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    Icon(Icons.pets_outlined, color: AppTheme.textMuted, size: 48),
    const SizedBox(height: 12),
    const Text('Sin animales registrados', style: TextStyle(color: AppTheme.textSecondary, fontSize: 15)),
    const SizedBox(height: 4),
    const Text('Toca "Nuevo" para agregar el primero', style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
  ]));

  // ── Detail sheet ─────────────────────────────────────────────
  void _showDetail(BuildContext ctx, Animal a) {
    final sexColor = a.sex == 'hembra' ? AppTheme.purple : AppTheme.primary;
    showModalBottomSheet(context: ctx, isScrollControlled: true, backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => DraggableScrollableSheet(
        initialChildSize: 0.65, maxChildSize: 0.95, minChildSize: 0.4, expand: false,
        builder: (_, ctrl) => SingleChildScrollView(controller: ctrl, padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SheetHandle(),
            const SizedBox(height: 16),
            Row(children: [
              ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(width: 80, height: 80,
                child: a.photoUrl != null ? Image.network(a.photoUrl!, fit: BoxFit.cover) : _photoFallback(a, sexColor))),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a.name, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
                Text(a.tagNumber, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
                const SizedBox(height: 6),
                GBadge(label: a.statusLabel, color: switch(a.status){ AnimalStatus.activo=>AppTheme.green, AnimalStatus.vendido=>AppTheme.amber, AnimalStatus.muerto=>AppTheme.red, AnimalStatus.secado=>AppTheme.cyan }),
              ])),
            ]),
            const GDivider(),
            _infoGrid(a),
            if (a.notes?.isNotEmpty == true) ...[
              const GDivider(),
              Text('Observaciones', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(a.notes!, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
            ],
            const GDivider(),
            const Text('Últimos eventos sanitarios', style: TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            StreamBuilder<List<HealthEvent>>(
              stream: SanidadService().byAnimal(a.id),
              builder: (ctx, snap) {
                if (!snap.hasData) return const SizedBox(height: 40, child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
                final ev = snap.data!.take(3).toList();
                if (ev.isEmpty) return const Text('Sin eventos registrados', style: TextStyle(color: AppTheme.textMuted, fontSize: 13));
                return Column(children: ev.map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(children: [
                    Icon(Icons.medical_services_rounded, size: 13, color: AppTheme.green),
                    const SizedBox(width: 8),
                    Expanded(child: Text(e.description, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12))),
                    Text(DateFormat('dd/MM/yy').format(e.date), style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                  ]),
                )).toList());
              },
            ),
            const GDivider(),
            const Text('Últimos ordeños', style: TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            StreamBuilder<List<MilkRecord>>(
              stream: ProduccionService().byAnimal(a.id),
              builder: (ctx, snap) {
                if (!snap.hasData) return const SizedBox();
                final recs = snap.data!.take(5).toList();
                if (recs.isEmpty) return const Text('Sin registros de producción', style: TextStyle(color: AppTheme.textMuted, fontSize: 13));
                return Column(children: recs.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(children: [
                    const Icon(Icons.water_drop_rounded, size: 13, color: AppTheme.cyan),
                    const SizedBox(width: 8),
                    Text('${r.totalLiters.toStringAsFixed(1)} L', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    Text('AM:${r.milkLitersAM.toStringAsFixed(1)} PM:${r.milkLitersPM.toStringAsFixed(1)}', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                    const Spacer(),
                    Text(DateFormat('dd/MM/yy').format(r.date), style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                  ]),
                )).toList());
              },
            ),
            const SizedBox(height: 16),
          ]),
        ),
      ),
    );
  }

  Widget _infoGrid(Animal a) {
    final items = [
      ('Tipo', a.typeLabel), ('Categoría', a.categoryLabel), ('Raza', a.breed),
      ('Sexo', a.sex == 'hembra' ? 'Hembra' : 'Macho'), ('Edad', a.ageLabel),
      ('Peso', '${a.weight.toStringAsFixed(0)} kg'),
      ('Nacimiento', DateFormat('dd/MM/yyyy').format(a.birthDate)),
      if (a.potrero != null) ('Potrero', a.potrero!),
    ];
    return Wrap(spacing: 16, runSpacing: 12, children: items.map((item) =>
      SizedBox(width: (MediaQuery.of(context).size.width - 60) / 2, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(item.$1, style: const TextStyle(color: AppTheme.textMuted, fontSize: 10, fontWeight: FontWeight.w600)),
        Text(item.$2, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w500)),
      ])),
    ).toList());
  }

  // ── Form sheet ───────────────────────────────────────────────
  Future<void> _showForm(BuildContext context, {Animal? animal}) async {
    final isEdit = animal != null;
    File? pickedImage;
    final formKey = GlobalKey<FormState>();
    final tagCtrl    = TextEditingController(text: animal?.tagNumber ?? '');
    final nameCtrl   = TextEditingController(text: animal?.name ?? '');
    final breedCtrl  = TextEditingController(text: animal?.breed ?? '');
    final weightCtrl = TextEditingController(text: animal?.weight != 0 ? animal!.weight.toStringAsFixed(0) : '');
    final potreroCtrl= TextEditingController(text: animal?.potrero ?? '');
    final notesCtrl  = TextEditingController(text: animal?.notes ?? '');

    var selectedType     = animal?.type     ?? AnimalType.bovino;
    var selectedStatus   = animal?.status   ?? AnimalStatus.activo;
    var selectedCategory = animal?.category ?? AnimalCategory.vacaProduccion;
    var selectedSex      = animal?.sex      ?? 'hembra';
    var birthDate        = animal?.birthDate ?? DateTime.now().subtract(const Duration(days: 730));
    String? existingPhotoUrl = animal?.photoUrl;

    await showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: SingleChildScrollView(child: Form(key: formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SheetHandle(),
          const SizedBox(height: 16),
          Row(children: [
            Text(isEdit ? 'Editar animal' : 'Nuevo animal', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
            const Spacer(),
            // Photo picker
            GestureDetector(
              onTap: () async {
                final src = await showModalBottomSheet<ImageSource>(context: ctx,
                  backgroundColor: AppTheme.surfaceAlt,
                  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
                  builder: (c) => Column(mainAxisSize: MainAxisSize.min, children: [
                    const SheetHandle(), const SizedBox(height: 8),
                    ListTile(leading: const Icon(Icons.camera_alt_rounded, color: AppTheme.primary), title: const Text('Cámara'), onTap: () => Navigator.pop(c, ImageSource.camera)),
                    ListTile(leading: const Icon(Icons.photo_library_rounded, color: AppTheme.primary), title: const Text('Galería'), onTap: () => Navigator.pop(c, ImageSource.gallery)),
                    const SizedBox(height: 16),
                  ]),
                );
                if (src != null) {
                  final img = await ImagePicker().pickImage(source: src, imageQuality: 80, maxWidth: 1200);
                  if (img != null) setS(() => pickedImage = File(img.path));
                }
              },
              child: Stack(children: [
                ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 72, height: 72,
                  child: pickedImage != null
                      ? Image.file(pickedImage!, fit: BoxFit.cover)
                      : existingPhotoUrl != null
                          ? Image.network(existingPhotoUrl, fit: BoxFit.cover)
                          : Container(color: AppTheme.surfaceAlt, child: const Center(child: Icon(Icons.add_a_photo_rounded, color: AppTheme.textMuted, size: 24))),
                )),
                Positioned(bottom: 2, right: 2, child: Container(padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(color: AppTheme.primary, borderRadius: BorderRadius.circular(6)),
                  child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 11))),
              ]),
            ),
          ]),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: GField(tagCtrl, 'Arete *', Icons.tag_rounded, required: true)),
            const SizedBox(width: 10),
            Expanded(child: GField(nameCtrl, 'Nombre *', Icons.pets_rounded, required: true)),
          ]),
          const SizedBox(height: 12),
          GField(breedCtrl, 'Raza *', Icons.agriculture_rounded, required: true),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: GField(weightCtrl, 'Peso (kg)', Icons.scale_rounded, keyboardType: TextInputType.number)),
            const SizedBox(width: 10),
            Expanded(child: GField(potreroCtrl, 'Potrero', Icons.grass_rounded)),
          ]),
          const SizedBox(height: 14),
          // Tipo
          const Text('Tipo', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
          const SizedBox(height: 6),
          Row(children: AnimalType.values.map((t) {
            final sel = selectedType == t;
            return Expanded(child: GestureDetector(
              onTap: () => setS(() => selectedType = t),
              child: AnimatedContainer(duration: const Duration(milliseconds: 150),
                margin: EdgeInsets.only(right: t != AnimalType.equino ? 8 : 0),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(color: sel ? AppTheme.primary.withOpacity(0.15) : AppTheme.surfaceAlt,
                  borderRadius: BorderRadius.circular(10), border: Border.all(color: sel ? AppTheme.primary : AppTheme.border)),
                child: Center(child: Text(t.name[0].toUpperCase() + t.name.substring(1), style: TextStyle(color: sel ? AppTheme.primary : AppTheme.textMuted, fontSize: 12, fontWeight: FontWeight.w600))),
              ),
            ));
          }).toList()),
          const SizedBox(height: 12),
          // Sexo
          Row(children: [
            const Text('Sexo:', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
            const SizedBox(width: 12),
            for (final sx in [('hembra','Hembra',AppTheme.purple), ('macho','Macho',AppTheme.primary)])
              GestureDetector(
                onTap: () => setS(() => selectedSex = sx.$1),
                child: AnimatedContainer(duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(color: selectedSex == sx.$1 ? sx.$3.withOpacity(0.15) : AppTheme.surfaceAlt,
                    borderRadius: BorderRadius.circular(20), border: Border.all(color: selectedSex == sx.$1 ? sx.$3 : AppTheme.border)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(sx.$1 == 'hembra' ? Icons.female_rounded : Icons.male_rounded, size: 14, color: selectedSex == sx.$1 ? sx.$3 : AppTheme.textMuted),
                    const SizedBox(width: 4),
                    Text(sx.$2, style: TextStyle(color: selectedSex == sx.$1 ? sx.$3 : AppTheme.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          // Categoría
          DropdownButtonFormField<AnimalCategory>(value: selectedCategory, style: const TextStyle(color: AppTheme.textPrimary),
            decoration: const InputDecoration(labelText: 'Categoría', prefixIcon: Icon(Icons.category_rounded, size: 18)),
            items: AnimalCategory.values.map((c) {
              final tmp = Animal(id:'', tagNumber:'', name:'', type:AnimalType.bovino, breed:'', sex:'', birthDate:DateTime.now(), status:AnimalStatus.activo, category:c, createdAt:DateTime.now(), createdBy:'');
              return DropdownMenuItem(value: c, child: Text(tmp.categoryLabel));
            }).toList(),
            onChanged: (v) => setS(() => selectedCategory = v!)),
          const SizedBox(height: 12),
          // Estado
          DropdownButtonFormField<AnimalStatus>(value: selectedStatus, style: const TextStyle(color: AppTheme.textPrimary),
            decoration: const InputDecoration(labelText: 'Estado', prefixIcon: Icon(Icons.info_rounded, size: 18)),
            items: AnimalStatus.values.map((s) {
              final tmp = Animal(id:'', tagNumber:'', name:'', type:AnimalType.bovino, breed:'', sex:'', birthDate:DateTime.now(), status:s, createdAt:DateTime.now(), createdBy:'');
              return DropdownMenuItem(value: s, child: Text(tmp.statusLabel));
            }).toList(),
            onChanged: (v) => setS(() => selectedStatus = v!)),
          const SizedBox(height: 12),
          GDatePicker(date: birthDate, label: 'Fecha de nacimiento', onTap: () async {
            final d = await _pickDate(ctx, birthDate, first: DateTime(2000));
            if (d != null) setS(() => birthDate = d);
          }),
          const SizedBox(height: 12),
          GField(notesCtrl, 'Observaciones (opcional)', Icons.notes_rounded, maxLines: 2),
          const SizedBox(height: 24),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final id = isEdit ? animal.id : _id();
              final newAnimal = Animal(id: id, tagNumber: tagCtrl.text.trim(), name: nameCtrl.text.trim(),
                  type: selectedType, breed: breedCtrl.text.trim(), sex: selectedSex, birthDate: birthDate,
                  status: selectedStatus, category: selectedCategory,
                  weight: double.tryParse(weightCtrl.text) ?? 0,
                  potrero: potreroCtrl.text.trim().isEmpty ? null : potreroCtrl.text.trim(),
                  notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
                  photoUrl: existingPhotoUrl, createdAt: isEdit ? animal.createdAt : DateTime.now(), createdBy: '');
              try {
                if (isEdit) await _svc.update(newAnimal, photoFile: pickedImage);
                else await _svc.save(newAnimal, photoFile: pickedImage);
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(isEdit ? 'Animal actualizado' : 'Animal registrado')));
              } catch (e) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: AppTheme.red));
              }
            },
            child: Text(isEdit ? 'Actualizar animal' : 'Registrar animal'),
          )),
        ]))),
      )),
    );
  }

  Future<void> _confirmDelete(BuildContext ctx, Animal a) async {
    final ok = await showDialog<bool>(context: ctx, builder: (c) => AlertDialog(
      title: const Text('Eliminar animal'),
      content: Text('¿Eliminar a ${a.name} (${a.tagNumber})? No se puede deshacer.'),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AppTheme.red), onPressed: () => Navigator.pop(c, true), child: const Text('Eliminar'))],
    ));
    if (ok == true) {
      await _svc.delete(a.id);
      if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Animal eliminado')));
    }
  }
}

Future<DateTime?> _pickDate(BuildContext ctx, DateTime initial, {DateTime? first, DateTime? last}) =>
    showDatePicker(context: ctx, initialDate: initial,
      firstDate: first ?? DateTime(2000), lastDate: last ?? DateTime.now(),
      builder: (c, child) => Theme(data: Theme.of(c).copyWith(
        colorScheme: const ColorScheme.dark(primary: AppTheme.primary, surface: AppTheme.surfaceAlt)), child: child!));

String _id() => DateTime.now().millisecondsSinceEpoch.toString();
