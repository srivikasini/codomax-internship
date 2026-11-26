import 'package:material_ui/material_ui.dart';

import 'auth_controller.dart';
import 'cloud_controller.dart';

/// Exposes [AuthController] and [CloudController] down the widget tree.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.authController,
    required this.cloudController,
    required super.child,
  });

  final AuthController authController;
  final CloudController cloudController;

  static AuthController authOf(BuildContext context, {bool listen = true}) {
    final scope = listen
        ? context.dependOnInheritedWidgetOfExactType<AppScope>()
        : context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope found in widget tree.');
    return scope!.authController;
  }

  static CloudController cloudOf(BuildContext context, {bool listen = true}) {
    final scope = listen
        ? context.dependOnInheritedWidgetOfExactType<AppScope>()
        : context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope found in widget tree.');
    return scope!.cloudController;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) {
    return authController != oldWidget.authController ||
        cloudController != oldWidget.cloudController;
  }
}
