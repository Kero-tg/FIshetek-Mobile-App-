import 'package:flutter/material.dart';
import '../theme/caregiver_theme.dart';

class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color = Colors.white,
    this.borderColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: radius,
        border: Border.all(color: borderColor ?? CareColors.border),
        boxShadow: const [
          BoxShadow(color: Color(0x0F0F3D33), blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class CircleIcon extends StatelessWidget {
  const CircleIcon(this.icon,
      {super.key,
      this.size = 46,
      this.bg = CareColors.chip,
      this.color = CareColors.primary});

  final IconData icon;
  final double size;
  final Color bg;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Icon(icon, color: color, size: size * 0.5),
      );
}

enum BadgeKind { good, alert, warn }

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label,
      {super.key, this.kind = BadgeKind.good, this.showDot = false, this.icon});

  final String label;
  final BadgeKind kind;
  final bool showDot;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (kind) {
      BadgeKind.good => (CareColors.chip, CareColors.primary),
      BadgeKind.alert => (CareColors.redBg, CareColors.red),
      BadgeKind.warn => (CareColors.amberBg, CareColors.amber),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
        ] else if (showDot) ...[
          Container(width: 8, height: 8, decoration: BoxDecoration(color: fg, shape: BoxShape.circle)),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: careText(12, weight: FontWeight.w700, color: fg),
          ),
        ),
      ]),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leading,
    this.trailing,
    this.enabled = true,
    this.height = 54,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? leading;
  final IconData? trailing;
  final bool enabled;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: enabled ? CareColors.primary : CareColors.disabled,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          padding: const EdgeInsets.symmetric(horizontal: 20),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (leading != null) ...[Icon(leading, size: 22), const SizedBox(width: 8)],
          Expanded(
            child: Text(label,
                textAlign: trailing != null ? TextAlign.center : TextAlign.center,
                style: careText(17, weight: FontWeight.w700, color: Colors.white)),
          ),
          if (trailing != null) Icon(trailing, size: 22),
        ]),
      ),
    );
  }
}

class OutlineButtonX extends StatelessWidget {
  const OutlineButtonX({super.key, required this.label, required this.onPressed, this.height = 54});
  final String label;
  final VoidCallback onPressed;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: height,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: CareColors.secondary,
            side: const BorderSide(color: CareColors.secondary, width: 1.2),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          ),
          child: Text(label, style: careText(16, weight: FontWeight.w700, color: CareColors.secondary)),
        ),
      );
}

/// Pill-style call button used on alerts.
class CallButton extends StatelessWidget {
  const CallButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => ElevatedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.phone_outlined, size: 18),
        label: Text('Call', style: careText(15, weight: FontWeight.w700, color: Colors.white)),
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: CareColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 40),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        ),
      );
}

/// Safe placeholder for a phone call. Swap the body for `url_launcher`
/// (`launchUrl(Uri.parse('tel:...'))`) when real numbers are available.
void startCall(BuildContext context, String who) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('Calling $who… (placeholder)')));
}

void showInfo(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class HeaderActions extends StatelessWidget {
  const HeaderActions({super.key, this.showDot = false});
  final bool showDot;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        InkWell(
          customBorder: const CircleBorder(),
          onTap: () => Navigator.pushNamed(context, '/caregiver-alerts'),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Stack(clipBehavior: Clip.none, children: [
              const Icon(Icons.notifications_none_rounded, size: 28, color: CareColors.text),
              if (showDot)
                Positioned(
                  right: 1,
                  top: 0,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(color: CareColors.red, shape: BoxShape.circle),
                  ),
                ),
            ]),
          ),
        ),
        const SizedBox(width: 6),
        InkWell(
          customBorder: const CircleBorder(),
          onTap: () => Navigator.pushNamed(context, '/caregiver-profile'),
          child: const CircleIcon(Icons.person_outline_rounded,
              size: 44, bg: CareColors.primary, color: Colors.white),
        ),
      ]);
}

class NavItemData {
  const NavItemData(this.icon, this.label, {this.badge = 0});
  final IconData icon;
  final String label;
  final int badge;
}

class CareNavBar extends StatelessWidget {
  const CareNavBar({super.key, required this.items, required this.index, required this.onTap});
  final List<NavItemData> items;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: CareColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => onTap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: i == index ? CareColors.chip : Colors.transparent,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Stack(clipBehavior: Clip.none, children: [
                        Icon(items[i].icon,
                            size: 26,
                            color: i == index ? CareColors.primary : CareColors.gray),
                        if (items[i].badge > 0)
                          Positioned(
                            right: -8,
                            top: -6,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(color: CareColors.red, shape: BoxShape.circle),
                              child: Text('${items[i].badge}',
                                  style: careText(10, weight: FontWeight.w700, color: Colors.white)),
                            ),
                          ),
                      ]),
                      const SizedBox(height: 3),
                      Text(items[i].label,
                          style: careText(12,
                              weight: FontWeight.w700,
                              color: i == index ? CareColors.primary : CareColors.gray)),
                    ]),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message});
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(children: [
          CircleIcon(icon, size: 64),
          const SizedBox(height: 14),
          Text(message, textAlign: TextAlign.center, style: careText(15, color: CareColors.gray)),
        ]),
      );
}
