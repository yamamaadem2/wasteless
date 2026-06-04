import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';

/// Shared modal/dialog styling and button layout for the entire app.
class AppDialogStyles {
  static const double borderRadius = 20;
  static const EdgeInsets padding = EdgeInsets.all(24);

  /// Uniform size for every button inside a popup.
  static const double buttonMinWidth = 120;
  static const double buttonHeight = 44;

  static TextStyle titleStyle(BuildContext context) {
    return GoogleFonts.dmSans(
      fontWeight: FontWeight.w700,
      fontSize: 18,
      color: AppColors.textPrimary,
    );
  }

  static TextStyle bodyStyle(BuildContext context) {
    return GoogleFonts.dmSans(
      fontSize: 14,
      color: AppColors.textSecondary,
      height: 1.6,
    );
  }

  static TextStyle buttonLabelStyle({Color? color}) {
    return GoogleFonts.dmSans(
      fontWeight: FontWeight.w600,
      fontSize: 14,
      color: color,
    );
  }

  static ButtonStyle cancelButtonStyle({bool fillWidth = false}) {
    return OutlinedButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.error,
      disabledForegroundColor: AppColors.error.withValues(alpha: 0.5),
      side: const BorderSide(color: AppColors.error, width: 1.5),
      minimumSize: fillWidth
          ? Size(0, buttonHeight)
          : const Size(buttonMinWidth, buttonHeight),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
  }

  static ButtonStyle actionButtonStyle({bool fillWidth = false}) {
    return FilledButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.5),
      minimumSize: fillWidth
          ? Size(0, buttonHeight)
          : const Size(buttonMinWidth, buttonHeight),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
  }
}

/// Cancel: white background, red text, red border. Always placed on the left.
class AppDialogCancelButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool fillWidth;

  const AppDialogCancelButton({
    super.key,
    required this.label,
    this.onPressed,
    this.fillWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    final button = OutlinedButton(
      onPressed: onPressed,
      style: AppDialogStyles.cancelButtonStyle(fillWidth: fillWidth),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppDialogStyles.buttonLabelStyle(color: AppColors.error),
      ),
    );

    if (!fillWidth) return button;
    return SizedBox(
      width: double.infinity,
      height: AppDialogStyles.buttonHeight,
      child: button,
    );
  }
}

/// Action / confirm / submit: green fill, white text. Placed on the right.
class AppDialogActionButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool fillWidth;

  const AppDialogActionButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.fillWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    final button = FilledButton(
      onPressed: isLoading ? null : onPressed,
      style: AppDialogStyles.actionButtonStyle(fillWidth: fillWidth),
      child: isLoading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
          : Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppDialogStyles.buttonLabelStyle(color: Colors.white),
            ),
    );

    if (!fillWidth) return button;
    return SizedBox(
      width: double.infinity,
      height: AppDialogStyles.buttonHeight,
      child: button,
    );
  }
}

/// Footer row: cancel on the left, one or more action buttons on the right.
class AppDialogActions extends StatelessWidget {
  final VoidCallback? onCancel;
  final String cancelLabel;
  final List<Widget> actionButtons;
  final bool showCancel;
  final bool equalWidth;

  const AppDialogActions({
    super.key,
    this.onCancel,
    this.cancelLabel = 'Cancel',
    this.actionButtons = const [],
    this.showCancel = true,
    this.equalWidth = true,
  });

  /// Single dismiss button (info dialogs): cancel style, left-aligned.
  factory AppDialogActions.dismissOnly({
    required String label,
    required VoidCallback onPressed,
  }) {
    return AppDialogActions(
      showCancel: true,
      equalWidth: false,
      onCancel: onPressed,
      cancelLabel: label,
      actionButtons: const [],
    );
  }

  /// Single dismiss button: green fill, full width, centered in the dialog.
  factory AppDialogActions.dismissOnlyPrimary({
    required String label,
    required VoidCallback onPressed,
  }) {
    return AppDialogActions(
      showCancel: false,
      actionButtons: [
        AppDialogActionButton(
          label: label,
          onPressed: onPressed,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!showCancel && actionButtons.isEmpty) {
      return const SizedBox.shrink();
    }

    if (actionButtons.isEmpty) {
      return Align(
        alignment: Alignment.centerLeft,
        child: AppDialogCancelButton(
          label: cancelLabel,
          onPressed: onCancel,
        ),
      );
    }

    if (!showCancel) {
      if (actionButtons.length == 1) {
        return SizedBox(
          width: double.infinity,
          child: _fillWidthAction(actionButtons.first),
        );
      }
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          for (var i = 0; i < actionButtons.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            actionButtons[i],
          ],
        ],
      );
    }

    if (equalWidth) {
      return Row(
        children: [
          Expanded(
            child: AppDialogCancelButton(
              label: cancelLabel,
              onPressed: onCancel,
              fillWidth: true,
            ),
          ),
          const SizedBox(width: 12),
          for (var i = 0; i < actionButtons.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: _fillWidthAction(actionButtons[i]),
            ),
          ],
        ],
      );
    }

    return Row(
      children: [
        AppDialogCancelButton(
          label: cancelLabel,
          onPressed: onCancel,
        ),
        const Spacer(),
        ...actionButtons.expand(
          (w) => [const SizedBox(width: 10), w],
        ).skip(1),
      ],
    );
  }

  static Widget _fillWidthAction(Widget button) {
    if (button is AppDialogActionButton) {
      return AppDialogActionButton(
        key: button.key,
        label: button.label,
        onPressed: button.onPressed,
        isLoading: button.isLoading,
        fillWidth: true,
      );
    }
    return SizedBox(
      height: AppDialogStyles.buttonHeight,
      width: double.infinity,
      child: button,
    );
  }
}

/// Standard dialog shell used across all roles.
class AppDialog extends StatelessWidget {
  final Widget? title;
  final String? titleText;
  final TextStyle? titleStyle;
  final Widget? content;
  final AppDialogActions? actions;
  final double? maxWidth;

  const AppDialog({
    super.key,
    this.title,
    this.titleText,
    this.titleStyle,
    this.content,
    this.actions,
    this.maxWidth,
  });

  /// Unwraps a nested [ScrollView] so we use a single bounded scroll area.
  static Widget? _unwrapScrollableContent(Widget? content) {
    if (content == null) return null;
    if (content is SingleChildScrollView) {
      return content.child ?? const SizedBox.shrink();
    }
    if (content is CustomScrollView && content.slivers.length == 1) {
      final sliver = content.slivers.first;
      if (sliver is SliverToBoxAdapter) return sliver.child;
    }
    return content;
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final viewInsets = mediaQuery.viewInsets;
    final safePadding = mediaQuery.padding;
    final keyboardOpen = viewInsets.bottom > 0;

    // Lift the shell above the keyboard. Zero viewInsets for children but fold
    // keyboard height into padding so TextField scroll-into-view does not over-scroll
    // and leave a detached white bar at the top of the screen.
    final contentPadding = safePadding.copyWith(
      bottom: safePadding.bottom + viewInsets.bottom,
    );
    final availableHeight = mediaQuery.size.height -
        safePadding.top -
        contentPadding.bottom -
        48;
    final maxDialogHeight =
        (availableHeight * 0.92).clamp(200.0, mediaQuery.size.height * 0.88);
    final scrollBody = _unwrapScrollableContent(content);

    return Align(
      alignment: keyboardOpen ? Alignment.topCenter : Alignment.center,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: keyboardOpen ? safePadding.top + 12 : 24,
          bottom: 24 + viewInsets.bottom,
        ),
        child: MediaQuery(
          data: mediaQuery.copyWith(
            viewInsets: EdgeInsets.zero,
            padding: contentPadding,
          ),
          child: Dialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            insetPadding: EdgeInsets.zero,
            alignment: keyboardOpen ? Alignment.topCenter : Alignment.center,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDialogStyles.borderRadius),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: maxWidth ?? 400,
                maxHeight: maxDialogHeight,
              ),
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Padding(
                  padding: AppDialogStyles.padding,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (title != null)
                        title!
                      else if (titleText != null)
                        Text(
                          titleText!,
                          style: titleStyle ??
                              AppDialogStyles.titleStyle(context),
                        ),
                      if (scrollBody != null) ...[
                        if (title != null || titleText != null)
                          const SizedBox(height: 12),
                        scrollBody,
                      ],
                      if (actions != null) ...[
                        const SizedBox(height: 24),
                        actions!,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showAppInfoDialog(
  BuildContext context, {
  required String title,
  required String content,
  String dismissLabel = 'Got it',
  bool barrierDismissible = true,
  bool primaryDismiss = false,
  VoidCallback? onDismiss,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (ctx) => AppDialog(
      titleText: title,
      content: Text(content, style: AppDialogStyles.bodyStyle(ctx)),
      actions: primaryDismiss
          ? AppDialogActions.dismissOnlyPrimary(
              label: dismissLabel,
              onPressed: () {
                Navigator.of(ctx).pop();
                onDismiss?.call();
              },
            )
          : AppDialogActions.dismissOnly(
              label: dismissLabel,
              onPressed: () {
                Navigator.of(ctx).pop();
                onDismiss?.call();
              },
            ),
    ),
  );
}

Future<void> showAppConfirmDialog(
  BuildContext context, {
  required String title,
  Widget? content,
  String? message,
  String cancelLabel = 'Cancel',
  required String confirmLabel,
  required VoidCallback onConfirm,
  bool barrierDismissible = true,
  TextStyle? titleStyle,
  TextStyle? messageStyle,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (ctx) => AppDialog(
      titleText: title,
      titleStyle: titleStyle,
      content: content ??
          (message != null
              ? Text(
                  message,
                  style: messageStyle ?? AppDialogStyles.bodyStyle(ctx),
                )
              : null),
      actions: AppDialogActions(
        onCancel: () => Navigator.of(ctx).pop(),
        cancelLabel: cancelLabel,
        actionButtons: [
          AppDialogActionButton(
            label: confirmLabel,
            onPressed: () {
              Navigator.of(ctx).pop();
              onConfirm();
            },
          ),
        ],
      ),
    ),
  );
}
