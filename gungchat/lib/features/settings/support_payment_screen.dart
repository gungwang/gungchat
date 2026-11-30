import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_windows/webview_windows.dart' as win;

import '../../l10n/l10n.dart';
import 'support_launcher.dart';

/// Shows PayPal's hosted subscription page inside the app. Falls back to the
/// external browser when an embedded web view is unavailable on the device.
class SupportPaymentScreen extends StatefulWidget {
  const SupportPaymentScreen({super.key});

  @override
  State<SupportPaymentScreen> createState() => _SupportPaymentScreenState();
}

class _SupportPaymentScreenState extends State<SupportPaymentScreen> {
  WebViewController? _mobileController;
  win.WebviewController? _windowsController;
  bool _loading = true;

  bool get _useWindowsWebView => !kIsWeb && Platform.isWindows;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final uri = SupportLauncher.buildUri();
    try {
      if (_useWindowsWebView) {
        final controller = win.WebviewController();
        await controller.initialize();
        await controller.setPopupWindowPolicy(win.WebviewPopupWindowPolicy.sameWindow);
        controller.loadingState.listen((state) {
          if (mounted) {
            setState(() => _loading = state == win.LoadingState.loading);
          }
        });
        await controller.loadUrl(uri.toString());
        if (!mounted) {
          await controller.dispose();
          return;
        }
        setState(() => _windowsController = controller);
      } else {
        final controller = WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setNavigationDelegate(
            NavigationDelegate(
              onPageFinished: (_) {
                if (mounted) {
                  setState(() => _loading = false);
                }
              },
            ),
          );
        await controller.loadRequest(uri);
        if (mounted) {
          setState(() => _mobileController = controller);
        }
      }
    } catch (_) {
      await _openExternally();
    }
  }

  Future<void> _openExternally() async {
    final opened = await const SupportLauncher().openInBrowser();
    if (!mounted) {
      return;
    }
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.supportOpenFailed)),
      );
    }
    Navigator.of(context).maybePop();
  }

  @override
  void dispose() {
    _windowsController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final Widget? view;
    if (_windowsController != null) {
      view = win.Webview(_windowsController!);
    } else if (_mobileController != null) {
      view = WebViewWidget(controller: _mobileController!);
    } else {
      view = null;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.supportTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.open_in_browser),
            tooltip: l10n.supportOpenInBrowser,
            onPressed: _openExternally,
          ),
        ],
      ),
      body: Stack(
        children: [
          if (view != null) Positioned.fill(child: view),
          if (_loading || view == null)
            const Align(
              alignment: Alignment.topCenter,
              child: LinearProgressIndicator(),
            ),
        ],
      ),
    );
  }
}
