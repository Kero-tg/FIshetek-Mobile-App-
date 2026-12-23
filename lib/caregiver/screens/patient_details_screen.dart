import 'package:flutter/material.dart';
import '../../data/app_state.dart';
import '../data/mock_data.dart';
import '../models/models.dart';
import '../theme/caregiver_theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/glucose_chart.dart';

class PatientDetailsScreen extends StatefulWidget {
  /// Defaults to the Michael Chen mock patient from the design.
  const PatientDetailsScreen({super.key, this.patient = MockData.michaelChen});
  final Patient patient;

  @override
  State<PatientDetailsScreen> createState() => _PatientDetailsScreenState();
}

class _PatientDetailsScreenState extends State<PatientDetailsScreen> {
  int _tab = 0;
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final p = widget.patient;
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  children: [
                    Row(children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.arrow_back_rounded,
                            color: CareColors.primary),
                        visualDensity: VisualDensity.compact,
                      ),
                      const CircleIcon(Icons.medical_services_outlined, size: 46),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('My patients',
                                  style: careText(21, weight: FontWeight.w800)),
                              Text('Monitor patient vitals & doctor plan',
                                  style: careText(12, color: CareColors.gray)),
                            ]),
                      ),
                      const HeaderActions(),
                    ]),
                    const SizedBox(height: 10),
                    _header(p),
                    const SizedBox(height: 10),
                    if (!state.shareWithCaregiver)
                      SoftCard(
                        padding: const EdgeInsets.all(16),
                        child: Row(children: [
                          const CircleIcon(Icons.lock_outline_rounded,
                              size: 44,
                              bg: CareColors.amberBg,
                              color: CareColors.amber),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '${state.name} has paused caregiver data sharing in Sharing & Permissions.',
                              style: careText(13.5,
                                  weight: FontWeight.w600,
                                  color: CareColors.text),
                            ),
                          ),
                        ]),
                      )
                    else ...[
                      _tabs(),
                      const SizedBox(height: 10),
                      if (_tab == 0) ..._overview(state),
                      if (_tab == 1) ..._history(state),
                      if (_tab == 2) ..._planTab(state),
                    ],
                  ],
                ),
              ),
              CareNavBar(
                items: const [
                  NavItemData(Icons.groups_rounded, 'Patients'),
                  NavItemData(Icons.notifications_none_rounded, 'Alerts'),
                  NavItemData(Icons.person_outline_rounded, 'Profile'),
                ],
                index: 0,
                onTap: (_) => Navigator.of(context).popUntil((r) => r.isFirst),
              ),
            ]),
          ),
        );
      },
    );
  }

  Widget _header(Patient p) => SoftCard(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          Container(
            width: 58,
            height: 58,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
                color: CareColors.chip, shape: BoxShape.circle),
            child: Text(p.initials, style: careText(19, weight: FontWeight.w800)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${p.name}, ${p.age}',
                  style: careText(16, weight: FontWeight.w800)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 4, children: [
                for (final c in p.conditions)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                        color: CareColors.chip.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(12)),
                    child: Text(c, style: careText(11, weight: FontWeight.w600)),
                  ),
              ]),
            ]),
          ),
          p.status == PatientStatus.stable
              ? const StatusBadge('Stable', showDot: true)
              : const StatusBadge('Needs attention',
                  kind: BadgeKind.alert, icon: Icons.error),
        ]),
      );

  Widget _tabs() {
    const names = ['Overview', 'History', 'Follow-up Plan'];
    return Row(children: [
      for (var i = 0; i < 3; i++)
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _tab = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              margin: EdgeInsets.only(right: i == 2 ? 0 : 4),
              padding: const EdgeInsets.symmetric(vertical: 11),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _tab == i
                    ? CareColors.primary
                    : CareColors.chip.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(names[i],
                  style: careText(13.5,
                      weight: FontWeight.w700,
                      color: _tab == i ? Colors.white : CareColors.ink)),
            ),
          ),
        ),
    ]);
  }

  List<Widget> _overview(AppState state) {
    final allowGlucose = state.isDataAllowed('Glucose readings');
    final allowBpWeight = state.isDataAllowed('Blood pressure & weight');
    final allowMeds = state.isDataAllowed('Medication data');

    return [
      if (allowGlucose)
        SoftCard(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Glucose trend',
                          style: careText(15,
                              weight: FontWeight.w800, color: CareColors.text)),
                      Text('Glucose (mg/dL)',
                          style: careText(10, color: CareColors.gray)),
                    ]),
              ),
              for (final d in const [7, 30, 90]) ...[
                GestureDetector(
                  onTap: () {
                    setState(() => _days = d);
                    if (!state.isDemoMode && state.selectedPatientId != null) {
                      state.loadReportsApi(
                        patientId: state.selectedPatientId!,
                        range: d == 7 ? '7 days' : (d == 30 ? '30 days' : '3 months'),
                      );
                    }
                  },
                  child: Container(
                    margin: const EdgeInsets.only(left: 6),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                    decoration: BoxDecoration(
                      color:
                          _days == d ? CareColors.primary : CareColors.mint,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text('${d}D',
                        style: careText(12,
                            weight: FontWeight.w800,
                            color: _days == d ? Colors.white : CareColors.ink)),
                  ),
                ),
              ],
            ]),
            const SizedBox(height: 8),
            if (!state.isDemoMode)
              Builder(builder: (_) {
                final series = state.selectedPatientReport['series'];
                final list = series is List ? series : const [];
                final values = list
                    .map((e) => e is Map ? (e['value'] as num?)?.toDouble() : null)
                    .whereType<double>()
                    .toList();
                final labels = list
                    .map((e) => e is Map ? e['label']?.toString() ?? '' : '')
                    .toList();
                if (values.length < 2) {
                  return SizedBox(
                    height: 120,
                    child: Center(
                      child: Text(
                        'No glucose readings available for this range yet.',
                        style: careText(12.5, color: CareColors.gray),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return GlucoseChart(
                  values: values,
                  labels: labels,
                  high: state.glucoseAlertThreshold.toDouble(),
                );
              })
            else
              GlucoseChart(
                values: MockData.glucoseValues(_days),
                labels: MockData.glucoseLabels(_days),
                high: state.glucoseAlertThreshold.toDouble(),
              ),
          ]),
        ),
      const SizedBox(height: 14),
      Text('Latest shared measurements',
          style: careText(15, weight: FontWeight.w800, color: CareColors.text)),
      const SizedBox(height: 8),
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: MeasurementCard(
              icon: Icons.water_drop_rounded,
              title: 'Glucose',
              value: allowGlucose
                  ? '${state.latestGlucoseValue} mg/dL'
                  : 'Hidden by patient',
              badge: allowGlucose ? state.latestGlucoseStatus : 'Private',
              synced: allowGlucose ? 'Live from patient' : 'Not shared',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: MeasurementCard(
              icon: Icons.favorite_rounded,
              title: 'Blood pressure',
              value: allowBpWeight
                  ? '${state.latestBpValue} mmHg'
                  : 'Hidden by patient',
              badge: allowBpWeight ? 'In target' : 'Private',
              synced: allowBpWeight ? 'Live from patient' : 'Not shared',
            ),
          ),
        ]),
      ),
      const SizedBox(height: 10),
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: MeasurementCard(
              icon: Icons.monitor_weight_rounded,
              title: 'Weight',
              value: allowBpWeight
                  ? '${state.latestWeightValue} kg'
                  : 'Hidden by patient',
              badge: allowBpWeight ? 'Stable' : 'Private',
              synced: allowBpWeight ? 'Live from patient' : 'Not shared',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: MeasurementCard(
              icon: Icons.medication_rounded,
              title: 'Medication adherence',
              value: allowMeds
                  ? '${state.medicationAdherencePercent}% today'
                  : 'Hidden by patient',
              badge: allowMeds ? 'On track' : 'Private',
              synced: allowMeds ? 'Live from patient' : 'Not shared',
            ),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      _readOnlyPlanCard(state),
    ];
  }

  /// Caregiver views the Doctor's follow-up plan READ-ONLY (cannot edit).
  Widget _readOnlyPlanCard(AppState state) => SoftCard(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text('Doctor follow-up plan',
                  style: careText(14,
                      weight: FontWeight.w800, color: CareColors.text)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: CareColors.mint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('Read-only',
                  style: careText(11,
                      weight: FontWeight.w700, color: CareColors.primary)),
            ),
          ]),
          const SizedBox(height: 4),
          Text(
            'Managed by ${state.doctorName} • Updated ${state.lastPlanUpdateTime}',
            style: careText(11.5, color: CareColors.gray),
          ),
          const SizedBox(height: 12),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _threshold(Icons.warning_amber_rounded, CareColors.red, 'High',
                'Above ${state.glucoseAlertThreshold}'),
            _threshold(Icons.warning_amber_rounded, CareColors.amber, 'Low',
                'Below ${state.glucoseLowThreshold}'),
            _threshold(Icons.calendar_today_outlined, CareColors.primary,
                'Check-in', state.dailyCheckInRequired ? 'On' : 'Off'),
            _threshold(Icons.notifications_active_outlined, CareColors.primary,
                'Notify', state.notifyCaregiverOnAlert ? 'On' : 'Off'),
          ]),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: CareColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              state.doctorPlanNotes,
              style: careText(12.5, color: CareColors.text),
            ),
          ),
        ]),
      );

  Widget _threshold(IconData icon, Color color, String title, String sub) =>
      Expanded(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 4),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: careText(11.5,
                      weight: FontWeight.w800, color: CareColors.text)),
              Text(sub,
                  style: careText(11,
                      weight: FontWeight.w600, color: CareColors.gray)),
            ]),
          ),
        ]),
      );

  List<Widget> _history(AppState state) {
    if (!state.isDataAllowed('Glucose readings')) {
      return [
        SoftCard(
          child: Text(
            'Glucose history is currently set to private by the patient.',
            style: careText(14, color: CareColors.gray),
          ),
        ),
      ];
    }
    return [
      Text('Recent glucose readings',
          style: careText(15, weight: FontWeight.w800, color: CareColors.text)),
      const SizedBox(height: 8),
      for (final r in state.glucoseReadings) ...[
        SoftCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            const CircleIcon(Icons.water_drop_outlined, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${r['value']} mg/dL',
                        style: careText(16,
                            weight: FontWeight.w800, color: CareColors.text)),
                    Text(
                      '${r['time']} • ${r['tag']}${(r['note'] ?? '').toString().isNotEmpty ? ' • ${r['note']}' : ''}',
                      style: careText(12, color: CareColors.gray),
                    ),
                  ]),
            ),
            StatusBadge('${r['status']}'),
          ]),
        ),
        const SizedBox(height: 8),
      ],
    ];
  }

  List<Widget> _planTab(AppState state) => [
        if (state.isDataAllowed('Medication data')) ...[
          Text('Medication schedule',
              style: careText(15,
                  weight: FontWeight.w800, color: CareColors.text)),
          const SizedBox(height: 8),
          for (final m in state.medications) ...[
            SoftCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                const CircleIcon(Icons.medication_rounded, size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${m['name']}',
                            style: careText(16,
                                weight: FontWeight.w800,
                                color: CareColors.text)),
                        Text(
                          '${m['dose']} • ${m['taken'] == 'true' ? 'Taken' : 'Pending'}',
                          style: careText(12, color: CareColors.gray),
                        ),
                      ]),
                ),
                Text('${m['time']}',
                    style: careText(14,
                        weight: FontWeight.w700, color: CareColors.primary)),
              ]),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 6),
        ],
        Text('Doctor care goals (read-only)',
            style: careText(15, weight: FontWeight.w800, color: CareColors.text)),
        const SizedBox(height: 8),
        SoftCard(
          child: Column(children: [
            for (final g in state.followUps)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [
                  const Icon(Icons.check_circle_rounded,
                      color: CareColors.primary, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                      child:
                          Text(g, style: careText(14, color: CareColors.text))),
                ]),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        _readOnlyPlanCard(state),
      ];
}
