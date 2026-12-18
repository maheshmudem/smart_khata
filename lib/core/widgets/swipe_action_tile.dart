import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';

/// Describes one horizontal swipe action revealed behind a list row.
class SwipeAction {
  const SwipeAction({
    required this.label,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTriggered,
  });

  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onTriggered;
}

/// Non-destructive bidirectional swipe row: swiping triggers [startToEnd] or
/// [endToStart] with a haptic detent and smoothly springs the row back into
/// place. Also exposes both actions to screen readers via
/// [CustomSemanticsAction].
class SwipeActionTile extends StatelessWidget {
  const SwipeActionTile({
    required this.dismissKey,
    required this.child,
    this.startToEnd,
    this.endToStart,
    super.key,
  });

  final Key dismissKey;
  final Widget child;
  final SwipeAction? startToEnd;
  final SwipeAction? endToStart;

  @override
  Widget build(BuildContext context) {
    final s2e = startToEnd;
    final e2s = endToStart;
    if (s2e == null && e2s == null) return child;

    final direction = switch ((s2e != null, e2s != null)) {
      (true, true) => DismissDirection.horizontal,
      (true, false) => DismissDirection.startToEnd,
      (false, true) => DismissDirection.endToStart,
      (false, false) => DismissDirection.none,
    };

    return Semantics(
      customSemanticsActions: {
        if (s2e != null)
          CustomSemanticsAction(label: s2e.label): s2e.onTriggered,
        if (e2s != null)
          CustomSemanticsAction(label: e2s.label): e2s.onTriggered,
      },
      child: Dismissible(
        key: dismissKey,
        direction: direction,
        dismissThresholds: const {
          DismissDirection.startToEnd: 0.28,
          DismissDirection.endToStart: 0.28,
        },
        movementDuration: AppDurations.normal,
        confirmDismiss: (dir) async {
          AppHaptics.confirm();
          if (dir == DismissDirection.startToEnd) {
            s2e?.onTriggered();
          } else if (dir == DismissDirection.endToStart) {
            e2s?.onTriggered();
          }
          // Non-destructive: spring back cleanly after launching the flow.
          return false;
        },
        background: s2e == null
            ? const SizedBox.shrink()
            : _SwipeBackdrop(action: s2e, alignment: Alignment.centerLeft),
        secondaryBackground: e2s == null
            ? const SizedBox.shrink()
            : _SwipeBackdrop(action: e2s, alignment: Alignment.centerRight),
        child: child,
      ),
    );
  }
}

class _SwipeBackdrop extends StatelessWidget {
  const _SwipeBackdrop({required this.action, required this.alignment});

  final SwipeAction action;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final isLeft = alignment == Alignment.centerLeft;
    return ColoredBox(
      color: action.backgroundColor,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Align(
          alignment: alignment,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isLeft) ...[
                Icon(
                  action.icon,
                  color: action.foregroundColor,
                  size: AppSizes.iconMd,
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              Text(
                action.label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: action.foregroundColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (!isLeft) ...[
                const SizedBox(width: AppSpacing.sm),
                Icon(
                  action.icon,
                  color: action.foregroundColor,
                  size: AppSizes.iconMd,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
