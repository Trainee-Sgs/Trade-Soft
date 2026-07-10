import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:share_plus/share_plus.dart';

class PDFViewerScreen extends StatefulWidget {
  final String url;
  final String title;

  const PDFViewerScreen({
    super.key,
    required this.url,
    this.title = 'Invoice PDF',
  });

  @override
  State<PDFViewerScreen> createState() => _PDFViewerScreenState();
}

class _PDFViewerScreenState extends State<PDFViewerScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    debugPrint("PDFViewerScreen: Initializing with WebView URL: ${widget.url}");
    
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            debugPrint("WebView progress: $progress%");
          },
          onPageStarted: (String url) {
            if (mounted) {
              setState(() {
                _isLoading = true;
              });
            }
          },
          onPageFinished: (String url) {
            // Hide the buttons container div using injected CSS
            _controller.runJavaScript(
              "var style = document.createElement('style');"
              "style.innerHTML = 'div[align=\"right\"] { display: none !important; }';"
              "document.head.appendChild(style);"
            );
            if (mounted) {
              setState(() {
                _isLoading = false;
              });
            }
          },
          onWebResourceError: (WebResourceError error) {
            debugPrint("WebView Error: ${error.description}");
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  Future<void> _shareUrl() async {
    String docTypeName = 'Document';
    String docNoLabel = 'Doc No';
    if (widget.title.startsWith('SO')) {
      docTypeName = 'Sales Order';
      docNoLabel = 'Order No';
    } else if (widget.title.startsWith('SD')) {
      docTypeName = 'Sales Delivery';
      docNoLabel = 'Delivery No';
    } else if (widget.title.startsWith('SQ')) {
      docTypeName = 'Sales Quotation';
      docNoLabel = 'Quotation No';
    }
    await Share.share(
      '$docNoLabel: ${widget.title}\nView details here: ${widget.url}',
      subject: '$docTypeName ${widget.title}',
    );
  }

  Future<void> _printPage() async {
    try {
      await _controller.runJavaScript("printDiv('printableArea')");
    } catch (e) {
      debugPrint("Print Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    debugPrint("PDFViewerScreen (WebView): Building Widget...");
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
            fontFamily: 'Poppins',
          ),
        ),
        backgroundColor: const Color(0xFF0D2B4E), // Set to your main app bar color
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.print_outlined, color: Colors.white),
            tooltip: 'Print',
            onPressed: _printPage,
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined, color: Colors.white),
            tooltip: 'Share via WhatsApp / Gmail',
            onPressed: _shareUrl,
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF0D2B4E),
              ),
            ),
        ],
      ),
    );
  }
}
