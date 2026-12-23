import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/liquid_glass.dart';

class AppUpdateInfo {
  final String version;
  final String changelog;
  final String apkUrl;

  const AppUpdateInfo({
    required this.version,
    required this.changelog,
    required this.apkUrl,
  });
}

class UpdateService {
  static const _repo = 'nuweshhh/amisync';
  static const _kAutoCheck = 'update_auto_check';
  static const _kSkippedVersion = 'update_skipped_version';

  static Future<bool> isAutoCheckEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kAutoCheck) ?? true;
  }

  static Future<void> setAutoCheck(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAutoCheck, enabled);
  }

  static Future<void> skipVersion(String version) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSkippedVersion, version);
  }

  static bool _isNewer(String remote, String local) {
    final r = remote.replaceFirst(RegExp(r'^v'), '').split('.');
    final l = local.replaceFirst(RegExp(r'^v'), '').split('.');
    for (int i = 0; i < 3; i++) {
      final rv = i < r.length ? int.tryParse(r[i]) ?? 0 : 0;
      final lv = i < l.length ? int.tryParse(l[i]) ?? 0 : 0;
      if (rv > lv) return true;
      if (rv < lv) return false;
    }
    return false;
  }

  /// Checks GitHub Releases. Set [manual] to true when triggered from Settings.
  static Future<AppUpdateInfo?> checkForUpdate({bool manual = false}) async {
    try {
      if (!manual && !await isAutoCheckEnabled()) return null;

      final pkg = await PackageInfo.fromPlatform();
      final res = await Dio().get(
        'https://api.github.com/repos/$_repo/releases/latest',
        options: Options(headers: {'Accept': 'application/vnd.github+json'}),
      );

      final data = res.data as Map<String, dynamic>;
      final tag = (data['tag_name'] ?? '').toString().trim();
      if (tag.isEmpty || !_isNewer(tag, pkg.version)) return null;

      if (!manual) {
        final prefs = await SharedPreferences.getInstance();
        if (prefs.getString(_kSkippedVersion) == tag) return null;
      }

      final assets = (data['assets'] as List? ?? []);
      String? apkUrl;
      for (final a in assets) {
        final name = (a['name'] ?? '').toString().toLowerCase();
        if (name.endsWith('.apk')) {
          apkUrl = a['browser_download_url']?.toString();
          if (name.contains('arm64')) break;
        }
      }
      if (apkUrl == null) return null;

      return AppUpdateInfo(
        version: tag,
        changelog: (data['body'] ?? 'Bug fixes and improvements.').toString().trim(),
        apkUrl: apkUrl,
      );
    } catch (_) {
      return null;
    }
  }

  /// Shows the changelog dialog with Update, Dismiss, and Never Show options.
  static Future<void> showUpdateDialog(
      BuildContext context,
      AppUpdateInfo info,
      ) async {
    final p = GlassPalette.of(context);
    double? progress;
    String? errorMsg;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> startDownload() async {
            setDialogState(() {
              progress = 0.0;
              errorMsg = null;
            });
            try {
              final dir = await getTemporaryDirectory();
              final savePath = '${dir.path}/AmiSync-${info.version}.apk';
              await Dio().download(
                info.apkUrl,
                savePath,
                onReceiveProgress: (received, total) {
                  if (total > 0) {
                    setDialogState(() => progress = received / total);
                  }
                },
              );
              if (ctx.mounted) Navigator.pop(ctx);
              await OpenFilex.open(savePath);
            } catch (_) {
              setDialogState(() {
                progress = null;
                errorMsg = 'Download failed. Check your connection and try again.';
              });
            }
          }

          return AlertDialog(
            backgroundColor: p.modalBg,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Text(
              'Update Available · ${info.version}',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 220),
                    child: SingleChildScrollView(
                      child: Text(
                        info.changelog,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  if (progress != null) ...[
                    const SizedBox(height: 14),
                    LinearProgressIndicator(
                      value: progress,
                      color: p.accent,
                      backgroundColor: p.chipBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Downloading ${(progress! * 100).toStringAsFixed(0)}%...',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ],
                  if (errorMsg != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      errorMsg!,
                      style: const TextStyle(fontSize: 12, color: Color(0xFFEF4444)),
                    ),
                  ],
                ],
              ),
            ),
            actions: progress != null
                ? null
                : [
              TextButton(
                onPressed: () async {
                  await skipVersion(info.version);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(
                  'Never show',
                  style: TextStyle(color: p.textMuted),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  'Dismiss',
                  style: TextStyle(color: p.textSecondary),
                ),
              ),
              FilledButton(
                onPressed: startDownload,
                style: FilledButton.styleFrom(backgroundColor: p.accent),
                child: Text(
                  'Update',
                  style: TextStyle(
                    color: p.isDark ? const Color(0xFF060C18) : Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}