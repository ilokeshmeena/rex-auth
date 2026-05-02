import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class PrivacyPolicyScreen extends StatefulWidget {
  const PrivacyPolicyScreen({super.key});

  static const routeName = 'privacy-policy';
  static const routePath = '/settings/privacy-policy';
  static const _privacyPolicyUrl = 'https://example.com/privacy';

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen> {
  late final WebViewController _controller;
  int _loadingProgress = 0;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (!mounted) {
              return;
            }
            setState(() {
              _errorMessage = null;
              _loadingProgress = 0;
            });
          },
          onProgress: (progress) {
            if (!mounted) {
              return;
            }
            setState(() => _loadingProgress = progress);
          },
          onPageFinished: (_) {
            if (!mounted) {
              return;
            }
            setState(() => _loadingProgress = 100);
          },
          onWebResourceError: (error) {
            if (!mounted) {
              return;
            }
            setState(() {
              _errorMessage = error.description.isEmpty
                  ? 'Unable to load the privacy policy.'
                  : error.description;
              _loadingProgress = 100;
            });
          },
        ),
      );

    _loadPrivacyPolicy();
  }

  Future<void> _loadPrivacyPolicy() {
    setState(() {
      _errorMessage = null;
      _loadingProgress = 0;
    });
    return _controller.loadRequest(
      Uri.parse(PrivacyPolicyScreen._privacyPolicyUrl),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = _loadingProgress < 100 && _errorMessage == null;

    return Scaffold(
      appBar: AppBar(title: const Text('Privacy Policy')),
      body: Stack(
        children: [
          if (_errorMessage == null) WebViewWidget(controller: _controller),
          if (isLoading) const Center(child: CircularProgressIndicator()),
          if (_errorMessage != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_errorMessage!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _loadPrivacyPolicy,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
