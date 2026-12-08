import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:english_app/core/services/haptic_service.dart';

class ReflexCelebrationDialog extends StatelessWidget {
  final String title;
  final String message;
  final String badgeLabel;
  final IconData iconData;
  final Color themeColor;
  final VoidCallback onContinue;

  const ReflexCelebrationDialog({
    super.key,
    required this.title,
    required this.message,
    required this.badgeLabel,
    required this.iconData,
    required this.themeColor,
    required this.onContinue,
  });

  /// Hàm tĩnh hỗ trợ gọi hiển thị Dialog vinh danh nhanh chóng từ bất kỳ màn hình nào
  static void show(
    BuildContext context, {
    required String title,
    required String message,
    required String badgeLabel,
    required IconData iconData,
    required Color themeColor,
    required VoidCallback onContinue,
  }) {
    HapticService.success();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => ReflexCelebrationDialog(
        title: title,
        message: message,
        badgeLabel: badgeLabel,
        iconData: iconData,
        themeColor: themeColor,
        onContinue: onContinue,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      backgroundColor: Colors.white,
      elevation: 10,
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon huy hiệu với hiệu ứng hào quang màu sắc
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: themeColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
                border: Border.all(color: themeColor.withValues(alpha: 0.4), width: 3),
              ),
              child: Icon(iconData, color: themeColor, size: 56),
            ),
            const SizedBox(height: 20),
            
            // Huy hiệu cấp bậc
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: themeColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                badgeLabel.toUpperCase(),
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 1,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Tiêu đề vinh danh
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: const Color(0xFF2B2B2B),
              ),
            ),
            const SizedBox(height: 8),

            // Thông điệp khích lệ
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 14,
                height: 1.5,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF666666),
              ),
            ),
            const SizedBox(height: 24),

            // Nút tiếp tục hành trình
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: themeColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                onPressed: onContinue,
                child: Text(
                  "Tuyệt vời, Tiếp tục! 🚀",
                  style: GoogleFonts.nunito(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}