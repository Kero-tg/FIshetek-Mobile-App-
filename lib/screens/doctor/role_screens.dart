import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../theme/app_theme.dart';

AppBar roleHeader(String title) => AppBar(title: Text(title));

class CaregiverProfileScreen extends StatefulWidget {
  const CaregiverProfileScreen({super.key});
  @override
  State<CaregiverProfileScreen> createState() => _CaregiverProfileScreenState();
}

class _CaregiverProfileScreenState extends State<CaregiverProfileScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(text: 'Mona Hassan');
  final relationship = TextEditingController(text: 'Spouse');
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: roleHeader('Caregiver Profile'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Set up your profile',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Add the details used to identify you',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 28),
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Full name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Name is required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: relationship,
                  decoration: const InputDecoration(
                    labelText: 'Relationship',
                    hintText: 'Parent, spouse, or guardian',
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Relationship is required'
                      : null,
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: () {
                    if (!form.currentState!.validate()) return;
                    AppState.instance.name = name.text;
                    AppState.instance.profileSetupComplete = true;
                    Navigator.pushNamed(context, '/caregiver-link');
                  },
                  child: const Text('Continue'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CaregiverLinkScreen extends StatefulWidget {
  const CaregiverLinkScreen({super.key});
  @override
  State<CaregiverLinkScreen> createState() => _CaregiverLinkScreenState();
}

class _CaregiverLinkScreenState extends State<CaregiverLinkScreen> {
  final code = TextEditingController();
  String status = '';
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: roleHeader('Link a Patient'),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Request patient access',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Enter the patient sharing code',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 28),
            TextField(
              controller: code,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Patient code',
                prefixIcon: Icon(Icons.qr_code_rounded),
              ),
            ),
            const SizedBox(height: 16),
            if (status.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.mint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  status,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            const Spacer(),
            ElevatedButton(
              onPressed: () {
                if (code.text.trim().isEmpty) {
                  setState(() => status = 'Enter a patient sharing code');
                  return;
                }
                setState(() => status = 'Request sent to the patient');
                AppState.instance.accessRequests.add(code.text.trim());
              },
              child: const Text('Send Request'),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.pushNamedAndRemoveUntil(
                context,
                '/caregiver-home',
                (_) => false,
              ),
              child: const Text('Continue to dashboard'),
            ),
          ],
        ),
      ),
    ),
  );
}

class CaregiverDashboardScreen extends StatefulWidget {
  const CaregiverDashboardScreen({super.key});
  @override
  State<CaregiverDashboardScreen> createState() =>
      _CaregiverDashboardScreenState();
}

class _CaregiverDashboardScreenState extends State<CaregiverDashboardScreen> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    Widget body;
    if (tab == 0) {
      body = ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Your patients',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          ...AppState.instance.linkedPatients.map(
            (patient) => Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: const CircleAvatar(
                  backgroundColor: AppColors.mint,
                  child: Icon(Icons.person, color: AppColors.primary),
                ),
                title: Text(
                  patient,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: const Text('Last reading: 128 mg/dL'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  AppState.instance.selectedPatient = patient;
                  Navigator.pushNamed(context, '/caregiver-patient');
                },
              ),
            ),
          ),
          OutlinedButton.icon(
            onPressed: () => Navigator.pushNamed(context, '/caregiver-link'),
            icon: const Icon(Icons.person_add_outlined),
            label: const Text('Request another patient'),
          ),
        ],
      );
    } else if (tab == 1) {
      body = const CaregiverAlertsView();
    } else {
      body = ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Weekly summary',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 12),
                Text('3 readings in range'),
                Text('1 medication missed'),
              ],
            ),
          ),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Caregiver Dashboard'),
        actions: [
          IconButton(
            onPressed: () => Navigator.pushNamed(context, '/caregiver-alerts'),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
        ],
      ),
      body: SafeArea(child: body),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: tab,
        onTap: (v) => setState(() => tab = v),
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.muted,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outline),
            label: 'Patients',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications_none),
            label: 'Alerts',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.insights_outlined),
            label: 'Reports',
          ),
        ],
      ),
    );
  }
}

class CaregiverAlertsView extends StatelessWidget {
  const CaregiverAlertsView({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: AppState.instance.alerts
        .map(
          (a) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a['title']!,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  a['detail']!,
                  style: const TextStyle(color: AppColors.muted),
                ),
                Text(
                  a['time']!,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        )
        .toList(),
  );
}

class CaregiverPatientScreen extends StatelessWidget {
  const CaregiverPatientScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: roleHeader(AppState.instance.selectedPatient),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Latest glucose', style: TextStyle(color: Colors.white70)),
                SizedBox(height: 6),
                Text(
                  '128 mg/dL',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Before meal · 9:20 AM',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            tileColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            leading: const Icon(
              Icons.insights_outlined,
              color: AppColors.primary,
            ),
            title: const Text('View report'),
            onTap: () => Navigator.pushNamed(context, '/reports'),
          ),
          const SizedBox(height: 10),
          ListTile(
            tileColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            leading: const Icon(
              Icons.notifications_outlined,
              color: AppColors.red,
            ),
            title: const Text('View alerts'),
            onTap: () => Navigator.pushNamed(context, '/caregiver-alerts'),
          ),
        ],
      ),
    ),
  );
}

class CaregiverAlertsScreen extends StatelessWidget {
  const CaregiverAlertsScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: roleHeader('Alerts'), body: const CaregiverAlertsView());
}

class RequestDeclinedScreen extends StatelessWidget {
  const RequestDeclinedScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircleAvatar(
              radius: 48,
              backgroundColor: Color(0xFFFFEAE7),
              child: Icon(Icons.close_rounded, color: AppColors.red, size: 48),
            ),
            const SizedBox(height: 20),
            const Text(
              'Access declined',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            const Text(
              'The patient did not approve this access request.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: () => Navigator.pushNamedAndRemoveUntil(
                context,
                '/caregiver-link',
                (_) => false,
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    ),
  );
}

class DoctorProfileScreen extends StatefulWidget {
  const DoctorProfileScreen({super.key});
  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(text: 'Dr. Khaled Mansour');
  final specialty = TextEditingController(text: 'Endocrinology');
  final license = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: roleHeader('Doctor Profile'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: form,
            child: Column(
              children: [
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Full name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: specialty,
                  decoration: const InputDecoration(labelText: 'Specialty'),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: license,
                  decoration: const InputDecoration(
                    labelText: 'Medical license',
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: () {
                    if (!form.currentState!.validate()) return;
                    AppState.instance.name = name.text;
                    AppState.instance.profileSetupComplete = true;
                    Navigator.pushNamed(context, '/doctor-request');
                  },
                  child: const Text('Continue'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DoctorRequestScreen extends StatefulWidget {
  const DoctorRequestScreen({super.key});
  @override
  State<DoctorRequestScreen> createState() => _DoctorRequestScreenState();
}

class _DoctorRequestScreenState extends State<DoctorRequestScreen> {
  final code = TextEditingController();
  String status = '';
  bool isError = false;

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: roleHeader('Request Patient Access'),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Connect to a patient',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter the patient sharing code (Demo code: ${AppState.instance.shareCode})',
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 28),
            TextField(
              controller: code,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Sharing code',
                hintText: '482915',
                prefixIcon: Icon(Icons.link_rounded),
              ),
            ),
            if (status.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                status,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: isError ? AppColors.red : AppColors.primary,
                ),
              ),
            ],
            const Spacer(),
            ElevatedButton(
              onPressed: () {
                final c = code.text.trim();
                if (c.isEmpty) {
                  setState(() {
                    isError = true;
                    status = 'Enter a sharing code';
                  });
                  return;
                }
                final res = AppState.instance.sendLinkRequest(
                  requesterName: AppState.instance.doctorName,
                  requesterRole: 'Doctor',
                  code: c,
                );
                if (res == 'sent') {
                  setState(() {
                    isError = false;
                    status =
                        'Request sent to ${AppState.instance.name}! Waiting for approval in Sharing & Notifications.';
                  });
                } else if (res == 'declined') {
                  setState(() {
                    isError = true;
                    status = 'Request was declined by the patient.';
                  });
                } else {
                  setState(() {
                    isError = true;
                    status =
                        'Invalid code. Use ${AppState.instance.shareCode} (or 0xxxxx to simulate decline).';
                  });
                }
              },
              child: const Text('Send Access Request'),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.pushNamedAndRemoveUntil(
                context,
                '/doctor-home',
                (_) => false,
              ),
              child: const Text('Continue to dashboard'),
            ),
          ],
        ),
      ),
    ),
  );
}

class DoctorDashboardScreen extends StatefulWidget {
  const DoctorDashboardScreen({super.key});
  @override
  State<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    Widget body;
    if (tab == 0) {
      body = ListView(
        padding: const EdgeInsets.all(20),
        children: AppState.instance.linkedPatients
            .map(
              (patient) => Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.mint,
                    child: Icon(Icons.person, color: AppColors.primary),
                  ),
                  title: Text(
                    patient,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: const Text('Review recent health overview'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    AppState.instance.selectedPatient = patient;
                    Navigator.pushNamed(context, '/doctor-patient');
                  },
                ),
              ),
            )
            .toList(),
      );
    } else if (tab == 1) {
      body = const DoctorAlertsView();
    } else {
      body = DoctorProfileView(
        onLogout: () {
          AppState.instance.isLoggedIn = false;
          Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
        },
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Patients'),
        actions: [
          IconButton(
            onPressed: () => Navigator.pushNamed(context, '/doctor-alerts'),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          IconButton(
            onPressed: () =>
                Navigator.pushNamed(context, '/doctor-profile-settings'),
            icon: const Icon(Icons.person_outline),
          ),
        ],
      ),
      body: SafeArea(child: body),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: tab,
        onTap: (v) => setState(() => tab = v),
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.muted,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outline),
            label: 'Patients',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications_none),
            label: 'Alerts',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class DoctorAlertsView extends StatelessWidget {
  const DoctorAlertsView({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: AppState.instance,
    builder: (context, _) {
      final items = AppState.instance.notificationsFor('Doctor');
      return ListView(
        padding: const EdgeInsets.all(20),
        children: items
            .map(
              (n) => Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: n.category == 'Critical'
                        ? AppColors.red.withValues(alpha: 0.35)
                        : AppColors.border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            n.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: n.category == 'Critical'
                                  ? AppColors.red
                                  : AppColors.text,
                            ),
                          ),
                        ),
                        Text(
                          n.time,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      n.detail,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      );
    },
  );
}

class DoctorProfileView extends StatelessWidget {
  final VoidCallback onLogout;
  const DoctorProfileView({super.key, required this.onLogout});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      const CircleAvatar(
        radius: 42,
        backgroundColor: AppColors.primary,
        child: Icon(Icons.person, color: Colors.white, size: 44),
      ),
      const SizedBox(height: 12),
      Center(
        child: Text(
          AppState.instance.name.isEmpty ? 'Doctor' : AppState.instance.name,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
      ),
      const SizedBox(height: 24),
      ElevatedButton(
        onPressed: onLogout,
        style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
        child: const Text('Log Out'),
      ),
    ],
  );
}

class DoctorPatientScreen extends StatefulWidget {
  const DoctorPatientScreen({super.key});
  @override
  State<DoctorPatientScreen> createState() => _DoctorPatientScreenState();
}

class _DoctorPatientScreenState extends State<DoctorPatientScreen> {
  int tab = 0;

  Future<void> _openEditPlanSheet(AppState state) async {
    final highCtrl =
        TextEditingController(text: '${state.glucoseAlertThreshold}');
    final lowCtrl = TextEditingController(text: '${state.glucoseLowThreshold}');
    final notesCtrl = TextEditingController(text: state.doctorPlanNotes);
    var checkIn = state.dailyCheckInRequired;
    var notifyCg = state.notifyCaregiverOnAlert;
    String? error;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            20 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Edit Follow-up Plan',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Changes sync to Patient & Caregiver with a notification.',
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: lowCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Low threshold (mg/dL)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: highCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'High threshold (mg/dL)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Doctor follow-up instructions',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppColors.primary,
                  title: const Text('Require daily check-in'),
                  value: checkIn,
                  onChanged: (v) => setModal(() => checkIn = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppColors.primary,
                  title: const Text('Notify caregiver on critical alerts'),
                  value: notifyCg,
                  onChanged: (v) => setModal(() => notifyCg = v),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      error!,
                      style: const TextStyle(
                        color: AppColors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ElevatedButton(
                  onPressed: () {
                    final h = int.tryParse(highCtrl.text.trim());
                    final l = int.tryParse(lowCtrl.text.trim());
                    if (h == null || l == null || l >= h || l < 40 || h > 400) {
                      setModal(
                        () => error =
                            'Enter valid thresholds (Low >= 40, High <= 400, Low < High).',
                      );
                      return;
                    }
                    state.updateDoctorPlan(
                      highThreshold: h,
                      lowThreshold: l,
                      checkInRequired: checkIn,
                      notifyCaregiver: notifyCg,
                      planNotes: notesCtrl.text.trim().isEmpty
                          ? state.doctorPlanNotes
                          : notesCtrl.text.trim(),
                    );
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Plan updated — Patient & Caregiver notified',
                        ),
                      ),
                    );
                  },
                  child: const Text('Save Follow-up Plan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addGoalDialog(AppState state) async {
    final ctrl = TextEditingController();
    final added = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Care Goal'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            hintText: 'e.g. Walk 20 mins after dinner',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (added != null && added.isNotEmpty) {
      state.addFollowUpTask(added);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Care goal added — Patient & Caregiver notified'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        final allowGlucose =
            state.shareWithDoctor && state.isDataAllowed('Glucose readings');
        final allowBpWeight =
            state.shareWithDoctor &&
            state.isDataAllowed('Blood pressure & weight');
        final allowMeds =
            state.shareWithDoctor && state.isDataAllowed('Medication data');

        Widget body;
        if (!state.shareWithDoctor) {
          body = const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Patient has paused Doctor sharing in Sharing & Permissions.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, fontSize: 15),
              ),
            ),
          );
        } else if (tab == 0) {
          body = ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Patient clinical overview',
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      allowGlucose
                          ? '${state.latestGlucoseValue} mg/dL'
                          : 'Private',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      allowGlucose
                          ? 'Latest glucose • ${state.latestGlucoseStatus}'
                          : 'Glucose hidden by patient',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Card(
                      child: ListTile(
                        title: const Text('Blood Pressure'),
                        subtitle: Text(
                          allowBpWeight
                              ? '${state.latestBpValue} mmHg'
                              : 'Hidden',
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Card(
                      child: ListTile(
                        title: const Text('Med Adherence'),
                        subtitle: Text(
                          allowMeds
                              ? '${state.medicationAdherencePercent}% today'
                              : 'Hidden',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ListTile(
                tileColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                title: const Text('Alert thresholds (Low – High)'),
                subtitle: Text(
                  '${state.glucoseLowThreshold} – ${state.glucoseAlertThreshold} mg/dL',
                ),
                trailing: const Icon(Icons.tune_rounded),
                onTap: () => Navigator.pushNamed(context, '/threshold'),
              ),
            ],
          );
        } else if (tab == 1) {
          body = ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (!allowGlucose)
                const Card(
                  child: ListTile(
                    title: Text('Glucose history is private'),
                  ),
                )
              else
                ...state.glucoseReadings.map(
                  (r) => Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.water_drop_outlined,
                        color: AppColors.primary,
                      ),
                      title: Text('${r['value']} mg/dL • ${r['status']}'),
                      subtitle: Text('${r['time']} • ${r['tag']}'),
                    ),
                  ),
                ),
            ],
          );
        } else {
          body = ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Follow-up Plan & Thresholds',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _openEditPlanSheet(state),
                          icon: const Icon(Icons.edit_rounded, size: 18),
                          label: const Text('Edit'),
                        ),
                      ],
                    ),
                    Text(
                      'Thresholds: ${state.glucoseLowThreshold} – ${state.glucoseAlertThreshold} mg/dL',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      state.doctorPlanNotes,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Care Goals (Synced to Patient & Caregiver)',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
              const SizedBox(height: 8),
              ...List.generate(
                state.followUps.length,
                (i) => Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.check_circle_outline,
                      color: AppColors.primary,
                    ),
                    title: Text(state.followUps[i]),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: AppColors.red),
                      onPressed: () => state.removeFollowUpTask(i),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () => _addGoalDialog(state),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Care Goal to Plan'),
              ),
            ],
          );
        }
        return Scaffold(
          appBar: roleHeader(state.selectedPatient),
          body: SafeArea(
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8EFED),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: List.generate(3, (i) {
                      const titles = ['Overview', 'History', 'Plan (Edit)'];
                      return Expanded(
                        child: InkWell(
                          onTap: () => setState(() => tab = i),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: tab == i ? Colors.white : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Text(
                              titles[i],
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: tab == i
                                    ? AppColors.primary
                                    : AppColors.muted,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                Expanded(child: body),
              ],
            ),
          ),
        );
      },
    );
  }
}

class AlertThresholdScreen extends StatefulWidget {
  const AlertThresholdScreen({super.key});
  @override
  State<AlertThresholdScreen> createState() => _AlertThresholdScreenState();
}

class _AlertThresholdScreenState extends State<AlertThresholdScreen> {
  double threshold = AppState.instance.glucoseAlertThreshold.toDouble();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: roleHeader('Alert Threshold'),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Glucose alert threshold',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 20),
              Text(
                '${threshold.round()} mg/dL',
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              Slider(
                value: threshold,
                min: 150,
                max: 400,
                divisions: 25,
                activeColor: AppColors.primary,
                onChanged: (v) => setState(() => threshold = v),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () {
                  final s = AppState.instance;
                  s.updateDoctorPlan(
                    highThreshold: threshold.round(),
                    lowThreshold: s.glucoseLowThreshold,
                    checkInRequired: s.dailyCheckInRequired,
                    notifyCaregiver: s.notifyCaregiverOnAlert,
                    planNotes: s.doctorPlanNotes,
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Threshold saved — Patient & Caregiver notified',
                      ),
                    ),
                  );
                  Navigator.pop(context);
                },
                child: const Text('Save Threshold'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DoctorAlertsScreen extends StatelessWidget {
  const DoctorAlertsScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: roleHeader('Alerts'), body: const DoctorAlertsView());
}

class DoctorProfileSettingsScreen extends StatelessWidget {
  const DoctorProfileSettingsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: roleHeader('Doctor Profile'),
    body: DoctorProfileView(
      onLogout: () {
        AppState.instance.isLoggedIn = false;
        Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
      },
    ),
  );
}
