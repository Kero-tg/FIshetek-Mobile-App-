import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/caregiver_theme.dart';
import 'common.dart';

class PatientCard extends StatelessWidget {
  const PatientCard({super.key, required this.patient, required this.onTap});
  final Patient patient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final attention = patient.status == PatientStatus.needsAttention;
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(children: [
        Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: CareColors.chip, shape: BoxShape.circle),
          child: Text(patient.initials, style: careText(18, weight: FontWeight.w800)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(patient.name, style: careText(17, weight: FontWeight.w800)),
            const SizedBox(height: 6),
            Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, runSpacing: 4, children: [
              Text('${patient.primaryCondition} •',
                  style: careText(14, color: CareColors.gray)),
              attention
                  ? const StatusBadge('Needs attention', kind: BadgeKind.alert, icon: Icons.error)
                  : const StatusBadge('Stable', showDot: true),
            ]),
          ]),
        ),
        const Icon(Icons.chevron_right_rounded, color: CareColors.gray, size: 28),
      ]),
    );
  }
}

class AlertCard extends StatelessWidget {
  const AlertCard({super.key, required this.item, required this.onTap, required this.onCall});
  final AlertItem item;
  final VoidCallback onTap;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final (icon, bg, fg) = switch (item.type) {
      AlertType.critical => (Icons.warning_amber_rounded, CareColors.redBg, CareColors.redDark),
      AlertType.medication => (Icons.medication_rounded, CareColors.amberBg, CareColors.amber),
      AlertType.reading => (Icons.bar_chart_rounded, CareColors.chip, CareColors.primary),
    };
    final critical = item.type == AlertType.critical;
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CircleIcon(icon, size: 58, bg: bg, color: fg),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Text(item.title,
                    style: careText(18, weight: FontWeight.w700, color: critical ? CareColors.redDark : CareColors.ink)),
              ),
              Text(item.time, style: careText(13, weight: FontWeight.w600, color: CareColors.gray)),
            ]),
            const SizedBox(height: 4),
            Text(item.subtitle, style: careText(14, color: CareColors.text)),
            const SizedBox(height: 6),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(child: Text(item.detail, style: careText(13, color: CareColors.gray, height: 1.3))),
              const SizedBox(width: 8),
              if (critical)
                CallButton(onPressed: onCall)
              else
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(color: CareColors.chip, shape: BoxShape.circle),
                  child: const Icon(Icons.arrow_forward_rounded, size: 20, color: CareColors.primary),
                ),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class MeasurementCard extends StatelessWidget {
  const MeasurementCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.badge,
    required this.synced,
  });
  final IconData icon;
  final String title, value, badge, synced;

  @override
  Widget build(BuildContext context) => SoftCard(
        padding: const EdgeInsets.all(14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: CareColors.primary, size: 30),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: careText(13, weight: FontWeight.w700, color: CareColors.secondary), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value, style: careText(18, weight: FontWeight.w800, color: CareColors.text)),
              ),
              const SizedBox(height: 4),
              StatusBadge(badge),
              const SizedBox(height: 4),
              Text(synced, style: careText(12, weight: FontWeight.w600, color: CareColors.gray)),
            ]),
          ),
        ]),
      );
}
