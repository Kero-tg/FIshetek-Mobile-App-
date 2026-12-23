import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../services/api_mappers.dart';
import '../../widgets/api_feedback.dart';
import 'role_screens.dart';

class PatientInfo {
  final String? id;
  final String initials;
  final String name;
  final String condition;
  final bool needsAttention;

  const PatientInfo({
    this.id,
    required this.initials,
    required this.name,
    required this.condition,
    this.needsAttention = false,
  });
}

class MyPatientsScreen extends StatefulWidget {
  const MyPatientsScreen({super.key});

  @override
  State<MyPatientsScreen> createState() => _MyPatientsScreenState();
}

class _MyPatientsScreenState extends State<MyPatientsScreen> {
  static const Color _bgColor = Color(0xFFF7FAF9);
  static const Color _tealColor = Color(0xFF0E6B5C);
  static const Color _mintColor = Color(0xFFE3F2ED);
  static const Color _searchBgColor = Color(0xFFE7F2EE);
  static const Color _activeNavColor = Color(0xFFD5EDE5);
  static const Color _darkText = Color(0xFF1F3330);
  static const Color _mutedText = Color(0xFF70827F);

  int selectedTab = 0;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    if (!AppState.instance.isDemoMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        AppState.instance.refreshDoctorDashboard();
      });
    }
  }

  final List<PatientInfo> patients = const [
    PatientInfo(
      initials: 'JS',
      name: 'John Smith',
      condition: 'Diabetes T2',
    ),
    PatientInfo(
      initials: 'ML',
      name: 'María Lopez',
      condition: 'Hypertension',
      needsAttention: true,
    ),
    PatientInfo(
      initials: 'RW',
      name: 'Robert Wilson',
      condition: 'Asthma',
    ),
    PatientInfo(
      initials: 'EP',
      name: 'Emily Patel',
      condition: 'Diabetes T2',
    ),
  ];

  List<PatientInfo> get filteredPatients {
    final state = AppState.instance;
    final List<PatientInfo> source;
    if (!state.isDemoMode) {
      source = state.doctorPatientsList.map((raw) {
        final nameStr = raw['name']?.toString() ?? 'Patient';
        final parts = nameStr.trim().split(RegExp(r'\s+'));
        final initials = parts.map((p) => p.isEmpty ? '' : p[0]).take(2).join().toUpperCase();
        final conds = (raw['conditions'] as List? ?? const [])
            .map((e) => ApiMappers.conditionToUi(e.toString()))
            .join(', ');
        return PatientInfo(
          id: raw['id']?.toString(),
          initials: initials.isEmpty ? 'PT' : initials,
          name: nameStr,
          condition: conds.isEmpty ? 'Monitored' : conds,
          needsAttention: raw['status']?.toString() == 'Needs attention',
        );
      }).toList();
    } else {
      source = patients;
    }

    final query = searchQuery.trim().toLowerCase();
    if (query.isEmpty) {
      return source;
    }
    return source.where((patient) {
      return patient.name.toLowerCase().contains(query) ||
          patient.condition.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        Widget body;
        if (selectedTab == 0) {
          body = _buildPatientsBody();
        } else if (selectedTab == 1) {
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
          backgroundColor: _bgColor,
          body: SafeArea(child: body),
          bottomNavigationBar: _buildBottomNavBar(),
        );
      },
    );
  }

  Widget _buildPatientsBody() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      children: [
        _buildHeader(),
        const SizedBox(height: 16),
        _buildSearchBar(),
        const SizedBox(height: 16),
        for (final patient in filteredPatients) ...[
          _buildPatientCard(patient),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 6),
        _buildRequestAccessButton(),
      ],
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: const BoxDecoration(
            color: _mintColor,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.medical_services_outlined,
            color: _tealColor,
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'My patients',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: _darkText,
                  height: 1.15,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Manage and monitor your patients',
                style: TextStyle(
                  fontSize: 13,
                  color: _mutedText,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () => Navigator.pushNamed(context, '/doctor-alerts'),
          icon: const Icon(
            Icons.notifications_none_rounded,
            color: _darkText,
            size: 26,
          ),
        ),
        const SizedBox(width: 4),
        InkWell(
          onTap: () => Navigator.pushNamed(context, '/doctor-profile-settings'),
          borderRadius: BorderRadius.circular(22),
          child: Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: _tealColor,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      onChanged: (value) {
        setState(() {
          searchQuery = value;
        });
      },
      decoration: InputDecoration(
        filled: true,
        fillColor: _searchBgColor,
        hintText: 'Search patient',
        hintStyle: const TextStyle(
          color: _mutedText,
          fontSize: 15,
        ),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: _mutedText,
          size: 22,
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildPatientCard(PatientInfo patient) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () async {
            AppState.instance.selectedPatient = patient.name;
            if (!AppState.instance.isDemoMode && patient.id != null) {
              try {
                await AppState.instance.loadClinicianPatientDetails(
                  patient.id!,
                  isDoctor: true,
                );
              } catch (e) {
                if (context.mounted) showErrorSnackBar(context, e);
              }
            }
            if (!context.mounted) return;
            Navigator.pushNamed(context, '/doctor-patient');
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: _mintColor,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    patient.initials,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _darkText,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        patient.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _darkText,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          Text(
                            '${patient.condition} · ',
                            style: const TextStyle(
                              fontSize: 13,
                              color: _mutedText,
                            ),
                          ),
                          _buildStatusBadge(patient.needsAttention),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF8A9996),
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(bool needsAttention) {
    if (needsAttention) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFFDECEC),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_rounded,
              size: 14,
              color: Color(0xFFC62828),
            ),
            SizedBox(width: 5),
            Text(
              'Needs attention',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFFB3261E),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFDFF3EC),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Color(0xFF1E8E6A),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          const Text(
            'Stable',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _tealColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRequestAccessButton() {
    return ElevatedButton.icon(
      onPressed: () => Navigator.pushNamed(context, '/doctor-request'),
      icon: const Icon(Icons.add_rounded, size: 22),
      label: const Text('Request access'),
      style: ElevatedButton.styleFrom(
        backgroundColor: _tealColor,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildBottomNavBar() {
    return Material(
      color: Colors.white,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: Color(0xFFE7EFEC)),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: SafeArea(
          top: false,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                icon: Icons.groups_outlined,
                label: 'Patients',
                isSelected: selectedTab == 0,
                onTap: () => setState(() => selectedTab = 0),
              ),
              _buildNavItem(
                icon: Icons.notifications_none_rounded,
                label: 'Alerts',
                isSelected: selectedTab == 1,
                onTap: () => setState(() => selectedTab = 1),
              ),
              _buildNavItem(
                icon: Icons.person_outline_rounded,
                label: 'Profile',
                isSelected: selectedTab == 2,
                onTap: () => setState(() => selectedTab = 2),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? _activeNavColor : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 24,
              color: isSelected ? _tealColor : _mutedText,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? _tealColor : _mutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
