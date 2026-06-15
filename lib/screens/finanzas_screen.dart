import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import '../services/all_services.dart';

class FinanzasScreen extends StatefulWidget {
  final AppUser user;
  const FinanzasScreen({super.key, required this.user});
  @override State<FinanzasScreen> createState() => _FinanzasScreenState();
}

class _FinanzasScreenState extends State<FinanzasScreen> with SingleTickerProviderStateMixin {
  final _svc     = FinanzaService();
  final _animSvc = AnimalService();
  late TabController _tabs;

  Map<String, double> _summary = {};
  Map<String, double> _expenseBreakdown = {};
  List<Map<String, dynamic>> _monthlyData = [];
  bool _loading = true;
  String _filterType = 'todos';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _load();
  }
  @override void dispose() { _tabs.dispose(); super.dispose(); }

  Future<void> _load() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final r = await Future.wait([
      _svc.summary(start, now),
      _svc.categoryBreakdown(start, now, TransactionType.expense),
      _svc.monthlySummary(),
    ]);
    if (mounted) setState(() {
      _summary          = r[0] as Map<String, double>;
      _expenseBreakdown = r[1] as Map<String, double>;
      _monthlyData      = r[2] as List<Map<String, dynamic>>;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0', 'es_CO');
    final ing = _summary['ingresos'] ?? 0;
    final gas = _summary['gastos']   ?? 0;
    final bal = _summary['balance']  ?? 0;
    final margen = ing > 0 ? bal / ing * 100 : 0.0;

    return Column(children: [
      if (_loading) const Expanded(child: Center(child: CircularProgressIndicator(color: AppTheme.primary, strokeWidth: 2)))
      else ...[
        Expanded(child: CustomScrollView(slivers: [
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Balance hero
              GCard(
                gradient: LinearGradient(
                  colors: bal >= 0
                      ? [const Color(0xFF0D2C1A), const Color(0xFF0F3D22), const Color(0xFF113322)]
                      : [const Color(0xFF2A0D0D), const Color(0xFF3D1010)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                border: Border.all(color: (bal >= 0 ? AppTheme.green : AppTheme.red).withOpacity(0.25)),
                padding: const EdgeInsets.all(18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text('Balance del mes', style: const TextStyle(color: Colors.white60, fontSize: 12)),
                    const Spacer(),
                    GBadge(label: '${margen.toStringAsFixed(1)}% margen', color: bal >= 0 ? AppTheme.green : AppTheme.red, fontSize: 10),
                  ]),
                  const SizedBox(height: 8),
                  Text('\$${fmt.format(bal)}', style: TextStyle(
                    color: bal >= 0 ? AppTheme.green : AppTheme.red,
                    fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -1,
                  )),
                  const SizedBox(height: 14),
                  Row(children: [
                    Expanded(child: _balanceCol('Ingresos', ing, AppTheme.green, Icons.arrow_upward_rounded)),
                    Container(width: 0.8, height: 36, color: Colors.white12),
                    Expanded(child: _balanceCol('Gastos', gas, AppTheme.red, Icons.arrow_downward_rounded)),
                  ]),
                ]),
              ),
              const SizedBox(height: 12),

              // 6-month chart
              GCard(padding: const EdgeInsets.all(14), child: _financeChart(fmt)),
              const SizedBox(height: 12),

              // Expense breakdown
              if (_expenseBreakdown.isNotEmpty) ...[
                GCard(padding: const EdgeInsets.all(14), child: _expenseChart()),
                const SizedBox(height: 12),
              ],

              // Filter row
              Row(children: [
                for (final f in [('todos','Todos'), ('income','Ingresos'), ('expense','Gastos')])
                  GestureDetector(
                    onTap: () => setState(() => _filterType = f.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: _filterType == f.$1 ? AppTheme.primary.withOpacity(0.15) : AppTheme.surfaceAlt,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _filterType == f.$1 ? AppTheme.primary : AppTheme.border),
                      ),
                      child: Text(f.$2, style: TextStyle(
                        color: _filterType == f.$1 ? AppTheme.primary : AppTheme.textMuted,
                        fontSize: 12, fontWeight: FontWeight.w600,
                      )),
                    ),
                  ),
                const Spacer(),
                if (widget.user.isAdmin)
                  PrimaryButton(label: 'Nuevo', icon: Icons.add_rounded, onTap: () => _showForm(context), small: true),
              ]),
              const SizedBox(height: 8),
            ]),
          )),

          // Transactions list
          StreamBuilder<List<FinanceRecord>>(
            stream: _svc.getAll(),
            builder: (ctx, snap) {
              if (!snap.hasData) return const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator(color: AppTheme.primary, strokeWidth: 2)));
              var records = snap.data!;
              if (_filterType != 'todos') records = records.where((r) => r.type.name == _filterType).toList();
              if (records.isEmpty) return SliverToBoxAdapter(child: Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.account_balance_wallet_outlined, color: AppTheme.textMuted, size: 48),
                  const SizedBox(height: 12),
                  const Text('Sin movimientos', style: TextStyle(color: AppTheme.textSecondary, fontSize: 15)),
                ])),
              ));
              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                sliver: SliverList(delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _transactionCard(ctx, records[i], fmt),
                  childCount: records.length,
                )),
              );
            },
          ),
        ])),
      ],
    ]);
  }

  Widget _balanceCol(String label, double value, Color color, IconData icon) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: Row(children: [
      Icon(icon, color: color, size: 14),
      const SizedBox(width: 6),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10)),
        Text('\$${NumberFormat('#,##0', 'es_CO').format(value)}', style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w700)),
      ]),
    ]),
  );

  Widget _financeChart(NumberFormat fmt) {
    if (_monthlyData.isEmpty) return const SizedBox(height: 80);
    final maxVal = _monthlyData.fold(0.0, (m, d) => [(d['income'] as double), (d['expense'] as double), m].reduce((a, b) => a > b ? a : b));
    final safeMax = maxVal == 0 ? 1.0 : maxVal;

    return Column(children: [
      Row(children: [
        const Text('Ingresos vs Gastos — 6 meses', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.w500)),
        const Spacer(),
        _legendDot(AppTheme.green, 'Ing.'),
        const SizedBox(width: 10),
        _legendDot(AppTheme.red.withOpacity(0.7), 'Gas.'),
      ]),
      const SizedBox(height: 14),
      SizedBox(height: 90, child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: _monthlyData.map((d) {
          final incH = ((d['income'] as double) / safeMax * 78).clamp(2.0, 78.0);
          final expH = ((d['expense'] as double) / safeMax * 78).clamp(2.0, 78.0);
          final month = d['month'] as DateTime;
          return Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
              _bar(incH, AppTheme.green),
              const SizedBox(width: 2),
              _bar(expH, AppTheme.red.withOpacity(0.7)),
            ]),
            const SizedBox(height: 5),
            Text(DateFormat('MMM', 'es').format(month), style: const TextStyle(color: AppTheme.textMuted, fontSize: 9)),
          ]));
        }).toList(),
      )),
    ]);
  }

  Widget _expenseChart() {
    final fmt = NumberFormat('#,##0', 'es_CO');
    final total = _expenseBreakdown.values.fold(0.0, (s, v) => s + v);
    final sorted = _expenseBreakdown.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final colors = [AppTheme.red, AppTheme.amber, AppTheme.purple, AppTheme.cyan, AppTheme.orange, AppTheme.indigo];

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Distribución de gastos', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.w500)),
      const SizedBox(height: 12),
      ...sorted.take(6).map((e) {
        final idx = sorted.indexOf(e);
        final pct = total > 0 ? e.value / total : 0.0;
        final color = colors[idx % colors.length];
        // Map category name to label
        final catLabel = FinanceCategory.values.firstWhere((c) => c.name == e.key, orElse: () => FinanceCategory.otros).categoryLabel;
        return Padding(padding: const EdgeInsets.only(bottom: 8), child: Column(children: [
          Row(children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 8),
            Expanded(child: Text(catLabel, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12))),
            Text('\$${fmt.format(e.value)}', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(width: 8),
            Text('${(pct * 100).toStringAsFixed(0)}%', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
          ]),
          const SizedBox(height: 4),
          ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(
            value: pct, minHeight: 4, backgroundColor: AppTheme.border, valueColor: AlwaysStoppedAnimation(color),
          )),
        ]));
      }),
    ]);
  }

  Widget _transactionCard(BuildContext ctx, FinanceRecord r, NumberFormat fmt) {
    final isIncome = r.type == TransactionType.income;
    final color = isIncome ? AppTheme.green : AppTheme.red;
    return GCard(
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        Container(width: 44, height: 44,
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
          child: Icon(isIncome ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded, color: color, size: 20)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(r.description, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
          const SizedBox(height: 3),
          Row(children: [
            GBadge(label: r.categoryLabel, color: AppTheme.textSecondary, fontSize: 10),
            const SizedBox(width: 8),
            Text(DateFormat('dd MMM yyyy', 'es').format(r.date), style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
          ]),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${isIncome ? '+' : '-'}\$${fmt.format(r.amount)}',
              style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w700)),
          if (widget.user.isAdmin) GestureDetector(
            onTap: () async { await _svc.delete(r.id); _load(); },
            child: const Padding(padding: EdgeInsets.only(top: 4), child: Icon(Icons.delete_outlined, color: AppTheme.red, size: 16)),
          ),
        ]),
      ]),
    );
  }

  Widget _bar(double h, Color c) => Container(width: 12, height: h,
    decoration: BoxDecoration(color: c, borderRadius: const BorderRadius.vertical(top: Radius.circular(4))));

  Widget _legendDot(Color c, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 7, height: 7, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2))),
    const SizedBox(width: 4),
    Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 10)),
  ]);

  Future<void> _showForm(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    var type = TransactionType.income;
    var category = FinanceCategory.otros;
    final descCtrl   = TextEditingController();
    final amountCtrl = TextEditingController();
    String? animalId;
    DateTime date = DateTime.now();
    final animals = await _animSvc.getActive().first;
    if (!context.mounted) return;

    final categoryColors = {
      FinanceCategory.leche: AppTheme.cyan, FinanceCategory.ventaAnimal: AppTheme.green,
      FinanceCategory.alimento: AppTheme.amber, FinanceCategory.veterinario: AppTheme.red,
      FinanceCategory.manoObra: AppTheme.purple, FinanceCategory.insumos: AppTheme.orange,
      FinanceCategory.otros: AppTheme.textSecondary,
    };

    await showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: SingleChildScrollView(child: Form(key: formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SheetHandle(),
          const SizedBox(height: 16),
          const Text('Movimiento financiero', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          // Income / Expense toggle
          Row(children: [
            for (final t in TransactionType.values)
              Expanded(child: GestureDetector(
                onTap: () => setS(() => type = t),
                child: AnimatedContainer(duration: const Duration(milliseconds: 180),
                  margin: EdgeInsets.only(right: t == TransactionType.income ? 8 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: type == t ? (t == TransactionType.income ? AppTheme.green : AppTheme.red).withOpacity(0.15) : AppTheme.surfaceAlt,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: type == t ? (t == TransactionType.income ? AppTheme.green : AppTheme.red) : AppTheme.border, width: type == t ? 1.5 : 0.8),
                  ),
                  child: Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(t == TransactionType.income ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                        size: 16, color: type == t ? (t == TransactionType.income ? AppTheme.green : AppTheme.red) : AppTheme.textMuted),
                    const SizedBox(width: 6),
                    Text(t == TransactionType.income ? 'Ingreso' : 'Gasto',
                        style: TextStyle(color: type == t ? (t == TransactionType.income ? AppTheme.green : AppTheme.red) : AppTheme.textMuted, fontWeight: FontWeight.w600)),
                  ])),
                ),
              )),
          ]),
          const SizedBox(height: 14),
          GField(descCtrl, 'Descripción *', Icons.description_rounded, required: true),
          const SizedBox(height: 12),
          GField(amountCtrl, 'Monto (COP) *', Icons.attach_money_rounded, required: true, keyboardType: TextInputType.number),
          const SizedBox(height: 14),
          const Text('Categoría', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: FinanceCategory.values.map((c) {
            final color = categoryColors[c] ?? AppTheme.textSecondary;
            final sel = category == c;
            final tmp = FinanceRecord(id: '', type: TransactionType.income, category: c, amount: 0, date: DateTime.now(), description: '');
            return GestureDetector(
              onTap: () => setS(() => category = c),
              child: AnimatedContainer(duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: sel ? color.withOpacity(0.15) : AppTheme.surfaceAlt,
                  borderRadius: BorderRadius.circular(20), border: Border.all(color: sel ? color : AppTheme.border, width: sel ? 1.2 : 0.8)),
                child: Text(tmp.categoryLabel, style: TextStyle(color: sel ? color : AppTheme.textMuted, fontSize: 12, fontWeight: sel ? FontWeight.w600 : FontWeight.w400)),
              ),
            );
          }).toList()),
          const SizedBox(height: 14),
          if (animals.isNotEmpty)
            DropdownButtonFormField<String>(value: animalId, style: const TextStyle(color: AppTheme.textPrimary),
              decoration: const InputDecoration(labelText: 'Animal (opcional)', prefixIcon: Icon(Icons.pets_rounded, size: 18)),
              items: [const DropdownMenuItem(value: null, child: Text('Ninguno')),
                ...animals.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} (${a.tagNumber})')))],
              onChanged: (v) => setS(() => animalId = v)),
          const SizedBox(height: 12),
          GDatePicker(date: date, label: 'Fecha', onTap: () async {
            final d = await _pickDate(ctx, date, first: DateTime(2020));
            if (d != null) setS(() => date = d);
          }),
          const SizedBox(height: 24),
          SizedBox(width: double.infinity, child: ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: type == TransactionType.income ? AppTheme.green : AppTheme.red),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              await _svc.save(FinanceRecord(id: _id(), type: type, category: category,
                  amount: double.parse(amountCtrl.text), date: date,
                  description: descCtrl.text.trim(), animalId: animalId));
              _load();
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(type == TransactionType.income ? 'Ingreso registrado' : 'Gasto registrado')));
            },
            child: Text(type == TransactionType.income ? 'Guardar ingreso' : 'Guardar gasto', style: const TextStyle(color: Colors.white)),
          )),
        ]))),
      )),
    );
  }
}

extension on FinanceCategory {
  String get categoryLabel => switch(this){ FinanceCategory.leche=>'Leche', FinanceCategory.ventaAnimal=>'Venta animal', FinanceCategory.alimento=>'Alimento', FinanceCategory.veterinario=>'Veterinario', FinanceCategory.manoObra=>'Mano de obra', FinanceCategory.insumos=>'Insumos', FinanceCategory.otros=>'Otros' };
}

Future<DateTime?> _pickDate(BuildContext ctx, DateTime initial, {DateTime? first, DateTime? last}) =>
    showDatePicker(context: ctx, initialDate: initial,
      firstDate: first ?? DateTime(2000), lastDate: last ?? DateTime.now().add(const Duration(days: 730)),
      builder: (c, child) => Theme(data: Theme.of(c).copyWith(
        colorScheme: const ColorScheme.dark(primary: AppTheme.primary, surface: AppTheme.surfaceAlt)), child: child!));

String _id() => DateTime.now().millisecondsSinceEpoch.toString();
