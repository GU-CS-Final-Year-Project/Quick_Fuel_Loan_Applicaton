import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/attendant_bottom_nav.dart';

const _orange = Color(0xFFFF6F00);
const _orangeLight = Color(0xFFFF9800);
const _orangeSurface = Color(0xFFFFF3E0);
const _black = Color(0xFF1A1A1A);

class FuelAttendantScanScreen extends StatefulWidget {
  const FuelAttendantScanScreen({super.key});

  @override
  State<FuelAttendantScanScreen> createState() =>
      _FuelAttendantScanScreenState();
}

class _FuelAttendantScanScreenState extends State<FuelAttendantScanScreen>
    with WidgetsBindingObserver {
  late final MobileScannerController controller;
  bool _isProcessing = false;
  bool _cameraReady = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
      formats: [BarcodeFormat.qrCode],
      autoStart: false, // We start manually after delay
    );
    // Delay start to let camera hardware initialise and autofocus settle
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) {
        controller.start();
        // Give camera another 800ms to autofocus before marking ready
        Future.delayed(const Duration(milliseconds: 800), () {
          if (mounted) setState(() => _cameraReady = true);
        });
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!controller.value.isInitialized) return;
    switch (state) {
      case AppLifecycleState.resumed:
        // Restart camera when app comes back to foreground
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) controller.start();
        });
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
        controller.stop();
        break;
      default:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller.dispose();
    super.dispose();
  }

  void _restartScanner() {
    setState(() {
      _isProcessing = false;
      _cameraReady = false;
    });
    controller.stop();
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        controller.start();
        Future.delayed(const Duration(milliseconds: 800), () {
          if (mounted) setState(() => _cameraReady = true);
        });
      }
    });
  }

  void _handleBarcode(BarcodeCapture capture) async {
    if (_isProcessing) return;
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (code == null) return;

    setState(() => _isProcessing = true);
    controller.stop();

    try {
      // Try JSON format first (disbursed loan QR: {"loan_id": X, "qr_token": "..."})
      if (code.trim().startsWith('{')) {
        final data = jsonDecode(code);
        final loanId = data['loan_id'];
        final qrToken = data['qr_token'];
        if (loanId != null && qrToken != null) {
          await _confirmFuelDispensing(loanId, qrToken);
          return;
        }
      }

      // Otherwise treat as plain voucher code (approved loan)
      // Look up the loan by voucher code
      await _confirmByVoucherCode(code.trim());
    } catch (e) {
      _showErrorDialog('Invalid QR code: $e');
    }
  }

  Future<void> _confirmByVoucherCode(String voucherCode) async {
    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token;
      if (token == null) {
        _showErrorDialog('Not authenticated');
        return;
      }

      // Show loading
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                CircularProgressIndicator(color: Colors.black87),
                SizedBox(height: 16),
                Text('Looking up voucher...',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      );

      // Fetch loans and find by voucher code
      final loans = await ApiService.getLoans(token);
      if (!mounted) return;
      Navigator.pop(context); // close loading

      final matchingLoan = loans.firstWhere(
        (l) => l['voucher_code']?.toString() == voucherCode,
        orElse: () => null,
      );

      if (matchingLoan == null) {
        _showErrorDialog('No loan found for voucher code: $voucherCode');
        return;
      }

      final loanId = matchingLoan['id'] ?? matchingLoan['loan_id'];
      final qrToken = matchingLoan['qr_token'];

      if (loanId == null) {
        _showErrorDialog('Invalid loan data for voucher: $voucherCode');
        return;
      }

      // If loan is approved but not yet disbursed, show voucher info
      final status = (matchingLoan['status'] ?? '').toString().toLowerCase();
      if (status == 'approved') {
        _showVoucherInfoDialog(matchingLoan, voucherCode);
        return;
      }

      // If disbursed, confirm fuel
      if (qrToken != null && status == 'disbursed') {
        await _confirmFuelDispensing(loanId, qrToken);
        return;
      }

      _showErrorDialog('Loan status is "$status". Cannot dispense fuel.');
    } catch (e) {
      if (mounted) {
        try { Navigator.pop(context); } catch (_) {}
        _showErrorDialog('Error: $e');
      }
    }
  }

  void _showVoucherInfoDialog(Map<String, dynamic> loan, String voucherCode) {
    final amount = loan['amount']?.toString() ?? '0';
    final riderName = loan['rider_name'] ?? 'Unknown';
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64, height: 64,
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(LucideIcons.clock,
                    color: Colors.orange.shade600, size: 32),
              ),
              const SizedBox(height: 16),
              const Text('Loan Approved',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(
                'Voucher: $voucherCode',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(children: [
                  _detailRow('Rider', riderName),
                  const SizedBox(height: 8),
                  _detailRow('Amount', 'UGX $amount'),
                  const SizedBox(height: 8),
                  _detailRow('Status', 'Awaiting Disbursement'),
                ]),
              ),
              const SizedBox(height: 16),
              Text(
                'This loan is approved but not yet disbursed. Ask admin to disburse it first.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black87,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    _restartScanner();
                  },
                  child: const Text('Scan Again',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmFuelDispensing(int loanId, String qrToken) async {
    try {
      final token =
          Provider.of<AuthProvider>(context, listen: false).token;
      if (token == null) {
        _showErrorDialog('Not authenticated');
        return;
      }
      if (!mounted) return;

      // Loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                CircularProgressIndicator(color: _orange),
                SizedBox(height: 16),
                Text('Confirming fuel...',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: _black)),
              ],
            ),
          ),
        ),
      );

      final response =
          await ApiService.confirmFuel(token, loanId, qrToken);
      if (!mounted) return;

      // Invalidate the cached loans so the dashboard fetches fresh data
      // and correctly shows the 'fuelled' loan as Served.
      Provider.of<DataCacheProvider>(context, listen: false).invalidateLoans();

      Navigator.pop(context);
      _showSuccessDialog(response);
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      _showErrorDialog('$e');
    }
  }

  void _showSuccessDialog(Map<String, dynamic> response) {
    final isPaid = response['payment_status'] == 'success';
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Success icon
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: Color(0xFFE8F5E9),
                  shape: BoxShape.circle,
                ),
                child: const Icon(LucideIcons.checkCircle,
                    color: Color(0xFF43A047), size: 32),
              ),
              const SizedBox(height: 16),
              const Text(
                'Fuel Dispensed!',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: _black,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Loan ${response['loan_number'] ?? ''}',
                style: const TextStyle(color: Color(0xFF757575)),
              ),
              const SizedBox(height: 20),

              // Details
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _orangeSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _orange.withOpacity(0.2)),
                ),
                child: Column(
                  children: [
                    _detailRow('Amount',
                        'UGX ${response['amount'] ?? ''}'),
                    const SizedBox(height: 8),
                    _detailRow(
                        'Station', '${response['station'] ?? ''}'),
                    const SizedBox(height: 8),
                    _detailRow('Payment',
                        isPaid ? 'Sent ✓' : 'Pending'),
                  ],
                ),
              ),
              if (!isPaid) ...[
                const SizedBox(height: 12),
                Text(
                  response['payment_message'] ?? '',
                  style: const TextStyle(
                      fontSize: 11, color: Color(0xFF757575)),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    _restartScanner();
                  },
                  child: const Text('Scan Next',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: Color(0xFF757575), fontSize: 13)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: _black),
          ),
        ),
      ],
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(LucideIcons.xCircle,
                    color: Colors.red.shade400, size: 32),
              ),
              const SizedBox(height: 16),
              const Text(
                'Scan Failed',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _black),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Color(0xFF757575), fontSize: 13),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    _restartScanner();
                  },
                  child: const Text('Try Again',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: _black,
        title: const Text(
          'Scan QR Code',
          style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18),
        ),
        centerTitle: true,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.zap,
                color: Colors.white70, size: 20),
            onPressed: () => controller.toggleTorch(),
            tooltip: 'Toggle flash',
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
              controller: controller, onDetect: _handleBarcode),

          // Camera warming up overlay
          if (!_cameraReady)
            Container(
              color: Colors.black,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'Focusing camera...',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),

          // Overlay
          Container(
            decoration: ShapeDecoration(
              shape: QrScannerOverlayShape(
                borderColor: _orangeLight,
                borderRadius: 16,
                borderLength: 36,
                borderWidth: 5,
                cutOutSize: 280,
              ),
            ),
          ),

          // Top hint
          Positioned(
            top: 24,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Point camera at rider\'s QR code',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w500),
                ),
              ),
            ),
          ),

          // Bottom label
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: _orange.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.qrCode,
                        color: Colors.white, size: 16),
                    SizedBox(width: 8),
                    Text(
                      'Align QR code within the frame',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const AttendantBottomNav(active: 'scan'),
    );
  }
}

class QrScannerOverlayShape extends ShapeBorder {
  final Color borderColor;
  final double borderWidth;
  final Color overlayColor;
  final double borderRadius;
  final double borderLength;
  final double cutOutSize;
  final double cutOutBottomOffset;

  const QrScannerOverlayShape({
    this.borderColor = Colors.orange,
    this.borderWidth = 5.0,
    this.overlayColor = const Color.fromRGBO(0, 0, 0, 80),
    this.borderRadius = 0,
    this.borderLength = 40,
    this.cutOutSize = 250,
    this.cutOutBottomOffset = 0,
  });

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()
        ..fillType = PathFillType.evenOdd
        ..addPath(getOuterPath(rect), Offset.zero);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()
        ..moveTo(rect.left, rect.bottom)
        ..lineTo(rect.left, rect.top)
        ..lineTo(rect.right, rect.top);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final w = rect.width;
    final bo = borderWidth / 2;
    final bg = Paint()
      ..color = overlayColor
      ..style = PaintingStyle.fill;
    final bp = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;

    final cut = Rect.fromLTWH(
      rect.left + w / 2 - cutOutSize / 2 + bo,
      rect.top +
          rect.height / 2 -
          cutOutSize / 2 +
          cutOutBottomOffset +
          bo,
      cutOutSize - bo * 2,
      cutOutSize - bo * 2,
    );

    canvas
      ..saveLayer(rect, bg)
      ..drawRect(rect, bg)
      ..drawRRect(
        RRect.fromRectAndRadius(cut, Radius.circular(borderRadius)),
        Paint()..blendMode = BlendMode.clear,
      )
      ..restore();

    final path = Path()
      ..moveTo(cut.left, cut.top + borderLength)
      ..lineTo(cut.left, cut.top + borderRadius)
      ..quadraticBezierTo(cut.left, cut.top, cut.left + borderRadius, cut.top)
      ..lineTo(cut.left + borderLength, cut.top)
      ..moveTo(cut.right, cut.top + borderLength)
      ..lineTo(cut.right, cut.top + borderRadius)
      ..quadraticBezierTo(
          cut.right, cut.top, cut.right - borderRadius, cut.top)
      ..lineTo(cut.right - borderLength, cut.top)
      ..moveTo(cut.right, cut.bottom - borderLength)
      ..lineTo(cut.right, cut.bottom - borderRadius)
      ..quadraticBezierTo(
          cut.right, cut.bottom, cut.right - borderRadius, cut.bottom)
      ..lineTo(cut.right - borderLength, cut.bottom)
      ..moveTo(cut.left, cut.bottom - borderLength)
      ..lineTo(cut.left, cut.bottom - borderRadius)
      ..quadraticBezierTo(
          cut.left, cut.bottom, cut.left + borderRadius, cut.bottom)
      ..lineTo(cut.left + borderLength, cut.bottom);

    canvas.drawPath(path, bp);
  }

  @override
  ShapeBorder scale(double t) => QrScannerOverlayShape(
        borderColor: borderColor,
        borderWidth: borderWidth * t,
        overlayColor: overlayColor,
        borderRadius: borderRadius * t,
        borderLength: borderLength * t,
        cutOutSize: cutOutSize * t,
        cutOutBottomOffset: cutOutBottomOffset * t,
      );
}
