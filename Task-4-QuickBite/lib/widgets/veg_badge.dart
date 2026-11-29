import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';

/// Standard Indian Veg (green) / Non-Veg (red) dot indicator.
class VegIndicator extends StatelessWidget {
  const VegIndicator({
    super.key,
    required this.isVeg,
  });

  final bool isVeg;

  @override
  Widget build(BuildContext context) {
    final color = isVeg ? QuickBiteTheme.vegGreen : QuickBiteTheme.danger;
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1.5),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Center(
        child: Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

/// Floating snackbar helper for QuickBite actions.
void showQuickBiteSnackBar(
  BuildContext context, {
  required String message,
  bool isError = false,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? QuickBiteTheme.danger : QuickBiteTheme.textPrimary,
      ),
    );
}
