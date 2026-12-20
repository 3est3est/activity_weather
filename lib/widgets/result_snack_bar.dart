import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// แถบแจ้งผลแบบเดียวกันทั้งแอป ใช้พื้นสีกลับสีของธีม
/// แล้วแยกสถานะด้วยสีและรูปไอคอน เขียวสำหรับสำเร็จ แดงสำหรับผิดพลาด
void showResultSnackBar(
  BuildContext context, {
  required bool success,
  required String title,
  String? subtitle,
  Duration duration = const Duration(seconds: 4),
}) {
  final messenger = ScaffoldMessenger.of(context);
  final theme = Theme.of(context);
  final scheme = theme.colorScheme;
  final badgeColor = success ? successContainerColor : scheme.errorContainer;
  final badgeForeground = success
      ? onSuccessContainerColor
      : scheme.onErrorContainer;

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: duration,
        backgroundColor: scheme.inverseSurface,
        content: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: badgeColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                success ? Icons.check_rounded : Icons.error_outline_rounded,
                color: badgeForeground,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: scheme.onInverseSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onInverseSurface.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
}
