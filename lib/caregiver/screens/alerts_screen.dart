import 'package:flutter/material.dart';
import '../../data/app_state.dart';
import '../models/models.dart';
import '../theme/caregiver_theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';

enum _AlertFilter { all, critical, reminders }

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  _AlertFilter _filter = _AlertFilter.all;

  List<AlertItem> get _visible {
    final state = AppState.instance;
    final List<AlertItem> mapped;
    if (!state.isDemoMode && state.alerts.isNotEmpty) {
      mapped = state.alerts.map((a) {
        final severity = (a['severity'] ?? 'Warning').toString();
        final type = severity == 'Critical'
            ? AlertType.critical
            : severity == 'Reminder'
            ? AlertType.medication
            : AlertType.reading;
        return AlertItem(
          id: a['id'] ?? '',
          type: type,
          title: a['title'] ?? 'Alert',
          subtitle: a['patient_name']?.isNotEmpty == true
              ? '${a['patient_name']} • $severity'
              : severity,
          detail: a['detail'] ?? '',
          time: a['time'] ?? '',
        );
      }).toList();
    } else {
      mapped = state.notificationsFor('Caregiver').map((n) {
        final type = switch (n.category) {
          'Critical' => AlertType.critical,
          'Reminder' => AlertType.medication,
          _ => AlertType.reading,
        };
        return AlertItem(
          id: n.id,
          type: type,
          title: n.title,
          subtitle: n.category,
          detail: n.detail,
          time: n.time,
        );
      }).toList();
    }

    return mapped.where((a) {
      return switch (_filter) {
        _AlertFilter.all => true,
        _AlertFilter.critical => a.type == AlertType.critical,
        _AlertFilter.reminders => a.type == AlertType.medication,
      };
    }).toList();
  }

  void _open(AlertItem a) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a.title, style: careText(20, weight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('${a.subtitle} • ${a.time}', style: careText(14, color: CareColors.text)),
            const SizedBox(height: 8),
            Text(a.detail, style: careText(14, color: CareColors.gray)),
            const SizedBox(height: 16),
            PrimaryButton(label: 'Close', onPressed: () => Navigator.pop(context), height: 48),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final items = _visible;
        return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 20), children: [
          Row(children: [
            const CircleIcon(Icons.monitor_heart_outlined, size: 56),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('FiS7etk Care', style: careText(14, color: CareColors.text)),
                Text('Alerts', style: careText(26, weight: FontWeight.w700)),
              ]),
            ),
            const HeaderActions(),
          ]),
          const SizedBox(height: 6),
          Text('Stay informed. Take action when it matters.', style: careText(14, color: CareColors.gray)),
          const SizedBox(height: 14),
          Row(children: [
            for (final f in _AlertFilter.values) ...[
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _filter = f),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _filter == f ? CareColors.primary : CareColors.chip.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      switch (f) { _AlertFilter.all => 'All', _AlertFilter.critical => 'Critical', _AlertFilter.reminders => 'Reminders' },
                      style: careText(15, weight: FontWeight.w700, color: _filter == f ? Colors.white : CareColors.ink),
                    ),
                  ),
                ),
              ),
              if (f != _AlertFilter.reminders) const SizedBox(width: 8),
            ],
          ]),
          const SizedBox(height: 14),
          if (items.isEmpty)
            const EmptyState(icon: Icons.notifications_off_outlined, message: 'No alerts in this category.')
          else
            for (final a in items) ...[
              AlertCard(item: a, onTap: () => _open(a), onCall: () => startCall(context, 'patient')),
              const SizedBox(height: 12),
            ],
        ]),
      ),
    );
      },
    );
  }
}
