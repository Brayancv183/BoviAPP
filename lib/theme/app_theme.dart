import 'package:flutter/material.dart';

class AppTheme {
  // ─── Core palette ─────────────────────────────────────────────
  static const Color bg          = Color(0xFF0A0F1E);
  static const Color bgAlt       = Color(0xFF0E1628);
  static const Color surface     = Color(0xFF111827);
  static const Color surfaceAlt  = Color(0xFF1C2A3A);
  static const Color card        = Color(0xFF141F2E);
  static const Color cardHover   = Color(0xFF1A2840);
  static const Color border      = Color(0xFF1E2E42);
  static const Color borderLight = Color(0xFF263349);

  static const Color primary     = Color(0xFF3B82F6); // blue-500
  static const Color primaryDark = Color(0xFF2563EB); // blue-600
  static const Color primaryGlow = Color(0xFF1D4ED8); // blue-700
  static const Color green       = Color(0xFF10B981); // emerald-500
  static const Color greenDark   = Color(0xFF059669);
  static const Color amber       = Color(0xFFF59E0B);
  static const Color amberDark   = Color(0xFFD97706);
  static const Color red         = Color(0xFFEF4444);
  static const Color redDark     = Color(0xFFDC2626);
  static const Color purple      = Color(0xFF8B5CF6);
  static const Color cyan        = Color(0xFF06B6D4);
  static const Color indigo      = Color(0xFF6366F1);
  static const Color teal        = Color(0xFF14B8A6);
  static const Color orange      = Color(0xFFF97316);

  static const Color textPrimary   = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted     = Color(0xFF4B5563);
  static const Color textHint      = Color(0xFF374151);

  // ─── Gradients ────────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF1D4ED8), Color(0xFF3B82F6)],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );
  static const LinearGradient greenGradient = LinearGradient(
    colors: [Color(0xFF059669), Color(0xFF10B981)],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );
  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF141F2E), Color(0xFF1C2A3A)],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );
  static const LinearGradient bgGradient = LinearGradient(
    colors: [Color(0xFF0A0F1E), Color(0xFF0E1628)],
    begin: Alignment.topCenter, end: Alignment.bottomCenter,
  );

  // ─── ThemeData ────────────────────────────────────────────────
  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: bg,
    fontFamily: 'SF Pro Display',
    colorScheme: const ColorScheme.dark(
      primary: primary, secondary: green, surface: surface,
      error: red, onPrimary: Colors.white, onSurface: textPrimary,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: surface, elevation: 0,
      scrolledUnderElevation: 0, centerTitle: false,
      titleTextStyle: TextStyle(color: textPrimary, fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -0.4),
      iconTheme: IconThemeData(color: textPrimary),
    ),
    cardTheme: CardThemeData(
      color: card, elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: border, width: 0.8)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: surfaceAlt,
      labelStyle: const TextStyle(color: textSecondary, fontSize: 14),
      hintStyle: const TextStyle(color: textMuted, fontSize: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: primary, width: 1.5)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: red)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: red, width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      prefixIconColor: textMuted,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary, foregroundColor: Colors.white, elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, letterSpacing: 0.2),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: primary),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: const TextStyle(color: textPrimary, fontSize: 17, fontWeight: FontWeight.w700),
      contentTextStyle: const TextStyle(color: textSecondary, fontSize: 14),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: surfaceAlt,
      contentTextStyle: const TextStyle(color: textPrimary),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      behavior: SnackBarBehavior.floating,
    ),
    dividerTheme: const DividerThemeData(color: border, thickness: 0.8),
    popupMenuTheme: PopupMenuThemeData(
      color: surfaceAlt,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: border)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: surfaceAlt, side: const BorderSide(color: border),
      labelStyle: const TextStyle(color: textSecondary, fontSize: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    listTileTheme: const ListTileThemeData(
      tileColor: Colors.transparent,
      iconColor: textSecondary,
      textColor: textPrimary,
    ),
  );
}

// ─── Reusable Components ─────────────────────────────────────
class GCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Color? color;
  final LinearGradient? gradient;
  final Border? border;
  const GCard({super.key, required this.child, this.padding, this.onTap, this.color, this.gradient, this.border});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: gradient == null ? (color ?? AppTheme.card) : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(16),
        border: border ?? Border.all(color: AppTheme.border, width: 0.8),
      ),
      child: child,
    ),
  );
}

class KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? delta;
  final bool positive;
  final String? sub;
  const KpiCard({super.key, required this.label, required this.value, required this.icon, required this.color, this.delta, this.positive = true, this.sub});

  @override
  Widget build(BuildContext context) => GCard(
    padding: const EdgeInsets.all(16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 18),
        ),
        const Spacer(),
        if (delta != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: (positive ? AppTheme.green : AppTheme.red).withOpacity(0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(delta!, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: positive ? AppTheme.green : AppTheme.red)),
          ),
      ]),
      const SizedBox(height: 14),
      Text(value, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
      const SizedBox(height: 3),
      Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.w500)),
      if (sub != null) ...[const SizedBox(height: 2), Text(sub!, style: const TextStyle(color: AppTheme.textMuted, fontSize: 10))],
    ]),
  );
}

class SecHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final Widget? trailing;
  const SecHeader({super.key, required this.title, this.action, this.onAction, this.trailing});

  @override
  Widget build(BuildContext context) => Row(children: [
    Text(title, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
    const Spacer(),
    if (trailing != null) trailing!,
    if (action != null) GestureDetector(
      onTap: onAction,
      child: Text(action!, style: const TextStyle(color: AppTheme.primary, fontSize: 13, fontWeight: FontWeight.w600)),
    ),
  ]);
}

class GBadge extends StatelessWidget {
  final String label;
  final Color color;
  final double fontSize;
  const GBadge({super.key, required this.label, required this.color, this.fontSize = 11});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: color.withOpacity(0.13),
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: color.withOpacity(0.25), width: 0.7),
    ),
    child: Text(label, style: TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.w600)),
  );
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  final Color? color;
  final bool small;
  const PrimaryButton({super.key, required this.label, this.icon, required this.onTap, this.color, this.small = false});

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppTheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: small ? const EdgeInsets.symmetric(horizontal: 14, vertical: 9) : const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [BoxShadow(color: c.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, color: Colors.white, size: small ? 15 : 17), const SizedBox(width: 7)],
          Text(label, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: small ? 12 : 14)),
        ]),
      ),
    );
  }
}

class GDivider extends StatelessWidget {
  const GDivider({super.key});
  @override
  Widget build(BuildContext context) => Container(height: 0.8, color: AppTheme.border, margin: const EdgeInsets.symmetric(vertical: 12));
}

// ─── Bottom sheet handle ─────────────────────────────────────
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(color: AppTheme.border, borderRadius: BorderRadius.circular(2))),
  );
}

// ─── Field builder helper ─────────────────────────────────────
class GField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool required;
  final TextInputType? keyboardType;
  final int maxLines;
  final String? Function(String?)? validator;
  const GField(this.controller, this.label, this.icon, {super.key, this.required = false, this.keyboardType, this.maxLines = 1, this.validator});

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller, keyboardType: keyboardType, maxLines: maxLines,
    style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
    decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon, size: 18)),
    validator: validator ?? (required ? (v) => (v == null || v.isEmpty) ? 'Campo requerido' : null : null),
  );
}

// ─── Date picker tile ────────────────────────────────────────
class GDatePicker extends StatelessWidget {
  final DateTime? date;
  final String label;
  final VoidCallback onTap;
  const GDatePicker({super.key, required this.date, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(color: AppTheme.surfaceAlt, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.border)),
      child: Row(children: [
        const Icon(Icons.calendar_month_rounded, size: 18, color: AppTheme.textMuted),
        const SizedBox(width: 12),
        Expanded(child: Text(
          date != null ? '$label: ${_fmt(date!)}' : label,
          style: TextStyle(color: date != null ? AppTheme.textPrimary : AppTheme.textMuted, fontSize: 14),
        )),
        const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted, size: 18),
      ]),
    ),
  );

  String _fmt(DateTime d) => '${d.day.toString().padLeft(2,'0')}/${d.month.toString().padLeft(2,'0')}/${d.year}';
}
