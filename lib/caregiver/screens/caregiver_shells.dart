import 'package:flutter/material.dart';
import '../../data/app_state.dart';
import '../theme/caregiver_theme.dart';
import '../widgets/common.dart';
import 'alerts_screen.dart';
import 'caregiver_home_screen.dart';
import 'patients_screen.dart';

/// Simple stand-in for Reports / Profile tabs.
class _SimpleTab extends StatelessWidget {
  const _SimpleTab({
    required this.title,
    required this.rows,
    this.showLogout = false,
    this.showCareActions = false,
  });
  final String title;
  final List<(IconData, String, String)> rows;
  final bool showLogout;
  final bool showCareActions;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          bottom: false,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Row(children: [
              Expanded(child: Text(title, style: careText(26, weight: FontWeight.w800))),
              const HeaderActions(),
            ]),
            const SizedBox(height: 14),
            for (final r in rows) ...[
              SoftCard(
                child: Row(children: [
                  CircleIcon(r.$1, size: 48),
                  const SizedBox(width: 12),
                  Expanded(child: Text(r.$2, style: careText(15, weight: FontWeight.w700))),
                  Text(r.$3, style: careText(15, weight: FontWeight.w800, color: CareColors.primary)),
                ]),
              ),
              const SizedBox(height: 10),
            ],
            if (showCareActions) ...[
              SoftCard(
                onTap: () => Navigator.pushNamed(context, '/caregiver-patients'),
                child: Row(children: [
                  const CircleIcon(Icons.groups_rounded, size: 48),
                  const SizedBox(width: 12),
                  Expanded(child: Text('My patients', style: careText(15, weight: FontWeight.w700))),
                  const Icon(Icons.chevron_right_rounded, color: CareColors.gray),
                ]),
              ),
              const SizedBox(height: 10),
              SoftCard(
                onTap: () => Navigator.pushNamed(context, '/caregiver-link'),
                child: Row(children: [
                  const CircleIcon(Icons.qr_code_rounded, size: 48),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Link a patient', style: careText(15, weight: FontWeight.w700))),
                  const Icon(Icons.chevron_right_rounded, color: CareColors.gray),
                ]),
              ),
              const SizedBox(height: 18),
            ],
            if (showLogout)
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await AppState.instance.logoutApi();
                    if (!context.mounted) return;
                    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CareColors.red,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Log Out', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                ),
              ),
          ]),
        ),
      );
}

/// Caregiver shell: Home / Alerts / Reports / Profile.
class CaregiverHomeShell extends StatefulWidget {
  const CaregiverHomeShell({super.key});
  @override
  State<CaregiverHomeShell> createState() => _CaregiverHomeShellState();
}

class _CaregiverHomeShellState extends State<CaregiverHomeShell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: AppState.instance,
        builder: (context, _) {
          final state = AppState.instance;
          final isLive = !state.isDemoMode;
          final report = state.selectedPatientReport;
          final avgStr = isLive
              ? '${report['average'] ?? state.latestGlucoseValue}'
              : '118';
          final adherenceStr =
              isLive ? '${report['adherence_percent'] ?? state.medicationAdherencePercent}%' : '85%';
          final countStr = isLive ? '${state.glucoseReadings.length}' : '24';

          return Scaffold(
            body: IndexedStack(index: _i, children: [
              CaregiverHomeScreen(
                onViewAlerts: () => setState(() => _i = 1),
                onOpenReports: () => setState(() => _i = 2),
              ),
              const AlertsScreen(),
              _SimpleTab(title: 'Reports', rows: [
                (
                  Icons.water_drop_outlined,
                  isLive ? 'Average glucose' : 'Average glucose (mock)',
                  avgStr,
                ),
                (Icons.medication_outlined, 'Adherence this week', adherenceStr),
                (Icons.bar_chart_rounded, 'Readings logged', countStr),
              ]),
              const _SimpleTab(
                title: 'Profile',
                showLogout: true,
                showCareActions: true,
                rows: [
                  (Icons.person_outline_rounded, 'Caregiver account', 'Active'),
                  (Icons.settings_outlined, 'Notifications', 'On'),
                ],
              ),
            ]),
            bottomNavigationBar: CareNavBar(
              index: _i,
              onTap: (v) => setState(() => _i = v),
              items: [
                const NavItemData(Icons.home_outlined, 'Home'),
                NavItemData(
                  Icons.notifications_none_rounded,
                  'Alerts',
                  badge: state.alerts.isNotEmpty ? state.alerts.length : null,
                ),
                const NavItemData(Icons.bar_chart_rounded, 'Reports'),
                const NavItemData(Icons.person_outline_rounded, 'Profile'),
              ],
            ),
          );
        },
      );
}

/// Patient-management shell: Patients / Alerts / Profile.
class PatientsShell extends StatefulWidget {
  const PatientsShell({super.key});
  @override
  State<PatientsShell> createState() => _PatientsShellState();
}

class _PatientsShellState extends State<PatientsShell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(index: _i, children: const [
          PatientsScreen(),
          AlertsScreen(),
          _SimpleTab(
            title: 'Profile',
            showLogout: true,
            rows: [
              (Icons.person_outline_rounded, 'Caregiver account', 'Active'),
              (Icons.settings_outlined, 'Notifications', 'On'),
            ],
          ),
        ]),
        bottomNavigationBar: CareNavBar(
          index: _i,
          onTap: (v) => setState(() => _i = v),
          items: const [
            NavItemData(Icons.groups_rounded, 'Patients'),
            NavItemData(Icons.notifications_none_rounded, 'Alerts'),
            NavItemData(Icons.person_outline_rounded, 'Profile'),
          ],
        ),
      );
}
