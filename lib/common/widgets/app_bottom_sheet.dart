import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The only way to open a modal bottom sheet in this app; a test fails on any
/// direct `showModalBottomSheet` call under `lib/`.
///
/// A sheet with `isScrollControlled` grows with its content up to the whole
/// screen, and the route strips the top inset from the sheet's MediaQuery, so
/// a `SafeArea` inside it does nothing: a tall sheet slid under the status bar
/// and its title covered the clock. Some Android devices also report a zero
/// top inset once the keyboard opens, which defeats `useSafeArea` alone. So the
/// status bar is measured here, before the sheet opens, and caps its height.
abstract final class AppBottomSheet {
  /// Same parameters and defaults as `showModalBottomSheet`.
  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool isScrollControlled = false,
    ShapeBorder? shape,
    Color? backgroundColor,
    Color? barrierColor,
    bool isDismissible = true,
    bool enableDrag = true,
  }) {
    final media = MediaQuery.of(context);
    final theme = Theme.of(context);
    final base = theme.bottomSheetTheme.constraints ??
        (theme.useMaterial3
            ? const BoxConstraints(maxWidth: 640)
            : const BoxConstraints());
    final belowStatusBar = media.size.height - media.viewPadding.top;

    return showModalBottomSheet<T>(
      context: context,
      builder: builder,
      isScrollControlled: isScrollControlled,
      useSafeArea: true,
      constraints: base.copyWith(
        maxHeight: math.min(base.maxHeight, belowStatusBar),
      ),
      shape: shape,
      backgroundColor: backgroundColor,
      barrierColor: barrierColor,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
    );
  }
}

/// The body of a form sheet: lifted above the keyboard, clear of the gesture
/// bar, scrollable when taller than the screen, padded by 20.
class AppSheetBody extends StatelessWidget {
  final List<Widget> children;

  const AppSheetBody({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}
