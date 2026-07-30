import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

class WebViewScreen extends StatefulWidget {
  final String url;
  final String title;

  const WebViewScreen({super.key, required this.url, required this.title});

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen>
    with TickerProviderStateMixin {
  InAppWebViewController? _webViewController;
  late AnimationController _progressController;
  double _loadingProgress = 0;
  bool _isLoading = true;
  bool _canGoBack = false;
  bool _canGoForward = false;
  String _currentUrl = '';
  String _currentTitle = '';
  bool _showUrlBar = false;
  final TextEditingController _urlBarController = TextEditingController();

  late final InAppWebViewSettings _settings;

  @override
  void initState() {
    super.initState();
    _currentUrl = widget.url;
    _currentTitle = widget.title;
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _settings = InAppWebViewSettings(
      javaScriptEnabled: true,
      domStorageEnabled: true,
      databaseEnabled: true,
      cacheEnabled: true,
      useHybridComposition: true,
      allowsInlineMediaPlayback: true,
      mediaPlaybackRequiresUserGesture: false,
      useShouldOverrideUrlLoading: true,
      mixedContentMode: MixedContentMode.MIXED_CONTENT_ALWAYS_ALLOW,
      allowFileAccess: true,
      allowContentAccess: true,
      supportZoom: true,
      builtInZoomControls: false,
      displayZoomControls: false,
      loadWithOverviewMode: true,
      useWideViewPort: true,
      userAgent:
          'Mozilla/5.0 (Linux; Android 12; Pixel 6) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
    );
  }

  @override
  void dispose() {
    _progressController.dispose();
    _urlBarController.dispose();
    super.dispose();
  }

  String _cleanUrl(String url) {
    if (url.length > 50) return '${url.substring(0, 50)}...';
    return url;
  }

  Future<void> _refreshNavState() async {
    if (_webViewController == null) return;
    final back = await _webViewController!.canGoBack();
    final forward = await _webViewController!.canGoForward();
    if (mounted) {
      setState(() {
        _canGoBack = back;
        _canGoForward = forward;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A1A),
      appBar: _buildAppBar(),
      body: Column(
        children: [
          // Progress bar
          if (_isLoading)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: _loadingProgress),
              duration: const Duration(milliseconds: 200),
              builder: (_, value, __) => LinearProgressIndicator(
                value: value < 0.02 ? null : value,
                minHeight: 3,
                backgroundColor: Colors.transparent,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFF9C5FFF),
                ),
              ),
            ),
          // URL bar (collapsible)
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: _buildUrlBar(),
            crossFadeState: _showUrlBar
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 250),
          ),
          // WebView
          Expanded(
            child: Stack(
              children: [
                InAppWebView(
                  initialUrlRequest: URLRequest(
                    url: WebUri(widget.url),
                  ),
                  initialSettings: _settings,
                  onWebViewCreated: (controller) {
                    _webViewController = controller;
                  },
                  onLoadStart: (controller, url) {
                    if (mounted) {
                      setState(() {
                        _isLoading = true;
                        _currentUrl = url?.toString() ?? '';
                        _urlBarController.text = _currentUrl;
                      });
                    }
                  },
                  onLoadStop: (controller, url) async {
                    final title = await controller.getTitle();
                    if (mounted) {
                      setState(() {
                        _isLoading = false;
                        _currentUrl = url?.toString() ?? '';
                        _currentTitle = title ?? widget.title;
                        _urlBarController.text = _currentUrl;
                      });
                    }
                    await _refreshNavState();
                  },
                  onProgressChanged: (controller, progress) {
                    if (mounted) {
                      setState(() {
                        _loadingProgress = progress / 100;
                        if (progress == 100) {
                          Future.delayed(
                            const Duration(milliseconds: 500),
                            () {
                              if (mounted) setState(() => _isLoading = false);
                            },
                          );
                        }
                      });
                    }
                  },
                  onReceivedError: (controller, request, error) {
                    if (mounted) setState(() => _isLoading = false);
                  },
                  shouldOverrideUrlLoading: (controller, navigationAction) async {
                    final uri = navigationAction.request.url;
                    if (uri == null) return NavigationActionPolicy.CANCEL;
                    final scheme = uri.scheme;
                    if (['http', 'https', 'blob', 'about', 'data']
                        .contains(scheme)) {
                      return NavigationActionPolicy.ALLOW;
                    }
                    // Launch external apps (tel, mailto, intent, market, etc.)
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri,
                          mode: LaunchMode.externalApplication);
                    }
                    return NavigationActionPolicy.CANCEL;
                  },
                ),
                // Loading overlay
                if (_isLoading && _loadingProgress < 0.15)
                  Container(
                    color: const Color(0xFF0A0A1A),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/circle_loader_animation.gif',
                            width: 80,
                            height: 80,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Loading...',
                            style: GoogleFonts.poppins(
                              color: Colors.white54,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Bottom navigation bar
          _buildBottomBar(),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFF12122A),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      title: GestureDetector(
        onTap: () => setState(() => _showUrlBar = !_showUrlBar),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A35),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Icon(
                _currentUrl.startsWith('https')
                    ? Icons.lock_rounded
                    : Icons.lock_open_rounded,
                size: 14,
                color: _currentUrl.startsWith('https')
                    ? const Color(0xFF4CAF50)
                    : Colors.white38,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _cleanUrl(_currentUrl.isEmpty ? widget.url : _currentUrl),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: Colors.white38,
              ),
            ],
          ),
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.more_vert_rounded, color: Colors.white70),
          onPressed: _showOptions,
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 1,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.transparent,
                Color(0xFF6C3AE8),
                Colors.transparent
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUrlBar() {
    return Container(
      color: const Color(0xFF12122A),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _urlBarController,
              autofocus: true,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.go,
              onSubmitted: (value) {
                var url = value.trim();
                if (!url.startsWith('http')) url = 'https://$url';
                setState(() => _showUrlBar = false);
                _webViewController?.loadUrl(
                    urlRequest: URLRequest(url: WebUri(url)));
              },
              decoration: InputDecoration(
                hintText: 'Enter URL...',
                hintStyle: const TextStyle(color: Colors.white30, fontSize: 13),
                filled: true,
                fillColor: const Color(0xFF1A1A35),
                prefixIcon: const Icon(Icons.search_rounded,
                    color: Color(0xFF6C3AE8), size: 18),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.close_rounded,
                      color: Colors.white38, size: 18),
                  onPressed: () => setState(() => _showUrlBar = false),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      const BorderSide(color: Color(0xFF6C3AE8), width: 1.5),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF12122A),
        boxShadow: [BoxShadow(color: Colors.black38, blurRadius: 12)],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navBtn(
                icon: Icons.arrow_back_ios_new_rounded,
                enabled: _canGoBack,
                onTap: () => _webViewController?.goBack(),
              ),
              _navBtn(
                icon: Icons.arrow_forward_ios_rounded,
                enabled: _canGoForward,
                onTap: () => _webViewController?.goForward(),
              ),
              _navBtn(
                icon: Icons.refresh_rounded,
                enabled: true,
                onTap: () => _webViewController?.reload(),
              ),
              _navBtn(
                icon: Icons.home_rounded,
                enabled: true,
                onTap: () => Navigator.pop(context),
              ),
              _navBtn(
                icon: Icons.share_rounded,
                enabled: true,
                onTap: _shareUrl,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navBtn({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return IconButton(
      onPressed: enabled ? onTap : null,
      icon: Icon(
        icon,
        color: enabled ? Colors.white70 : Colors.white20,
        size: 22,
      ),
      splashRadius: 24,
    );
  }

  void _shareUrl() async {
    final url = _currentUrl.isEmpty ? widget.url : _currentUrl;
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'URL copied to clipboard',
            style: GoogleFonts.poppins(fontSize: 13),
          ),
          backgroundColor: const Color(0xFF6C3AE8),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _showOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF12122A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            _optionTile(Icons.open_in_browser_rounded, 'Open in Browser', () {
              Navigator.pop(context);
              final url = _currentUrl.isEmpty ? widget.url : _currentUrl;
              launchUrl(Uri.parse(url),
                  mode: LaunchMode.externalApplication);
            }),
            _optionTile(Icons.copy_rounded, 'Copy URL', () {
              Navigator.pop(context);
              _shareUrl();
            }),
            _optionTile(Icons.refresh_rounded, 'Reload Page', () {
              Navigator.pop(context);
              _webViewController?.reload();
            }),
            _optionTile(Icons.delete_sweep_rounded, 'Clear Cache', () {
              Navigator.pop(context);
              InAppWebViewController.clearAllCache();
              _webViewController?.reload();
            }),
          ],
        ),
      ),
    );
  }

  Widget _optionTile(IconData icon, String label, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF9C5FFF)),
      title: Text(
        label,
        style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
      ),
      onTap: onTap,
    );
  }
}
