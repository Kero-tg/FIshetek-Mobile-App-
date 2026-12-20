import 'package:flutter/material.dart';
import '../../data/app_state.dart';
import '../theme/caregiver_theme.dart';
import '../widgets/common.dart';

class CaregiverHomeScreen extends StatefulWidget {
  const CaregiverHomeScreen({super.key, this.onViewAlerts, this.onOpenReports});
  final VoidCallback? onViewAlerts;
  final VoidCallback? onOpenReports;

  @override
  State<CaregiverHomeScreen> createState() => _CaregiverHomeScreenState();
}

class _CaregiverHomeScreenState extends State<CaregiverHomeScreen> {
  static const _linked = ['John Doe', 'Sara Ali', 'Omar Hassan']; // demo fallback
  String _demoPatient = _linked.first;

  @override
  void initState() {
    super.initState();
    if (!AppState.instance.isDemoMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        AppState.instance.refreshCaregiverDashboard();
      });
    }
  }

  String _activePatientName(AppState state) {
    if (!state.isDemoMode) {
      if (state.selectedPatient.isNotEmpty) return state.selectedPatient;
      return 'No linked patient yet';
    }
    return _demoPatient;
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    final joined = parts.map((p) => p.isEmpty ? '' : p[0]).take(2).join();
    return joined.isEmpty ? 'PT' : joined.toUpperCase();
  }

  Future<void> _pickPatient(AppState state) async {
    if (!state.isDemoMode) {
      if (state.caregiverPatientsList.isEmpty) {
        Navigator.pushNamed(context, '/caregiver-link');
        return;
      }
      final pickedId = await showModalBottomSheet<String>(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (_) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 12),
            Text('Select patient', style: careText(18, weight: FontWeight.w800)),
            for (final p in state.caregiverPatientsList)
              ListTile(
                leading: CircleAvatar(
                    backgroundColor: CareColors.chip,
                    child: Text(_initials(p['name']?.toString() ?? ''),
                        style: careText(14, weight: FontWeight.w800))),
                title: Text(p['name']?.toString() ?? 'Patient',
                    style: careText(16, weight: FontWeight.w700)),
                trailing: p['id']?.toString() == state.selectedPatientId
                    ? const Icon(Icons.check_circle, color: CareColors.primary)
                    : null,
                onTap: () => Navigator.pop(context, p['id']?.toString()),
              ),
            const SizedBox(height: 8),
          ]),
        ),
      );
      if (pickedId != null) {
        await state.loadClinicianPatientDetails(pickedId, isDoctor: false);
      }
      return;
    }

    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 12),
          Text('Select patient', style: careText(18, weight: FontWeight.w800)),
          for (final p in _linked)
            ListTile(
              leading: CircleAvatar(
                  backgroundColor: CareColors.chip,
                  child: Text(p.split(' ').map((e) => e[0]).take(2).join(),
                      style: careText(14, weight: FontWeight.w800))),
              title: Text(p, style: careText(16, weight: FontWeight.w700)),
              trailing: p == _demoPatient ? const Icon(Icons.check_circle, color: CareColors.primary) : null,
              onTap: () => Navigator.pop(context, p),
            ),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (picked != null) setState(() => _demoPatient = picked);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        final patientName = _activePatientName(state);
        final isLive = !state.isDemoMode;
        final glucoseVal = isLive ? state.latestGlucoseValue : '104';
        final glucoseStatus = isLive ? state.latestGlucoseStatus : 'Optimal';
        final adherencePct = isLive ? state.medicationAdherencePercent : 85;
        final topAlert = isLive && state.alerts.isNotEmpty ? state.alerts.first : null;

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 20), children: [
              Row(children: [
                const Icon(Icons.monitor_heart_rounded, color: CareColors.primary, size: 36),
                const SizedBox(width: 6),
                Text('FiS7etk', style: careText(22, weight: FontWeight.w800, color: CareColors.primary)),
                Text(' Care', style: careText(22, weight: FontWeight.w700, color: CareColors.gray)),
                const Spacer(),
                HeaderActions(showDot: !isLive || state.alerts.isNotEmpty),
              ]),
              const SizedBox(height: 12),
              SoftCard(
                onTap: () => _pickPatient(state),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(children: [
                  CircleAvatar(
                      radius: 22,
                      backgroundColor: CareColors.chip,
                      child: Text(_initials(patientName),
                          style: careText(15, weight: FontWeight.w800, color: CareColors.primary))),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Patient: $patientName', style: careText(17, weight: FontWeight.w700))),
                  const Icon(Icons.keyboard_arrow_down_rounded, size: 28),
                ]),
              ),
              const SizedBox(height: 12),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: SoftCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        const CircleIcon(Icons.water_drop_outlined, size: 46),
                        const SizedBox(width: 8),
                        Expanded(child: Text('Latest reading', style: careText(15, weight: FontWeight.w700))),
                      ]),
                      const SizedBox(height: 14),
                      Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                        Text(glucoseVal, style: careText(34, weight: FontWeight.w800, color: CareColors.primary)),
                        const SizedBox(width: 8),
                        Text('mg/dL', style: careText(13, color: CareColors.gray)),
                      ]),
                      const SizedBox(height: 6),
                      StatusBadge(glucoseStatus),
                      const SizedBox(height: 14),
                      Text(
                        isLive && state.glucoseReadings.isNotEmpty
                            ? '${state.glucoseReadings.first['time']}'
                            : (isLive ? 'No reading shared' : 'Synced 3m ago'),
                        style: careText(12, color: CareColors.gray),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SoftCard(
                    child: Column(children: [
                      Row(children: [
                        const CircleIcon(Icons.medication_outlined, size: 46),
                        const SizedBox(width: 8),
                        Expanded(child: Text('Medication adherence', style: careText(15, weight: FontWeight.w700, height: 1.15))),
                      ]),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: 84,
                        height: 84,
                        child: Stack(alignment: Alignment.center, children: [
                          SizedBox.expand(
                            child: CircularProgressIndicator(
                                value: (adherencePct.clamp(0, 100)) / 100,
                                strokeWidth: 9,
                                color: CareColors.primary,
                                backgroundColor: CareColors.chip),
                          ),
                          Text('$adherencePct%', style: careText(16, weight: FontWeight.w700, color: CareColors.text)),
                        ]),
                      ),
                      const SizedBox(height: 6),
                      Text('This week', style: careText(12, color: CareColors.gray)),
                    ]),
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              Row(children: [
                Text('Alerts', style: careText(19, weight: FontWeight.w700)),
                const Spacer(),
                InkWell(
                  onTap: widget.onViewAlerts,
                  child: Row(children: [
                    Text('View all', style: careText(15, weight: FontWeight.w700, color: CareColors.primary)),
                    const Icon(Icons.chevron_right_rounded, color: CareColors.primary),
                  ]),
                ),
              ]),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: CareColors.redBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFF6D3D3)),
                ),
                child: Row(children: [
                  const CircleIcon(Icons.warning_amber_rounded, size: 56, bg: Color(0xFFFAC9C9), color: CareColors.red),
                  const SizedBox(width: 12),
                  Expanded(
                    child: topAlert != null
                        ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(topAlert['title'] ?? 'Health alert', style: careText(15, weight: FontWeight.w700)),
                            Text(topAlert['detail'] ?? '', style: careText(12.5, color: CareColors.text)),
                            Text(topAlert['time'] ?? '', style: careText(11, color: CareColors.gray)),
                          ])
                        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(isLive ? 'No active alerts' : 'High reading at 2:30 PM',
                                style: careText(15, weight: FontWeight.w700)),
                            if (!isLive) ...[
                              Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                                Text('320', style: careText(28, weight: FontWeight.w800, color: CareColors.red)),
                                const SizedBox(width: 8),
                                Text('mg/dL', style: careText(13, color: CareColors.gray)),
                              ]),
                              Text('This is above your target range.', style: careText(12, color: CareColors.text)),
                            ] else
                              Text('All monitored patients are currently within safe ranges.',
                                  style: careText(12, color: CareColors.text)),
                          ]),
                  ),
                  CallButton(onPressed: () => startCall(context, patientName)),
                ]),
              ),
              const SizedBox(height: 10),
              _NavTile(
                icon: Icons.medication_outlined,
                title: 'Missed medication',
                lines: const ['Evening dose reminders & adherence updates.'],
                onTap: widget.onViewAlerts,
              ),
              const SizedBox(height: 10),
              _NavTile(
                icon: Icons.bar_chart_rounded,
                title: 'Summary and reports',
                lines: const ['View trends and care insights'],
                onTap: widget.onOpenReports,
              ),
            ]),
          ),
        );
      },
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({required this.icon, required this.title, required this.lines, this.onTap});
  final IconData icon;
  final String title;
  final List<String> lines;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SoftCard(
        onTap: onTap,
        child: Row(children: [
          CircleIcon(icon, size: 58),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: careText(16, weight: FontWeight.w700)),
              for (final l in lines) Text(l, style: careText(13, color: CareColors.gray)),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, size: 28),
        ]),
      );
}
