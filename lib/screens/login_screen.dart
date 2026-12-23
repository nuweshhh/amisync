import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLoading = true;
  bool _captured = false;

  Future<void> _extractCookiesAndClose() async {
    if (_captured) return;
    _captured = true;

    final cookieManager = CookieManager.instance();
    final cookies = await cookieManager.getCookies(
      url: WebUri('https://s.amizone.net'),
    );

    // Format cookies into a standard HTTP Cookie header string
    final cookieHeader = cookies.map((c) => '${c.name}=${c.value}').join('; ');

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('amizone_cookie', cookieHeader);
    await prefs.setString('last_sync', DateTime.now().toIso8601String());

    if (mounted) {
      Navigator.pop(context, true); // Return true = login succeeded
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login to Amizone')),
      body: Stack(
        children: [
          InAppWebView(
            initialUrlRequest: URLRequest(
              url: WebUri('https://s.amizone.net/'),
            ),
            initialSettings: InAppWebViewSettings(
              javaScriptEnabled: true,
              domStorageEnabled: true,
              // Use a standard mobile user-agent so Cloudflare behaves normally
              userAgent:
              'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
            ),
            onLoadStart: (controller, url) {
              setState(() => _isLoading = true);
            },
            onLoadStop: (controller, url) async {
              setState(() => _isLoading = false);

              // Once Amizone redirects to /Home, login succeeded
              if (url != null && url.toString().contains('/Home')) {
                await _extractCookiesAndClose();
              }
            },
          ),
          if (_isLoading)
            const LinearProgressIndicator(),
        ],
      ),
    );
  }
}