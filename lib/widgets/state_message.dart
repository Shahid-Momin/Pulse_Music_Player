import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

class StateMessage extends StatelessWidget {
  const StateMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tint(PulseColors.primary, 0.14),
              ),
              child: Icon(icon, size: 32, color: PulseColors.primary),
            ),
            const SizedBox(height: Space.m),
            Text(title,
                textAlign: TextAlign.center, style: PulseText.title),
            const SizedBox(height: Space.s),
            Text(message,
                textAlign: TextAlign.center,
                style: PulseText.caption.copyWith(fontSize: 14)),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: Space.m),
              FilledButton.icon(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: PulseColors.primary,
                  foregroundColor: PulseColors.bg,
                  minimumSize: const Size(48, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Radii.m),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
