import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'models.dart';
import 'theme/app_theme.dart';
import 'services/all_services.dart';
import 'screens/dashboard_screen.dart';
import 'screens/animales_screen.dart';
import 'screens/produccion_screen.dart';
import 'screens/sanidad_screen.dart';
import 'screens/alimentacion_screen.dart';
import 'screens/finanzas_screen.dart';
import 'screens/reproduccion_poteros_screen.dart';
import 'login_page.dart';

class AdminConsole extends StatefulWidget {
  const AdminConsole({super.key});
  @override State<AdminConsole> createState() => _AdminConsoleState();
}

class _AdminConsoleState extends State<AdminConsole> with TickerProviderStateMixin {
  int _selectedIndex = 0;
  AppUser? _currentUser;
  bool _loadingUser = true;

  late final AnimationController _fadeCtrl;
  late final Animation<double> _fadeAnim;

  // Nav items: (icon filled, icon outline, label, color)
  static const _navItems = [
    (Icons.dashboard_rounded,          Icons.dashboard_outlined,            'Inicio',      AppTheme.primary),
    (Icons.pets_rounded,               Icons.pets_outlined,                 'Animales',    AppTheme.green),
    (Icons.water_drop_rounded,         Icons.water_drop_outlined,           'Leche',       AppTheme.cyan),
    (Icons.health_and_safety_rounded,  Icons.health_and_safety_outlined,    'Sanidad',     AppTheme.red),
    (Icons.grass_rounded,              Icons.grass_outlined,                'Alimento',    AppTheme.amber),
    (Icons.account_balance_wallet_rounded, Icons.account_balance_wallet_outlined, 'Finanzas', AppTheme.green),
    (Icons.child_care_rounded,         Icons.child_care_outlined,           'Reprod.',     AppTheme.purple),
    (Icons.landscape_rounded,          Icons.landscape_outlined,            'Potreros',    AppTheme.teal),
  ];

  static const _titles = [
    'Dashboard', 'Inventario', 'Producción de leche', 'Sanidad animal',
    'Alimentación', 'Finanzas', 'Reproducción', 'Potreros',
  ];

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeIn);
    _loadUser();
  }

  @override
  void dispose() { _fadeCtrl.dispose(); super.dispose(); }

  Future<void> _loadUser() async {
    final user = await AuthService().getCurrentUser();
    setState(() { _currentUser = user; _loadingUser = false; });
    _fadeCtrl.forward();
  }

  void _changePage(int i) {
    if (i == _selectedIndex) return;
    HapticFeedback.selectionClick();
    _fadeCtrl.reverse().then((_) {
      if (mounted) { setState(() => _selectedIndex = i); _fadeCtrl.forward(); }
    });
  }

  List<Widget> get _pages => [
    DashboardScreen(user: _currentUser!),
    AnimalesScreen(user: _currentUser!),
    ProduccionScreen(user: _currentUser!),
    SanidadScreen(user: _currentUser!),
    AlimentacionScreen(user: _currentUser!),
    FinanzasScreen(user: _currentUser!),
    ReproduccionScreen(user: _currentUser!),
    PotrerosScreen(user: _currentUser!),
  ];

  @override
  Widget build(BuildContext context) {
    if (_loadingUser) return const Scaffold(backgroundColor: AppTheme.bg,
        body: Center(child: CircularProgressIndicator(color: AppTheme.primary, strokeWidth: 2)));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: AppTheme.surface,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppTheme.bg,
        appBar: _buildAppBar(),
        drawer: _buildDrawer(),
        body: FadeTransition(opacity: _fadeAnim, child: _pages[_selectedIndex]),
        bottomNavigationBar: _buildBottomNav(),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() => AppBar(
    backgroundColor: AppTheme.surface,
    elevation: 0,
    shadowColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    bottom: PreferredSize(preferredSize: const Size.fromHeight(0.8),
      child: Container(height: 0.8, color: AppTheme.border)),
    leading: Builder(builder: (ctx) => GestureDetector(
      onTap: () => Scaffold.of(ctx).openDrawer(),
      child: Container(margin: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: AppTheme.surfaceAlt, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.border)),
        child: const Icon(Icons.menu_rounded, color: AppTheme.textPrimary, size: 20)),
    )),
    title: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(_titles[_selectedIndex],
          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
      Text('Finca El Paraíso', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11, height: 1.2)),
    ]),
    actions: [
      // Notifications
      Builder(builder: (ctx) => GestureDetector(
        onTap: () => _showNotifications(ctx),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 10),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: AppTheme.surfaceAlt, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.border)),
          child: Stack(clipBehavior: Clip.none, children: [
            const Icon(Icons.notifications_outlined, color: AppTheme.textSecondary, size: 20),
            Positioned(top: -2, right: -2, child: Container(width: 8, height: 8,
              decoration: const BoxDecoration(color: AppTheme.red, shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 3)]))),
          ]),
        ),
      )),
      const SizedBox(width: 8),
      // Avatar
      GestureDetector(
        onTap: () => _showProfile(),
        child: Container(
          margin: const EdgeInsets.only(right: 14, top: 10, bottom: 10),
          width: 38, height: 38,
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(child: Text(
            _currentUser?.name.isNotEmpty == true ? _currentUser!.name[0].toUpperCase() : 'U',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
          )),
        ),
      ),
    ],
  );

  Widget _buildBottomNav() {
    // Show first 5 in bottom nav, rest in drawer
    final visibleItems = _navItems.sublist(0, 5);
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(top: BorderSide(color: AppTheme.border, width: 0.8)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(children: List.generate(visibleItems.length, (i) {
            final item = visibleItems[i];
            final selected = _selectedIndex == i;
            return Expanded(child: GestureDetector(
              onTap: () => _changePage(i),
              behavior: HitTestBehavior.opaque,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                  decoration: BoxDecoration(
                    color: selected ? item.$4.withOpacity(0.12) : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(selected ? item.$1 : item.$2, color: selected ? item.$4 : AppTheme.textMuted, size: 22),
                ),
                const SizedBox(height: 2),
                Text(item.$3, style: TextStyle(
                  color: selected ? item.$4 : AppTheme.textMuted,
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                )),
              ]),
            ));
          })),
        ),
      ),
    );
  }

  Widget _buildDrawer() => Drawer(
    backgroundColor: AppTheme.surface,
    child: SafeArea(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Profile header
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [Color(0xFF0D2040), Color(0xFF1A3060)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          border: Border(bottom: BorderSide(color: AppTheme.border)),
        ),
        child: Row(children: [
          Container(width: 52, height: 52,
            decoration: BoxDecoration(gradient: AppTheme.primaryGradient, borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: AppTheme.primary.withOpacity(0.3), blurRadius: 10)]),
            child: Center(child: Text(_currentUser?.name.isNotEmpty == true ? _currentUser!.name[0].toUpperCase() : 'U',
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)))),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_currentUser?.name ?? 'Usuario', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
            Text(_currentUser?.email ?? '', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12), overflow: TextOverflow.ellipsis),
            const SizedBox(height: 6),
            GBadge(label: _currentUser?.roleLabel ?? '', color: AppTheme.primary, fontSize: 10),
          ])),
        ]),
      ),

      // Nav sections
      Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 0), children: [
        _drawerSection('PRINCIPAL'),
        _drawerItem(0, _navItems[0]),
        _drawerItem(1, _navItems[1]),
        _drawerSection('PRODUCCIÓN'),
        _drawerItem(2, _navItems[2]),
        _drawerItem(3, _navItems[3]),
        _drawerItem(4, _navItems[4]),
        _drawerSection('GESTIÓN'),
        _drawerItem(5, _navItems[5]),
        _drawerItem(6, _navItems[6]),
        _drawerItem(7, _navItems[7]),
      ])),

      // Bottom actions
      Container(
        padding: const EdgeInsets.all(12),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppTheme.border))),
        child: Column(children: [
          // Finca info
          GCard(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), child: Row(children: [
            Container(width: 36, height: 36,
              decoration: BoxDecoration(color: AppTheme.green.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.location_on_rounded, color: AppTheme.green, size: 18)),
            const SizedBox(width: 10),
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Finca El Paraíso', style: TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
              Text('Huila, Colombia', style: TextStyle(color: AppTheme.textMuted, fontSize: 11)),
            ])),
          ])),
          const SizedBox(height: 8),
          // Logout
          GestureDetector(
            onTap: _logout,
            child: Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(color: AppTheme.red.withOpacity(0.08), borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.red.withOpacity(0.2))),
              child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.logout_rounded, color: AppTheme.red, size: 18),
                SizedBox(width: 8),
                Text('Cerrar sesión', style: TextStyle(color: AppTheme.red, fontSize: 14, fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
        ]),
      ),
    ])),
  );

  Widget _drawerSection(String label) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 6),
    child: Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.2)),
  );

  Widget _drawerItem(int index, (IconData, IconData, String, Color) item) {
    final selected = _selectedIndex == index;
    return GestureDetector(
      onTap: () { Navigator.pop(context); _changePage(index); },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 2),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? item.$4.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? item.$4.withOpacity(0.25) : Colors.transparent),
        ),
        child: Row(children: [
          Icon(selected ? item.$1 : item.$2, color: selected ? item.$4 : AppTheme.textSecondary, size: 19),
          const SizedBox(width: 12),
          Expanded(child: Text(item.$3, style: TextStyle(color: selected ? item.$4 : AppTheme.textSecondary,
              fontSize: 14, fontWeight: selected ? FontWeight.w600 : FontWeight.w400))),
          if (selected) Container(width: 6, height: 6, decoration: BoxDecoration(color: item.$4, shape: BoxShape.circle)),
        ]),
      ),
    );
  }

  void _showNotifications(BuildContext ctx) {
    showModalBottomSheet(context: ctx, backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SheetHandle(),
          const SizedBox(height: 16),
          const Text('Notificaciones', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          _notifTile(Icons.medical_services_rounded, 'Vacuna aftosa pendiente', 'Arete A-0876 · Vence en 3 días', AppTheme.red),
          _notifTile(Icons.child_care_rounded, 'Parto próximo — Bonita', 'Estimado en 12 días', AppTheme.purple),
          _notifTile(Icons.grass_rounded, 'Potrero P-2 al 90%', 'Capacidad casi al límite, rotar ganado', AppTheme.amber),
          _notifTile(Icons.inventory_2_rounded, 'Stock bajo: Ivermectina', '2 unidades restantes (mín: 5)', AppTheme.red),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  Widget _notifTile(IconData icon, String title, String sub, Color color) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: color.withOpacity(0.07), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.2))),
    child: Row(children: [
      Icon(icon, color: color, size: 18),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
        Text(sub, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
      ])),
    ]),
  );

  void _showProfile() {
    showModalBottomSheet(context: context, backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SheetHandle(),
          const SizedBox(height: 20),
          Container(width: 72, height: 72,
            decoration: BoxDecoration(gradient: AppTheme.primaryGradient, borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: AppTheme.primary.withOpacity(0.35), blurRadius: 18, offset: const Offset(0, 6))]),
            child: Center(child: Text(
              _currentUser?.name.isNotEmpty == true ? _currentUser!.name[0].toUpperCase() : 'U',
              style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700)))),
          const SizedBox(height: 14),
          Text(_currentUser?.name ?? '', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
          const SizedBox(height: 4),
          Text(_currentUser?.email ?? '', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
          const SizedBox(height: 10),
          GBadge(label: _currentUser?.roleLabel ?? '', color: AppTheme.primary),
          const SizedBox(height: 24),
          GCard(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), child: Row(children: [
            const Icon(Icons.location_on_rounded, color: AppTheme.green, size: 18),
            const SizedBox(width: 10),
            const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Finca El Paraíso', style: TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
              Text('Neiva, Huila · Colombia', style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
            ]),
          ])),
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: OutlinedButton.icon(
            icon: const Icon(Icons.logout_rounded, color: AppTheme.red, size: 18),
            label: const Text('Cerrar sesión', style: TextStyle(color: AppTheme.red, fontWeight: FontWeight.w600)),
            style: OutlinedButton.styleFrom(side: const BorderSide(color: AppTheme.red), padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () { Navigator.pop(ctx); _logout(); },
          )),
        ]),
      ),
    );
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('Cerrar sesión'),
      content: const Text('¿Estás seguro de que quieres cerrar sesión?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AppTheme.red),
          onPressed: () => Navigator.pop(c, true), child: const Text('Cerrar sesión')),
      ],
    ));
    if (ok == true) {
      await AuthService().signOut();
      if (mounted) Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginPage()));
    }
  }
}
