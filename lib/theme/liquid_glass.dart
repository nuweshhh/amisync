import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/settings_service.dart';

/// Persists and broadcasts Dark / Light mode across the app.
class ThemeController {
  static const _prefKey = 'app_theme_mode';
  static final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.dark);

  static bool get isDark => mode.value == ThemeMode.dark;

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefKey);
    mode.value = saved == 'light' ? ThemeMode.light : ThemeMode.dark;
    _applySystemUi();
  }

  static Future<void> toggle() async {
    mode.value = isDark ? ThemeMode.light : ThemeMode.dark;
    _applySystemUi();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, isDark ? 'dark' : 'light');
  }

  static void _applySystemUi() {
    final dark = isDark;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness:
        dark ? Brightness.light : Brightness.dark,
      ),
    );
  }
}

/// Adaptive Liquid Glass palette for both Dark and Light themes.
class GlassPalette {
  final bool isDark;
  final Color scaffoldBg;
  final Color accent;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color cardTint;
  final Color elevatedTint;
  final Color chipBg;
  final Color chipBorder;
  final Color modalBg;
  final Color shadowColor;

  const GlassPalette({
    required this.isDark,
    required this.scaffoldBg,
    required this.accent,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.cardTint,
    required this.elevatedTint,
    required this.chipBg,
    required this.chipBorder,
    required this.modalBg,
    required this.shadowColor,
  });

  static const dark = GlassPalette(
    isDark: true,
    scaffoldBg: Color(0xFF06080E),
    accent: Color(0xFF7CC0FF),
    textPrimary: Color(0xFFF4F7FC),
    textSecondary: Color(0xFF9AA5B8),
    textMuted: Color(0xFF636F85),
    cardTint: Color(0x14FFFFFF),
    elevatedTint: Color(0x1EFFFFFF),
    chipBg: Color(0x12FFFFFF),
    chipBorder: Color(0x24FFFFFF),
    modalBg: Color(0xE00B101E),
    shadowColor: Color(0x52000000),
  );

  static const light = GlassPalette(
    isDark: false,
    scaffoldBg: Color(0xFFEFF4FB),
    accent: Color(0xFF2563EB),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF64748B),
    cardTint: Color(0xB8FFFFFF),
    elevatedTint: Color(0xD6FFFFFF),
    chipBg: Color(0x88FFFFFF),
    chipBorder: Color(0x260F172A),
    modalBg: Color(0xEDF4F8FD),
    shadowColor: Color(0x1F1E3A5F),
  );

  static GlassPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

/// Legacy constants kept so existing tabs compile cleanly
class GlassColors {
  static const obsidian = Color(0xFF06080E);
  static const midnight = Color(0xFF0C1222);
  static const indigoGlow = Color(0xFF283593);
  static const cobaltGlow = Color(0xFF0D47A1);
  static const violetGlow = Color(0xFF3B1D60);

  static const iceAccent = Color(0xFF7CC0FF);
  static const textPrimary = Color(0xFFF4F7FC);
  static const textSecondary = Color(0xFF9AA5B8);
  static const textMuted = Color(0xFF636F85);
}

/// Atmospheric ambient background that adapts to Dark and Light Liquid Glass.
/// Atmospheric ambient background supporting 5 curated presets (including Pure Black/White).
class AmbientBackground extends StatelessWidget {
  final Widget child;
  const AmbientBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ValueListenableBuilder<String>(
      valueListenable: AppSettings.bgTheme,
      builder: (context, preset, _) {
        final isPure = preset == 'pure';
        final baseColors = _baseGradient(preset, isDark);
        final orbs = _orbColors(preset, isDark);

        return Stack(
          children: [
            RepaintBoundary(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: baseColors,
                  ),
                ),
                child: isPure
                    ? const SizedBox.expand()
                    : Stack(
                  children: [
                    Positioned(
                      top: -120,
                      left: -90,
                      child: _AmbientOrb(size: 360, color: orbs[0]),
                    ),
                    Positioned(
                      top: 220,
                      right: -130,
                      child: _AmbientOrb(size: 320, color: orbs[1]),
                    ),
                    Positioned(
                      bottom: -100,
                      left: -40,
                      child: _AmbientOrb(size: 340, color: orbs[2]),
                    ),
                  ],
                ),
              ),
            ),
            child,
          ],
        );
      },
    );
  }

  List<Color> _baseGradient(String preset, bool isDark) {
    if (preset == 'pure') {
      return isDark
          ? const [Color(0xFF000000), Color(0xFF000000)]
          : const [Color(0xFFFFFFFF), Color(0xFFF8FAFC)];
    }
    switch (preset) {
      case 'violet':
        return isDark
            ? const [Color(0xFF090612), Color(0xFF110B22), Color(0xFF170F2E)]
            : const [Color(0xFFF6F3FF), Color(0xFFEDE8FC), Color(0xFFE7E0FA)];
      case 'emerald':
        return isDark
            ? const [Color(0xFF050E0C), Color(0xFF091815), Color(0xFF0C211D)]
            : const [Color(0xFFF1FBF7), Color(0xFFE5F6EF), Color(0xFFDDF1E8)];
      case 'rose':
        return isDark
            ? const [Color(0xFF11070C), Color(0xFF1A0B13), Color(0xFF22101A)]
            : const [Color(0xFFFFF4F7), Color(0xFFFCE9EF), Color(0xFFF9E0E8)];
      default: // midnight
        return isDark
            ? const [Color(0xFF06080E), Color(0xFF090D18), Color(0xFF0C1222)]
            : const [Color(0xFFF3F7FD), Color(0xFFE9F0FA), Color(0xFFE3ECFA)];
    }
  }

  List<Color> _orbColors(String preset, bool isDark) {
    switch (preset) {
      case 'violet':
        return isDark
            ? [
          const Color(0xFF6D28D9).withValues(alpha: 0.28),
          const Color(0xFF9333EA).withValues(alpha: 0.22),
          const Color(0xFF4338CA).withValues(alpha: 0.24),
        ]
            : [
          const Color(0xFFA78BFA).withValues(alpha: 0.24),
          const Color(0xFFC084FC).withValues(alpha: 0.20),
          const Color(0xFF818CF8).withValues(alpha: 0.20),
        ];
      case 'emerald':
        return isDark
            ? [
          const Color(0xFF059669).withValues(alpha: 0.24),
          const Color(0xFF0D9488).withValues(alpha: 0.22),
          const Color(0xFF047857).withValues(alpha: 0.24),
        ]
            : [
          const Color(0xFF34D399).withValues(alpha: 0.22),
          const Color(0xFF2DD4BF).withValues(alpha: 0.20),
          const Color(0xFF6EE7B7).withValues(alpha: 0.22),
        ];
      case 'rose':
        return isDark
            ? [
          const Color(0xFFBE185D).withValues(alpha: 0.24),
          const Color(0xFFD97706).withValues(alpha: 0.18),
          const Color(0xFF9D174D).withValues(alpha: 0.24),
        ]
            : [
          const Color(0xFFF472B6).withValues(alpha: 0.22),
          const Color(0xFFFBBF24).withValues(alpha: 0.18),
          const Color(0xFFFB7185).withValues(alpha: 0.20),
        ];
      default: // midnight
        return isDark
            ? [
          GlassColors.cobaltGlow.withValues(alpha: 0.28),
          GlassColors.violetGlow.withValues(alpha: 0.24),
          GlassColors.indigoGlow.withValues(alpha: 0.26),
        ]
            : [
          const Color(0xFF60A5FA).withValues(alpha: 0.24),
          const Color(0xFFA78BFA).withValues(alpha: 0.20),
          const Color(0xFF38BDF8).withValues(alpha: 0.22),
        ];
    }
  }
}

class _AmbientOrb extends StatelessWidget {
  final double size;
  final Color color;
  const _AmbientOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0.0)],
        ),
      ),
    );
  }
}

/// Authentic Liquid Glass surface with backdrop blur and specular rim.
class LiquidGlassSurface extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final double blur;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? tint;
  final double rimOpacity;
  final bool useBlur;

  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 22,
    this.blur = 18,
    this.padding,
    this.margin,
    this.tint,
    this.rimOpacity = 0.24,
    this.useBlur = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final radius = BorderRadius.circular(borderRadius);
    final baseTint = tint ?? p.cardTint;

    // In light mode, gently lift low-alpha white tints so cards stay frosted pearl
    final effectiveTint = (!p.isDark && baseTint.a < 0.25 && baseTint.r > 0.9)
        ? p.cardTint
        : baseTint;

    Widget surface = CustomPaint(
      foregroundPainter: _SpecularRimPainter(
        borderRadius: borderRadius,
        rimOpacity: p.isDark ? rimOpacity : (rimOpacity * 2.2).clamp(0.0, 0.85),
        isDark: p.isDark,
      ),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              effectiveTint.withValues(
                  alpha: (effectiveTint.a * 1.25).clamp(0.0, 0.92)),
              effectiveTint.withValues(
                  alpha: (effectiveTint.a * 0.65).clamp(0.0, 0.82)),
            ],
          ),
        ),
        child: child,
      ),
    );

    if (useBlur) {
      surface = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: surface,
        ),
      );
    } else {
      surface = ClipRRect(borderRadius: radius, child: surface);
    }

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: p.shadowColor,
            blurRadius: p.isDark ? 24 : 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: surface,
    );
  }
}

class _SpecularRimPainter extends CustomPainter {
  final double borderRadius;
  final double rimOpacity;
  final bool isDark;

  _SpecularRimPainter({
    required this.borderRadius,
    required this.rimOpacity,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.6),
      Radius.circular(borderRadius),
    );

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0.0, 0.35, 0.7, 1.0],
        colors: isDark
            ? [
          Colors.white.withValues(alpha: (rimOpacity * 1.45).clamp(0, 1)),
          Colors.white.withValues(alpha: (rimOpacity * 0.25).clamp(0, 1)),
          Colors.white.withValues(alpha: (rimOpacity * 0.08).clamp(0, 1)),
          GlassColors.iceAccent
              .withValues(alpha: (rimOpacity * 0.65).clamp(0, 1)),
        ]
            : [
          Colors.white.withValues(alpha: 0.95),
          Colors.white.withValues(alpha: 0.45),
          const Color(0xFF94A3B8).withValues(alpha: 0.20),
          const Color(0xFF3B82F6).withValues(alpha: 0.30),
        ],
      ).createShader(rect);

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _SpecularRimPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius ||
          oldDelegate.rimOpacity != rimOpacity ||
          oldDelegate.isDark != isDark;
}

/// Floating Liquid Glass bottom navigation capsule (Dark & Light adaptive).
class LiquidGlassNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const LiquidGlassNavBar({
    super.key,
    required this.selectedIndex,
    required this.onTap,
  });

  static const _items = [
    (Icons.calendar_today_rounded, 'Routine'),
    (Icons.donut_large_rounded, 'Courses'),
    (Icons.task_alt_rounded, 'Tasks'),
    (Icons.school_rounded, 'Results'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        child: LiquidGlassSurface(
          borderRadius: 36,
          blur: 26,
          tint: p.elevatedTint,
          rimOpacity: 0.32,
          padding: const EdgeInsets.all(6),
          child: Row(
            children: List.generate(_items.length, (i) {
              final isSelected = i == selectedIndex;
              final (icon, label) = _items[i];

              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      color: isSelected
                          ? (p.isDark
                          ? Colors.white.withValues(alpha: 0.13)
                          : p.accent.withValues(alpha: 0.12))
                          : null,
                      border: isSelected
                          ? Border.all(
                        color: p.isDark
                            ? Colors.white.withValues(alpha: 0.18)
                            : p.accent.withValues(alpha: 0.25),
                        width: 0.9,
                      )
                          : null,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          icon,
                          size: 21,
                          color: isSelected ? p.accent : p.textSecondary,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w500,
                            letterSpacing: 0.1,
                            color: isSelected ? p.accent : p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}