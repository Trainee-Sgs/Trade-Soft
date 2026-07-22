import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:trade_soft/Barcode/production_order_detail_screen.dart';
import 'package:trade_soft/Services/http_service.dart';
import 'package:trade_soft/shared_preference.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  BarcodeScannerScreen
//  Opens the camera and scans a barcode. On detection calls the Production
//  Order API (type 250) and navigates to ProductionOrderDetailScreen.
// ─────────────────────────────────────────────────────────────────────────────

class BarcodeScannerScreen extends StatefulWidget {
  const BarcodeScannerScreen({super.key});

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen>
    with TickerProviderStateMixin {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
    torchEnabled: false,
  );

  bool _isProcessing = false;
  bool _torchOn = false;

  // Scan-line animation
  late AnimationController _scanAnimCtrl;
  late Animation<double> _scanAnim;

  // Pulse animation for corners
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();

    _scanAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _scanAnim = Tween<double>(begin: 0.05, end: 0.88).animate(
      CurvedAnimation(parent: _scanAnimCtrl, curve: Curves.easeInOut),
    );

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _pulseAnim = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scanAnimCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  // ── Scan detected ──────────────────────────────────────────────────────────
  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;
    final barcode = capture.barcodes.firstOrNull;
    if (barcode == null || barcode.rawValue == null) return;

    final scannedValue = barcode.rawValue!;
    setState(() => _isProcessing = true);
    await _controller.stop();

    try {
      await _fetchProductionOrder(scannedValue);
    } catch (e) {
      if (mounted) {
        _showError('Error: $e');
        setState(() => _isProcessing = false);
        await _controller.start();
      }
    }
  }

  // ── API Call ───────────────────────────────────────────────────────────────
  Future<void> _fetchProductionOrder(String barCode) async {
    final cid      = await SessionManager.getCid();
    final deviceId = await SessionManager.getDeviceId();
    final lt       = await SessionManager.getLt();
    final ln       = await SessionManager.getLn();

    final body = {
      'type'     : '250',
      'form'     : 'sm_main_form_39320',
      'cid'      : cid.toString(),
      'device_id': deviceId,
      'lt'       : lt.toString(),
      'ln'       : ln.toString(),
      'bar_code' : barCode,
    };

    debugPrint('PRODUCTION ORDER SCAN API REQUEST: $body');

    final response = await HttpService.post(
      Uri.parse('https://tradesoft.co.in/api/mobile/index.php'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: body,
    ).timeout(const Duration(seconds: 15));

    debugPrint('PRODUCTION ORDER SCAN API RESPONSE: ${response.body}');

    if (!mounted) return;

    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      _showError('Invalid response from server');
      setState(() => _isProcessing = false);
      await _controller.start();
      return;
    }

    // Handle error responses
    if (decoded is Map) {
      final status = (decoded['status'] ?? '').toString().toLowerCase();
      if (status == 'error' || status == 'fail' || status == 'failed') {
        final msg = decoded['message']?.toString() ?? 'Barcode not found';
        _showError(msg);
        setState(() => _isProcessing = false);
        await _controller.start();
        return;
      }
    }

    // Navigate to detail screen
    if (mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProductionOrderDetailScreen(
            barCode: barCode,
            apiResponse: decoded,
          ),
        ),
      );
      if (mounted) {
        setState(() => _isProcessing = false);
        await _controller.start();
      }
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(msg,
                  style: const TextStyle(fontFamily: 'Poppins')),
            ),
          ],
        ),
        backgroundColor: const Color(0xFFDC3545),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final sw        = MediaQuery.of(context).size.width;
    final frameSize = sw * 0.68;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D2B4E),
        foregroundColor: Colors.white,
        title: const Text(
          'Scan Production Order',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
              color: _torchOn ? const Color(0xFFFFC107) : Colors.white70,
            ),
            onPressed: () async {
              await _controller.toggleTorch();
              setState(() => _torchOn = !_torchOn);
            },
          ),
          IconButton(
            icon: const Icon(Icons.flip_camera_android_rounded,
                color: Colors.white70),
            onPressed: () => _controller.switchCamera(),
          ),
        ],
      ),
      body: Stack(
        children: [
          // ── Camera feed ───────────────────────────────────────────────────
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),

          // ── Dark overlay with frame hole ──────────────────────────────────
          _ScannerOverlay(frameSize: frameSize),

          // ── Animated scan line ────────────────────────────────────────────
          Positioned.fill(
            child: Center(
              child: SizedBox(
                width: frameSize,
                height: frameSize,
                child: AnimatedBuilder(
                  animation: _scanAnim,
                  builder: (_, __) => Stack(
                    children: [
                      Positioned(
                        top: _scanAnim.value * (frameSize - 2),
                        left: 12,
                        right: 12,
                        child: Container(
                          height: 2.5,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.transparent,
                                const Color(0xFF00D4FF).withOpacity(0.9),
                                Colors.transparent,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(2),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF00D4FF).withOpacity(0.5),
                                blurRadius: 6,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── Corner brackets ───────────────────────────────────────────────
          Center(
            child: AnimatedBuilder(
              animation: _pulseAnim,
              builder: (_, __) => SizedBox(
                width: frameSize,
                height: frameSize,
                child: _CornerBrackets(opacity: _pulseAnim.value),
              ),
            ),
          ),

          // ── Bottom instruction card ───────────────────────────────────────
          Positioned(
            left: 0, right: 0, bottom: 48,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 32),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFF0D2B4E).withOpacity(0.88),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFF2B6CB0).withOpacity(0.6),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.4),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.qr_code_scanner_rounded,
                      color: Color(0xFF00D4FF), size: 22),
                  SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Align Production Order barcode within the frame',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Loading overlay ───────────────────────────────────────────────
          if (_isProcessing)
            Container(
              color: Colors.black.withOpacity(0.65),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      color: Color(0xFF00D4FF),
                      strokeWidth: 3,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Fetching Order Details…',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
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

// ─────────────────────────────────────────────────────────────────────────────
//  Dark overlay with a transparent rectangular cutout
// ─────────────────────────────────────────────────────────────────────────────
class _ScannerOverlay extends StatelessWidget {
  final double frameSize;
  const _ScannerOverlay({required this.frameSize});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _OverlayPainter(frameSize: frameSize),
      child: const SizedBox.expand(),
    );
  }
}

class _OverlayPainter extends CustomPainter {
  final double frameSize;
  _OverlayPainter({required this.frameSize});

  @override
  void paint(Canvas canvas, Size size) {
    final cx   = size.width / 2;
    final cy   = size.height / 2;
    final half = frameSize / 2;

    final outer = Rect.fromLTWH(0, 0, size.width, size.height);
    final inner = Rect.fromLTRB(
        cx - half, cy - half, cx + half, cy + half);

    final path = Path()
      ..addRect(outer)
      ..addRRect(RRect.fromRectAndRadius(inner, const Radius.circular(12)))
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(path, Paint()..color = Colors.black.withOpacity(0.70));
  }

  @override
  bool shouldRepaint(_OverlayPainter old) => old.frameSize != frameSize;
}

// ─────────────────────────────────────────────────────────────────────────────
//  Corner bracket widget
// ─────────────────────────────────────────────────────────────────────────────
class _CornerBrackets extends StatelessWidget {
  final double opacity;
  const _CornerBrackets({required this.opacity});

  @override
  Widget build(BuildContext context) {
    Widget bracket({
      required bool flipH,
      required bool flipV,
      required AlignmentGeometry alignment,
    }) {
      return Align(
        alignment: alignment,
        child: Opacity(
          opacity: opacity,
          child: CustomPaint(
            size: const Size(28, 28),
            painter: _BracketPainter(flipH: flipH, flipV: flipV),
          ),
        ),
      );
    }

    return Stack(
      children: [
        bracket(flipH: false, flipV: false, alignment: Alignment.topLeft),
        bracket(flipH: true,  flipV: false, alignment: Alignment.topRight),
        bracket(flipH: false, flipV: true,  alignment: Alignment.bottomLeft),
        bracket(flipH: true,  flipV: true,  alignment: Alignment.bottomRight),
      ],
    );
  }
}

class _BracketPainter extends CustomPainter {
  final bool flipH;
  final bool flipV;
  _BracketPainter({required this.flipH, required this.flipV});

  @override
  void paint(Canvas canvas, Size size) {
    const color  = Color(0xFF00D4FF);
    const thick  = 3.5;
    const radius = 6.0;

    final paint = Paint()
      ..color       = color
      ..strokeWidth = thick
      ..strokeCap   = StrokeCap.round
      ..style       = PaintingStyle.stroke;

    canvas.save();
    if (flipH) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    if (flipV) {
      canvas.translate(0, size.height);
      canvas.scale(1, -1);
    }

    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, radius)
      ..arcToPoint(const Offset(radius, 0), radius: const Radius.circular(radius))
      ..lineTo(size.width, 0);

    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BracketPainter old) => false;
}
