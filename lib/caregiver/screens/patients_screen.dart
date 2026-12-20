import 'package:flutter/material.dart';
import '../../data/app_state.dart';
import '../../services/api_mappers.dart';
import '../data/mock_data.dart';
import '../models/models.dart';
import '../theme/caregiver_theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import 'link_patient_screen.dart';
import 'patient_details_screen.dart';

class PatientsScreen extends StatefulWidget {
  const PatientsScreen({super.key});

  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (!AppState.instance.isDemoMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        AppState.instance.refreshCaregiverDashboard();
      });
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Patient> get _filtered {
    final q = _search.text.trim().toLowerCase();
    final state = AppState.instance;
    final source = state.isDemoMode
        ? MockData.patients
        : state.caregiverPatientsList.map((raw) {
            final conds = (raw['conditions'] as List? ?? const [])
                .map((e) => ApiMappers.conditionToUi(e.toString()))
                .toList();
            return Patient(
              id: raw['id']?.toString() ?? '',
              name: raw['name']?.toString() ?? 'Patient',
              age: ApiMappers.toInt(raw['age']) ?? 0,
              conditions: conds.isEmpty ? const ['Monitored'] : conds,
              status: raw['status']?.toString() == 'Needs attention'
                  ? PatientStatus.needsAttention
                  : PatientStatus.stable,
            );
          }).toList();
    return source.where((p) => p.name.toLowerCase().contains(q)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final list = _filtered;
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Column(children: [
                  Row(children: [
                    const CircleIcon(Icons.medical_services_outlined, size: 58),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('My patients', style: careText(24, weight: FontWeight.w800)),
                        Text('Manage and monitor your patients', style: careText(13, color: CareColors.gray)),
                      ]),
                    ),
                    const HeaderActions(),
                  ]),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    style: careText(16),
                    decoration: InputDecoration(
                      hintText: 'Search patient',
                      hintStyle: careText(16, weight: FontWeight.w600, color: CareColors.gray),
                      prefixIcon: const Icon(Icons.search_rounded, color: CareColors.gray),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => setState(_search.clear)),
                      filled: true,
                      fillColor: CareColors.chip.withValues(alpha: 0.6),
                      contentPadding: const EdgeInsets.symmetric(vertical: 16),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                    ),
                  ),
                ]),
              ),
              Expanded(
                child: list.isEmpty
                    ? const SingleChildScrollView(
                        child: EmptyState(icon: Icons.search_off_rounded, message: 'No linked patients found.'))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) => PatientCard(
                          patient: list[i],
                          onTap: () async {
                            if (!AppState.instance.isDemoMode &&
                                list[i].id.isNotEmpty) {
                              await AppState.instance.loadClinicianPatientDetails(
                                list[i].id,
                                isDoctor: false,
                              );
                            }
                            if (!context.mounted) return;
                            Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => PatientDetailsScreen(patient: list[i])));
                          },
                        ),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: PrimaryButton(
                  label: 'Request access',
                  leading: Icons.add_rounded,
                  onPressed: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const LinkPatientScreen())),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }
}
