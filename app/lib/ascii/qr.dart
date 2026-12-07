import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

/// QR-Code fuer Handy-Kameras: dunkel auf hell mit Rand, sonst lesen manche Kameras ihn nicht.
class QrBlock extends StatelessWidget {
  const QrBlock(this.data, {super.key, this.size = 180});
  final String data;
  final double size;

  @override
  Widget build(BuildContext context) {
    final img = QrImage(QrCode(payload: QrPayload.fromString(data)));
    return Semantics(
      image: true,
      label: data,
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size / (img.moduleCount + 8) * 4),
        color: const Color(0xFFEEF2EE),
        child: CustomPaint(painter: _QrPainter(img)),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.img);
  final QrImage img;

  @override
  void paint(Canvas canvas, Size size) {
    final n = img.moduleCount, c = size.width / n;
    final p = Paint()..color = const Color(0xFF050605);
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        if (img.isDark(y, x)) canvas.drawRect(Rect.fromLTWH(x * c, y * c, c + .5, c + .5), p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter old) => old.img != img;
}
