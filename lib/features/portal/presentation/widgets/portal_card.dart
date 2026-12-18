import 'package:flutter/material.dart';

/// A calm, outlined surface used throughout the portal. The card stays flat
/// so the signed-in experience shares the same clean visual language as the
/// refreshed sign-in screen.
class PortalCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const PortalCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final borderRadius = BorderRadius.circular(18);
    // Material retains correct InkWell/ListTile behavior for children while
    // the subtle outline keeps adjacent service areas distinguishable without
    // relying on shadows or raised panels.
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: borderRadius,
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.65)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// A section title used above a group of cards ("الرصيد", "الباقة الحالية"...).
class PortalSectionTitle extends StatelessWidget {
  final String title;

  const PortalSectionTitle(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w900,
          fontSize: 14,
          color: colors.onSurfaceVariant,
        ),
      ),
    );
  }
}
