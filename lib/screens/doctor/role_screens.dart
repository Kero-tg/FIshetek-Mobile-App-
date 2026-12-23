import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/api_feedback.dart';

AppBar roleHeader(String title) => AppBar(title: Text(title));

class CaregiverProfileScreen extends StatefulWidget {
  const CaregiverProfileScreen({super.key});
  @override
  State<CaregiverProfileScreen> createState() => _CaregiverProfileScreenState();
}

class _CaregiverProfileScreenState extends State<CaregiverProfileScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(
    text: AppState.instance.name.isEmpty ? 'Mona Hassan' : AppState.instance.name,
  );
  final phone = TextEditingController(text: AppState.instance.caregiverPhone);
  final relationship = TextEditingController(text: 'Spouse');
  bool loading = false;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    relationship.dispose();
    super.dispose();
  }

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
                  validator: (v) => v == null || v.trim().length < 2
                      ? 'Full name is required'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone number',
                    hintText: '+201000000000',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: (v) => v == null || v.trim().length < 6
                      ? 'Enter a valid phone number'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: relationship,
                  decoration: const InputDecoration(
                    labelText: 'Relationship',
                    hintText: 'Parent, spouse, or guardian',
                  ),
                  validator: (v) => v == null || v.trim().length < 2
                      ? 'Relationship is required'
                      : null,
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: loading
                      ? null
                      : () async {
                          if (!form.currentState!.validate()) return;
                          setState(() => loading = true);
                          try {
                            await AppState.instance.saveCaregiverProfileApi(
                              fullName: name.text.trim(),
                              phone: phone.text.trim(),
                              relationship: relationship.text.trim(),
                            );
                            if (!context.mounted) return;
                            Navigator.pushNamed(context, '/caregiver-link');
                          } catch (e) {
                            if (!context.mounted) return;
                            showErrorSnackBar(context, e);
                          } finally {
                            if (mounted) setState(() => loading = false);
                          }
                        },
                  child: loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Continue'),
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
              onPressed: () async {
                final c = code.text.trim();
                if (c.isEmpty) {
                  setState(() => status = 'Enter a patient sharing code');
                  return;
                }
                try {
                  final res = await AppState.instance.requestPatientLinkApi(c);
                  if (!mounted) return;
                  setState(() {
                    status = res == 'sent'
                        ? 'Request sent to the patient'
                        : res == 'declined'
                        ? 'Request was declined'
                        : 'Invalid patient code';
                  });
                } catch (e) {
                  if (!mounted) return;
                  setState(() => status = formatApiError(e));
                }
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
                subtitle: Text(
                  AppState.instance.glucoseReadings.isNotEmpty
                      ? 'Last reading: ${AppState.instance.latestGlucoseValue} mg/dL'
                      : 'No readings yet',
                ),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Latest glucose', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 6),
                Text(
                  AppState.instance.glucoseReadings.isNotEmpty
                      ? '${AppState.instance.latestGlucoseValue} mg/dL'
                      : '-- mg/dL',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  AppState.instance.glucoseReadings.isNotEmpty
                      ? '${AppState.instance.glucoseReadings.first['tag'] ?? ''} · ${AppState.instance.glucoseReadings.first['time'] ?? ''}'
                      : 'No readings recorded yet',
                  style: const TextStyle(color: Colors.white),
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
  final name = TextEditingController(
    text: AppState.instance.name.isEmpty
        ? 'Dr. Khaled Mansour'
        : AppState.instance.name,
  );
  final phone = TextEditingController(text: AppState.instance.doctorPhone);
  final specialty = TextEditingController(text: 'Endocrinology');
  final license = TextEditingController(text: AppState.instance.doctorLicense);
  bool loading = false;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    specialty.dispose();
    license.dispose();
    super.dispose();
  }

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
                  validator: (v) => v == null || v.trim().length < 2
                      ? 'Full name is required'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone number',
                    hintText: '+201000000000',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: (v) => v == null || v.trim().length < 6
                      ? 'Valid phone number is required'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: specialty,
                  decoration: const InputDecoration(labelText: 'Specialty / Clinic'),
                  validator: (v) => v == null || v.trim().length < 2
                      ? 'Specialty is required'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: license,
                  decoration: const InputDecoration(
                    labelText: 'Medical license',
                  ),
                  validator: (v) => v == null || v.trim().length < 2
                      ? 'Medical license is required'
                      : null,
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: loading
                      ? null
                      : () async {
                          if (!form.currentState!.validate()) return;
                          setState(() => loading = true);
                          try {
                            await AppState.instance.saveDoctorProfileApi(
                              fullName: name.text.trim(),
                              phone: phone.text.trim(),
                              specialtyClinic: specialty.text.trim(),
                              licenseNumber: license.text.trim(),
                            );
                            if (!context.mounted) return;
                            Navigator.pushNamed(context, '/doctor-request');
                          } catch (e) {
                            if (!context.mounted) return;
                            showErrorSnackBar(context, e);
                          } finally {
                            if (mounted) setState(() => loading = false);
                          }
                        },
                  child: loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Continue'),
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
              onPressed: () async {
                final c = code.text.trim();
                if (c.isEmpty) {
                  setState(() {
                    isError = true;
                    status = 'Enter a sharing code';
                  });
                  return;
                }
                try {
                  final res = await AppState.instance.requestPatientLinkApi(c);
                  if (!mounted) return;
                  if (res == 'sent') {
                    setState(() {
                      isError = false;
                      status =
                          'Access request sent! Waiting for patient approval in Sharing & Notifications.';
                    });
                  } else if (res == 'declined') {
                    setState(() {
                      isError = true;
                      status = 'Request was declined by the patient.';
                    });
                  } else {
                    setState(() {
                      isError = true;
                      status = AppState.instance.isDemoMode
                          ? 'Invalid code. Use ${AppState.instance.shareCode} (or 0xxxxx to simulate decline).'
                          : 'No patient found with sharing code $c.';
                    });
                  }
                } catch (e) {
                  if (!mounted) return;
                  setState(() {
                    isError = true;
                    status = formatApiError(e);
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
        onLogout: () async {
          await AppState.instance.logoutApi();
          if (!context.mounted) return;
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
      final state = AppState.instance;
      final List<({String title, String detail, String time, bool isCritical})>
          items;
      if (!state.isDemoMode) {
        items = state.alerts
            .map(
              (a) => (
                title: a['title'] ?? 'Alert',
                detail: a['patient_name']?.isNotEmpty == true
                    ? '${a['patient_name']} • ${a['detail'] ?? ''}'
                    : (a['detail'] ?? ''),
                time: a['time'] ?? '',
                isCritical: a['severity'] == 'Critical',
              ),
            )
            .toList();
      } else {
        items = state
            .notificationsFor('Doctor')
            .map(
              (n) => (
                title: n.title,
                detail: n.detail,
                time: n.time,
                isCritical: n.category == 'Critical',
              ),
            )
            .toList();
      }

      if (items.isEmpty) {
        return const Center(child: Text('No patient alerts yet.'));
      }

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
                    color: n.isCritical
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
                              color: n.isCritical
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
                  onPressed: () async {
                    final h = int.tryParse(highCtrl.text.trim());
                    final l = int.tryParse(lowCtrl.text.trim());
                    if (h == null || l == null || l >= h || l < 40 || h > 400) {
                      setModal(
                        () => error =
                            'Enter valid thresholds (Low >= 40, High <= 400, Low < High).',
                      );
                      return;
                    }
                    try {
                      await state.updateDoctorPlanApi(
                        patientId: state.selectedPatientId ?? 'demo',
                        highThreshold: h,
                        lowThreshold: l,
                        checkInRequired: checkIn,
                        notifyCaregiver: notifyCg,
                        planNotes: notesCtrl.text.trim().isEmpty
                            ? state.doctorPlanNotes
                            : notesCtrl.text.trim(),
                      );
                      if (!ctx.mounted || !mounted) return;
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Plan updated — Patient & Caregiver notified',
                          ),
                        ),
                      );
                    } catch (e) {
                      if (ctx.mounted) {
                        setModal(() => error = formatApiError(e));
                      }
                    }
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
      try {
        if (state.isDemoMode) {
          state.addFollowUpTask(added);
        } else {
          final updatedTasks = List<String>.from(state.followUps)..add(added);
          await state.updateDoctorPlanApi(
            patientId: state.selectedPatientId ?? 'demo',
            highThreshold: state.glucoseAlertThreshold,
            lowThreshold: state.glucoseLowThreshold,
            checkInRequired: state.dailyCheckInRequired,
            notifyCaregiver: state.notifyCaregiverOnAlert,
            planNotes: state.doctorPlanNotes,
            tasks: updatedTasks,
          );
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Care goal added — Patient & Caregiver notified'),
            ),
          );
        }
      } catch (e) {
        if (mounted) showErrorSnackBar(context, e);
      }
    }
    ctrl.dispose();
  }

  Future<void> _prescribeMedicationDialog(AppState state) async {
    final nameCtrl = TextEditingController();
    final doseCtrl = TextEditingController();
    final timeCtrl = TextEditingController(text: '08:00');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Prescribe Medication'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Medication name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: doseCtrl,
              decoration: const InputDecoration(labelText: 'Dose (e.g. 500 mg)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: timeCtrl,
              decoration: const InputDecoration(labelText: 'Time (HH:mm 24h)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Prescribe'),
          ),
        ],
      ),
    );
    if (saved == true &&
        nameCtrl.text.trim().isNotEmpty &&
        doseCtrl.text.trim().isNotEmpty) {
      try {
        await state.doctorAddMedicationApi(
          patientId: state.selectedPatientId ?? 'demo',
          medName: nameCtrl.text.trim(),
          dose: doseCtrl.text.trim(),
          times: [timeCtrl.text.trim().isEmpty ? '08:00' : timeCtrl.text.trim()],
        );
        if (mounted) {
          showSuccessSnackBar(
            context,
            'Medication prescribed — Patient notified',
          );
        }
      } catch (e) {
        if (mounted) showErrorSnackBar(context, e);
      }
    }
    nameCtrl.dispose();
    doseCtrl.dispose();
    timeCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        final allowGlucose = state.shareWithDoctor &&
            (state.isDemoMode
                ? state.isDataAllowed('Glucose readings')
                : !state.deniedClinicianSections.contains('vitals'));
        final allowBpWeight = state.shareWithDoctor &&
            (state.isDemoMode
                ? state.isDataAllowed('Blood pressure & weight')
                : !state.deniedClinicianSections.contains('vitals'));
        final allowMeds = state.shareWithDoctor &&
            (state.isDemoMode
                ? state.isDataAllowed('Medication data')
                : !state.deniedClinicianSections.contains('medications'));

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
                      onPressed: () async {
                        if (state.isDemoMode) {
                          state.removeFollowUpTask(i);
                          return;
                        }
                        try {
                          final updatedTasks = List<String>.from(state.followUps)
                            ..removeAt(i);
                          await state.updateDoctorPlanApi(
                            patientId: state.selectedPatientId ?? 'demo',
                            highThreshold: state.glucoseAlertThreshold,
                            lowThreshold: state.glucoseLowThreshold,
                            checkInRequired: state.dailyCheckInRequired,
                            notifyCaregiver: state.notifyCaregiverOnAlert,
                            planNotes: state.doctorPlanNotes,
                            tasks: updatedTasks,
                          );
                        } catch (e) {
                          if (context.mounted) showErrorSnackBar(context, e);
                        }
                      },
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
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _prescribeMedicationDialog(state),
                icon: const Icon(Icons.medication_outlined),
                label: const Text('Prescribe Medication'),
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
                onPressed: () async {
                  final s = AppState.instance;
                  try {
                    await s.updateDoctorPlanApi(
                      patientId: s.selectedPatientId ?? 'demo',
                      highThreshold: threshold.round(),
                      lowThreshold: s.glucoseLowThreshold,
                      checkInRequired: s.dailyCheckInRequired,
                      notifyCaregiver: s.notifyCaregiverOnAlert,
                      planNotes: s.doctorPlanNotes,
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Threshold saved — Patient & Caregiver notified',
                        ),
                      ),
                    );
                    Navigator.pop(context);
                  } catch (e) {
                    if (!context.mounted) return;
                    showErrorSnackBar(context, e);
                  }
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
      onLogout: () async {
        await AppState.instance.logoutApi();
        if (!context.mounted) return;
        Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
      },
    ),
  );
}
