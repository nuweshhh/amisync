import 'package:flutter/material.dart';
import '../theme/liquid_glass.dart';
import 'login_screen.dart';

class SecurityLoginScreen extends StatelessWidget {
  final bool isTimeout;
  const SecurityLoginScreen({super.key, this.isTimeout = false});

  Future<void> _proceedToOfficialLogin(BuildContext context) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
    if (context.mounted && result == true) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return Scaffold(
      backgroundColor: p.scaffoldBg,
      body: AmbientBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (Navigator.canPop(context))
                  GestureDetector(
                    onTap: () => Navigator.pop(context, false),
                    child: LiquidGlassSurface(
                      borderRadius: 16,
                      blur: 14,
                      rimOpacity: 0.26,
                      padding: const EdgeInsets.all(10),
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                const Spacer(),
                Center(
                  child: Container(
                    width: 74,
                    height: 74,
                    decoration: ShapeDecoration(
                      color: p.accent.withValues(alpha: 0.16),
                      shape: ContinuousRectangleBorder(
                        borderRadius: BorderRadius.circular(36),
                        side: BorderSide(
                          color: p.accent.withValues(alpha: 0.45),
                          width: 1.1,
                        ),
                      ),
                    ),
                    child: Icon(
                      Icons.verified_user_rounded,
                      size: 36,
                      color: p.accent,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: const Color(0xFFFDE68A)
                          .withValues(alpha: p.isDark ? 0.14 : 0.35),
                      border: Border.all(
                        color: const Color(0xFFFBBF24)
                            .withValues(alpha: p.isDark ? 0.65 : 0.85),
                        width: 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFF59E0B)
                              .withValues(alpha: p.isDark ? 0.18 : 0.12),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.lock_rounded,
                          size: 13.5,
                          color: p.isDark
                              ? const Color(0xFFFDE68A)
                              : const Color(0xFFB45309),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '100% Secure',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                            color: p.isDark
                                ? const Color(0xFFFDE68A)
                                : const Color(0xFF92400E),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Center(
                  child: Text(
                    isTimeout
                        ? 'Session Timed Out'
                        : 'Private & Direct Amizone Sign-In',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      color: p.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    isTimeout
                        ? 'Amizone automatically expires sessions for your security. Sign back in via the official portal to refresh.'
                        : 'Your credentials stay strictly between you and Amity\'s official portal.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.4,
                      color: p.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                LiquidGlassSurface(
                  borderRadius: 26,
                  blur: 18,
                  rimOpacity: 0.28,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      _TrustRow(
                        icon: Icons.public_rounded,
                        title: 'Official Amizone Portal Only',
                        subtitle:
                        'Tapping continue opens https://s.amizone.net directly inside a secure browser view.',
                        palette: p,
                      ),
                      const SizedBox(height: 14),
                      _TrustRow(
                        icon: Icons.lock_outline_rounded,
                        title: 'Zero Password Storage',
                        subtitle:
                        'We never read, log, or save your enrollment ID or password anywhere.',
                        palette: p,
                      ),
                      const SizedBox(height: 14),
                      _TrustRow(
                        icon: Icons.phone_android_rounded,
                        title: '100% On-Device Data',
                        subtitle:
                        'Only your temporary session cookie and offline cache live locally on your phone—no external servers.',
                        palette: p,
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: GestureDetector(
                    onTap: () => _proceedToOfficialLogin(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: LinearGradient(
                          colors: p.isDark
                              ? const [Color(0xFF8CC4FF), Color(0xFF5A9DF2)]
                              : const [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: p.accent.withValues(alpha: 0.35),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Continue to Official Amizone Login',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: p.isDark
                                  ? const Color(0xFF060C18)
                                  : Colors.white,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: p.isDark
                                ? const Color(0xFF060C18)
                                : Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TrustRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final GlassPalette palette;

  const _TrustRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: palette.accent.withValues(alpha: 0.14),
          ),
          child: Icon(icon, size: 19, color: palette.accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12.2,
                  height: 1.35,
                  color: palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}