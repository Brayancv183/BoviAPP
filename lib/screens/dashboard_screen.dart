import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import '../services/all_services.dart';

class DashboardScreen extends StatefulWidget {
  final AppUser user;
  const DashboardScreen({super.key, required this.user});
  @override State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with AutomaticKeepAliveClientMixin {
  @override bool get wantKeepAlive => true;

  final _prod = ProduccionService();
  final _fin  = FinanzaService();
  final _san  = SanidadService();
  final _rep  = ReproduccionService();
  final _anim = AnimalService();

  bool _loading = true;
  double _totalHoy = 0, _totalMes = 0;
  int _totalAnimales = 0, _animalesActivos = 0;
  List<Map<String,dynamic>> _milkDays = [];
  List<Map<String,dynamic>> _finMonths = [];
  List<HealthEvent> _alerts = [];
  List<ReproduccionEvent> _partosProx = [];
  Map<String,double> _finSummary = {};
  int _insumosLowStock = 0;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);
    final now = DateTime.now();
    final startMonth = DateTime(now.year, now.month, 1);
    try {
      final results = await Future.wait([
        _prod.totalForDate(now),
        _prod.dailyTotals(days: 7),
        _fin.monthlySummary(),
        _san.upcomingVaccines(days: 14),
        _fin.summary(startMonth, now),
        _rep.partosProximos(days: 30),
        _anim.statusCounts(),
      ]);
      if (!mounted) return;
      final statusCounts = results[6] as Map<String,int>;
      setState(() {
        _totalHoy    = results[0] as double;
        _milkDays    = results[1] as List<Map<String,dynamic>>;
        _finMonths   = results[2] as List<Map<String,dynamic>>;
        _alerts      = results[3] as List<HealthEvent>;
        _finSummary  = results[4] as Map<String,double>;
        _partosProx  = results[5] as List<ReproduccionEvent>;
        _totalAnimales = statusCounts.values.fold(0, (s, v) => s + (v > 0 ? v : 0)) ~/ 2;
        _animalesActivos = statusCounts['activo'] ?? 0;
        _totalMes = (_milkDays..toList()).fold(0.0, (s, d) => s + (d['liters'] as double));
        _loading = false;
      });
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppTheme.primary, strokeWidth: 2));
    final fmt = NumberFormat('#,##0', 'es_CO');
    final ing = _finSummary['ingresos'] ?? 0;
    final gas = _finSummary['gastos'] ?? 0;
    final bal = _finSummary['balance'] ?? 0;

    return RefreshIndicator(
      onRefresh: _load, color: AppTheme.primary,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          _headerCard(),
          const SizedBox(height: 20),

          // KPI grid 2x2
          Row(children: [
            Expanded(child: KpiCard(label: 'Ingresos del mes', value: '\$${fmt.format(ing)}',
                icon: Icons.arrow_upward_rounded, color: AppTheme.green, delta: 'Mes actual')),
            const SizedBox(width: 10),
            Expanded(child: KpiCard(label: 'Gastos del mes', value: '\$${fmt.format(gas)}',
                icon: Icons.arrow_downward_rounded, color: AppTheme.red, delta: 'Mes actual', positive: false)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: KpiCard(label: 'Animales activos', value: '$_animalesActivos',
                icon: Icons.pets_rounded, color: AppTheme.primary, sub: 'Total: $_totalAnimales')),
            const SizedBox(width: 10),
            Expanded(child: KpiCard(label: 'Producción hoy', value: '${_totalHoy.toStringAsFixed(1)} L',
                icon: Icons.water_drop_rounded, color: AppTheme.cyan, sub: '${_totalMes.toStringAsFixed(0)} L este mes')),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: KpiCard(label: 'Balance neto', value: '\$${fmt.format(bal)}',
                icon: Icons.account_balance_wallet_rounded,
                color: bal >= 0 ? AppTheme.green : AppTheme.red,
                delta: bal >= 0 ? 'Positivo' : 'Negativo', positive: bal >= 0)),
            const SizedBox(width: 10),
            Expanded(child: KpiCard(label: 'Alertas activas', value: '${_alerts.length}',
                icon: Icons.notifications_active_rounded, color: AppTheme.amber,
                sub: _partosProx.isNotEmpty ? '${_partosProx.length} partos próximos' : 'Sin partos próximos')),
          ]),
          const SizedBox(height: 28),

          SecHeader(title: 'Producción de leche — 7 días'),
          const SizedBox(height: 12),
          GCard(child: _milkChart()),
          const SizedBox(height: 24),

          SecHeader(title: 'Ingresos vs Gastos — 6 meses'),
          const SizedBox(height: 12),
          GCard(child: _financeChart()),
          const SizedBox(height: 24),

          if (_alerts.isNotEmpty) ...[
            SecHeader(title: 'Alertas sanitarias', action: 'Ver todas'),
            const SizedBox(height: 12),
            ..._alerts.take(5).map(_alertTile),
            const SizedBox(height: 20),
          ],

          if (_partosProx.isNotEmpty) ...[
            SecHeader(title: 'Partos próximos — 30 días'),
            const SizedBox(height: 12),
            ..._partosProx.take(3).map(_partoTile),
          ],
        ],
      ),
    );
  }

  Widget _headerCard() {
    final hour = DateTime.now().hour;
    final greet = hour < 12 ? 'Buenos días' : hour < 18 ? 'Buenas tardes' : 'Buenas noches';
    return GCard(
      gradient: const LinearGradient(colors: [Color(0xFF1D4ED8), Color(0xFF1E40AF), Color(0xFF1D2E5E)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      border: Border.all(color: AppTheme.primary.withOpacity(0.3)),
      padding: const EdgeInsets.all(20),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(greet, style: const TextStyle(color: Colors.white60, fontSize: 13)),
          const SizedBox(height: 2),
          Text(widget.user.name, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
            child: Text(widget.user.roleLabel, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ])),
        Container(
          width: 52, height: 52,
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withOpacity(0.2))),
          child: Center(child: Text(widget.user.name.isNotEmpty ? widget.user.name[0].toUpperCase() : 'A',
              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700))),
        ),
      ]),
    );
  }

  Widget _milkChart() {
    if (_milkDays.isEmpty) return const SizedBox(height: 80, child: Center(child: Text('Sin datos de producción', style: TextStyle(color: AppTheme.textMuted, fontSize: 13))));
    final maxVal = _milkDays.fold(0.0, (m, d) => (d['liters'] as double) > m ? d['liters'] as double : m);
    final safeMax = maxVal == 0 ? 1.0 : maxVal;
    final total7 = _milkDays.fold(0.0, (s, d) => s + (d['liters'] as double));

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(Icons.water_drop_rounded, color: AppTheme.cyan, size: 14),
        const SizedBox(width: 6),
        Text('${total7.toStringAsFixed(0)} L en 7 días', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
        const Spacer(),
        Text('Prom: ${(total7 / 7).toStringAsFixed(1)} L/día', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
      ]),
      const SizedBox(height: 16),
      SizedBox(height: 110, child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: _milkDays.map((d) {
          final liters = d['liters'] as double;
          final ratio = liters / safeMax;
          final date = d['date'] as DateTime;
          final isToday = DateFormat('yyyyMMdd').format(date) == DateFormat('yyyyMMdd').format(DateTime.now());
          return Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
            if (liters > 0) Text(liters.toStringAsFixed(0), style: const TextStyle(color: AppTheme.textSecondary, fontSize: 8)),
            const SizedBox(height: 3),
            Expanded(child: Align(alignment: Alignment.bottomCenter,
              child: Container(
                width: double.infinity, margin: const EdgeInsets.symmetric(horizontal: 3),
                height: (88 * ratio).clamp(4, 88),
                decoration: BoxDecoration(
                  color: isToday ? AppTheme.primary : AppTheme.cyan.withOpacity(0.4),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                  border: isToday ? Border.all(color: AppTheme.primary.withOpacity(0.6), width: 0.8) : null,
                ),
              ),
            )),
            const SizedBox(height: 5),
            Text(DateFormat('E', 'es').format(date).substring(0, 2),
                style: TextStyle(color: isToday ? AppTheme.primary : AppTheme.textMuted, fontSize: 10, fontWeight: isToday ? FontWeight.w700 : FontWeight.w400)),
          ]));
        }).toList(),
      )),
    ]);
  }

  Widget _financeChart() {
    if (_finMonths.isEmpty) return const SizedBox(height: 80, child: Center(child: Text('Sin datos financieros', style: TextStyle(color: AppTheme.textMuted, fontSize: 13))));
    final maxVal = _finMonths.fold(0.0, (m, d) {
      return [(d['income'] as double), (d['expense'] as double), m].reduce((a, b) => a > b ? a : b);
    });
    final safeMax = maxVal == 0 ? 1.0 : maxVal;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        _legendDot(AppTheme.green, 'Ingresos'),
        const SizedBox(width: 16),
        _legendDot(AppTheme.red.withOpacity(0.7), 'Gastos'),
      ]),
      const SizedBox(height: 16),
      SizedBox(height: 110, child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: _finMonths.map((d) {
          final incH = ((d['income'] as double) / safeMax * 88).clamp(3.0, 88.0);
          final expH = ((d['expense'] as double) / safeMax * 88).clamp(3.0, 88.0);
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

  Widget _bar(double h, Color c) => Container(width: 11, height: h,
    decoration: BoxDecoration(color: c, borderRadius: const BorderRadius.vertical(top: Radius.circular(4))));

  Widget _legendDot(Color c, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 8, height: 8, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2))),
    const SizedBox(width: 5),
    Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
  ]);

  Widget _alertTile(HealthEvent e) {
    final days = e.daysUntilNext;
    final urgent = days <= 3;
    final color = urgent ? AppTheme.red : AppTheme.amber;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: color.withOpacity(0.07), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.2))),
      child: Row(children: [
        Icon(Icons.medical_services_rounded, color: color, size: 18),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(e.description, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
          Text('${e.productName} · ${e.vetName}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
        ])),
        GBadge(label: '$days días', color: color),
      ]),
    );
  }

  Widget _partoTile(ReproduccionEvent e) {
    final days = e.fechaParto != null ? e.fechaParto!.difference(DateTime.now()).inDays : 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppTheme.purple.withOpacity(0.07), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.purple.withOpacity(0.2))),
      child: Row(children: [
        Icon(Icons.child_care_rounded, color: AppTheme.purple, size: 18),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Parto esperado', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
          Text('${e.observaciones ?? 'Sin observaciones'} · Animal: ${e.animalId.substring(0, 6)}…', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
        ])),
        GBadge(label: '$days días', color: AppTheme.purple),
      ]),
    );
  }
}
