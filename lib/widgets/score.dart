import 'package:material_ui/material_ui.dart';

import '../models/report.dart';

Color scoreColor(int score) => score >= 75
    ? Colors.green
    : score >= 50
    ? Colors.orange
    : Colors.red;

class ScoreRing extends StatelessWidget {
  const ScoreRing(this.score, {super.key, this.size = 120});
  final int score;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Score $score out of 100',
    child: Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Color(0xCC120504),
        shape: BoxShape.circle,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: score / 100,
            strokeWidth: size / 12,
            color: scoreColor(score),
            backgroundColor: scoreColor(score).withValues(alpha: 0.15),
          ),
          Center(
            child: Text('$score', style: TextStyle(fontSize: size / 3.5)),
          ),
        ],
      ),
    ),
  );
}

/// Overall score of each analysis, oldest to newest.
class ProgressChart extends StatelessWidget {
  const ProgressChart(this.reports, {super.key});

  /// Newest first, as the backend returns them.
  final List<CvReport> reports;

  @override
  Widget build(BuildContext context) {
    final scores = reports
        .take(10)
        .map((r) => r.overall)
        .toList()
        .reversed
        .toList();
    return Semantics(
      label: 'Score history: ${scores.join(', ')}',
      child: SizedBox(
        height: 100,
        width: double.infinity,
        child: CustomPaint(
          painter: _ChartPainter(scores, Theme.of(context).colorScheme.primary),
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(this.scores, this.color);
  final List<int> scores;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (scores.length < 2) return;
    final points = [
      for (var i = 0; i < scores.length; i++)
        Offset(
          6 + i * (size.width - 12) / (scores.length - 1),
          6 + (100 - scores[i]) * (size.height - 12) / 100,
        ),
    ];
    final line = Paint()
      ..color = color
      ..strokeWidth = 3;
    for (var i = 1; i < points.length; i++) {
      canvas.drawLine(points[i - 1], points[i], line);
    }
    for (final p in points) {
      canvas.drawCircle(p, 5, line);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.color != color || old.scores.join(',') != scores.join(',');
}
