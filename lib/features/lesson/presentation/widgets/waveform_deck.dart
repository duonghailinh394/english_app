import 'package:flutter/material.dart';
import 'package:english_app/features/lesson/domain/models/lesson_unit_model.dart';

class LiveWaveformDeck extends StatelessWidget {
  final Duration currentPosition;
  final Duration totalDuration;
  final List<ReflexCue> cues;
  final Set<String> passedCueIds;
  final Function(Duration) onSeek;

  const LiveWaveformDeck({
    super.key,
    required this.currentPosition,
    required this.totalDuration,
    required this.cues,
    required this.passedCueIds,
    required this.onSeek,
  });

  @override
  Widget build(BuildContext context) {
    final double progress = totalDuration.inMilliseconds > 0
        ? (currentPosition.inMilliseconds / totalDuration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        const double height = 56.0;

        return GestureDetector(
          onTapDown: (details) {
            final double tapRatio = (details.localPosition.dx / width).clamp(0.0, 1.0);
            final int targetMillis = (totalDuration.inMilliseconds * tapRatio).toInt();
            onSeek(Duration(milliseconds: targetMillis));
          },
          child: Container(
            height: height,
            width: width,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: CustomPaint(
              painter: _WaveformPainter(
                progress: progress,
                cues: cues,
                passedCueIds: passedCueIds,
                totalDurationMs: totalDuration.inMilliseconds > 0 ? totalDuration.inMilliseconds : 1,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final double progress;
  final List<ReflexCue> cues;
  final Set<String> passedCueIds;
  final int totalDurationMs;

  _WaveformPainter({
    required this.progress,
    required this.cues,
    required this.passedCueIds,
    required this.totalDurationMs,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint playedPaint = Paint()
      ..color = const Color(0xFF1CB0F6)
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final Paint unplayedPaint = Paint()
      ..color = const Color(0xFFE5E5E5)
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final Paint cuePaint = Paint()
      ..color = const Color(0xFFFF9600)
      ..style = PaintingStyle.fill;

    final Paint passedCuePaint = Paint()
      ..color = const Color(0xFF58CC02)
      ..style = PaintingStyle.fill;

    const int barCount = 45; // Số lượng cột sóng âm trên khung
    final double spacing = size.width / barCount;

    // 1. Vẽ các cột sóng âm mô phỏng
    for (int i = 0; i < barCount; i++) {
      final double x = i * spacing + 3;
      final double barProgress = i / barCount;
      
      // Tạo biên độ sóng mô phỏng sinh động dựa trên hàm sin/cos giả lập
      final double normalizedHeight = (0.3 + 0.7 * ((i % 7) * 0.12 + (i % 3) * 0.05)).clamp(0.2, 1.0);
      final double barHeight = size.height * 0.65 * normalizedHeight;
      
      final double top = (size.height - barHeight) / 2;
      final double bottom = top + barHeight;

      final Paint paintToUse = barProgress <= progress ? playedPaint : unplayedPaint;
      canvas.drawLine(Offset(x, top), Offset(x, bottom), paintToUse);
    }

    // 2. Vẽ các lá cờ mốc câu hỏi (Cue Markers) trên trục thời gian
    for (var cue in cues) {
      final double cueRatio = (cue.questionEnd.inMilliseconds / totalDurationMs).clamp(0.0, 1.0);
      final double cueX = cueRatio * size.width;
      final bool isPassed = passedCueIds.contains(cue.id);

      final Paint activePaint = isPassed ? passedCuePaint : cuePaint;

      // Vẽ hình chóp nhỏ biểu thị mốc câu hỏi
      final Path path = Path()
        ..moveTo(cueX, 2)
        ..lineTo(cueX - 4, 10)
        ..lineTo(cueX + 4, 10)
        ..close();

      canvas.drawPath(path, activePaint);
      canvas.drawCircle(Offset(cueX, size.height - 4), 2.5, activePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.passedCueIds.length != passedCueIds.length;
  }
}