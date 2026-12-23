import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../widgets/api_feedback.dart';
import 'health_screens.dart';

class AlertItem {
  final String title;
  final String readingText;
  final String description;
  final String time;
  final String category;
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final Color titleColor;
  final bool hasCallButton;
  final int? sourceAlertIndex;

  const AlertItem({
    required this.title,
    required this.readingText,
    required this.description,
    required this.time,
    required this.category,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.titleColor,
    this.hasCallButton = false,
    this.sourceAlertIndex,
  });
}

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  static const Color _bgColor = Color(0xFFF7FAF9);
  static const Color _tealColor = Color(0xFF0E6B5C);
  static const Color _mintColor = Color(0xFFE3F2ED);
  static const Color _activeNavColor = Color(0xFFD5EDE5);
  static const Color _darkText = Color(0xFF1F3330);
  static const Color _mutedText = Color(0xFF70827F);

  String selectedFilter = 'All';

  final List<AlertItem> alerts = const [
    AlertItem(
      title: 'Critical: High reading',
      readingText: '320 mg/dL at 2:30 PM',
      description: 'Your reading is very high.\nConsider seeking medical advice.',
      time: '2:30 PM',
      category: 'Critical',
      icon: Icons.warning_amber_rounded,
      iconColor: Color(0xFFB3261E),
      iconBgColor: Color(0xFFFDECEC),
      titleColor: Color(0xFF9E2019),
      hasCallButton: true,
    ),
    AlertItem(
      title: 'Missed medication',
      readingText: 'Metformin 8:00 AM',
      description: 'You missed your scheduled\ndose today.',
      time: '8:00 AM',
      category: 'Reminders',
      icon: Icons.medication_outlined,
      iconColor: Color(0xFFD99B26),
      iconBgColor: Color(0xFFFCF0D4),
      titleColor: _darkText,
    ),
    AlertItem(
      title: 'Reading logged',
      readingText: 'Glucose 110 mg/dL at 9:00 AM',
      description: 'Your reading has been recorded.',
      time: '9:00 AM',
      category: 'Reminders',
      icon: Icons.bar_chart_rounded,
      iconColor: _tealColor,
      iconBgColor: _mintColor,
      titleColor: _darkText,
    ),
  ];

  List<AlertItem> get filteredAlerts {
    final state = AppState.instance;
    final List<AlertItem> mapped;
    if (!state.isDemoMode || state.alerts.isNotEmpty) {
      mapped = state.alerts.asMap().entries.map((entry) {
        final a = entry.value;
        final severity = (a['severity'] ?? 'Warning').toString();
        final isCrit = severity == 'Critical';
        final ack = a['acknowledged'] == 'true';
        return AlertItem(
          title: a['title'] ?? 'Health Alert',
          readingText: a['time'] ?? 'Just now',
          description: ack
              ? '${a['detail'] ?? ''}\nAcknowledged'
              : (a['detail'] ?? ''),
          time: a['time'] ?? '',
          category: isCrit ? 'Critical' : 'Reminders',
          icon: isCrit
              ? Icons.warning_amber_rounded
              : severity == 'Warning'
              ? Icons.monitor_heart_outlined
              : Icons.notifications_active_outlined,
          iconColor: isCrit
              ? const Color(0xFFB3261E)
              : severity == 'Warning'
              ? const Color(0xFFD99B26)
              : _tealColor,
          iconBgColor: isCrit
              ? const Color(0xFFFDECEC)
              : severity == 'Warning'
              ? const Color(0xFFFCF0D4)
              : _mintColor,
          titleColor: isCrit ? const Color(0xFF9E2019) : _darkText,
          hasCallButton: isCrit,
          sourceAlertIndex: entry.key,
        );
      }).toList();
    } else {
      mapped = state.notificationsFor('Patient').map((n) {
        final isCrit = n.category == 'Critical';
        final isReq = n.category == 'Request';
        final isPlan = n.category == 'Plan';
        return AlertItem(
          title: n.title,
          readingText: n.time,
          description: n.detail,
          time: n.time,
          category: isCrit ? 'Critical' : 'Reminders',
          icon: isCrit
              ? Icons.warning_amber_rounded
              : isReq
              ? Icons.person_add_alt_1_outlined
              : isPlan
              ? Icons.assignment_outlined
              : Icons.medication_outlined,
          iconColor: isCrit
              ? const Color(0xFFB3261E)
              : isReq || isPlan
              ? _tealColor
              : const Color(0xFFD99B26),
          iconBgColor: isCrit
              ? const Color(0xFFFDECEC)
              : isReq || isPlan
              ? _mintColor
              : const Color(0xFFFCF0D4),
          titleColor: isCrit ? const Color(0xFF9E2019) : _darkText,
          hasCallButton: isCrit,
        );
      }).toList();
    }

    if (selectedFilter == 'All') {
      return mapped;
    }
    return mapped.where((item) => item.category == selectedFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: _bgColor,
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              children: [
                _buildHeader(),
                const SizedBox(height: 14),
                const Text(
                  'Stay informed. Take action when it matters.',
                  style: TextStyle(fontSize: 14, color: _mutedText),
                ),
                const SizedBox(height: 16),
                _buildFilterTabs(),
                const SizedBox(height: 18),
                for (int i = 0; i < filteredAlerts.length; i++) ...[
                  _buildAlertCard(filteredAlerts[i], i),
                  const SizedBox(height: 14),
                ],
                if (filteredAlerts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Text(
                        'No alerts match this filter.',
                        style: TextStyle(color: _mutedText),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          bottomNavigationBar: const PatientBottomNav(currentIndex: 0),
        );
      },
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
            Icons.monitor_heart_outlined,
            color: _tealColor,
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'FiS7etk Care',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF4F6360),
              ),
            ),
            Text(
              'Alerts',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: _darkText,
                height: 1.15,
              ),
            ),
          ],
        ),
        const Spacer(),
        IconButton(
          tooltip: 'Mark notifications read',
          onPressed: () async {
            setState(() => selectedFilter = 'All');
            await AppState.instance.markAllNotificationsReadApi('Patient');
            if (!mounted) return;
            await AppState.instance.loadAlerts(
              patientId: AppState.instance.userId,
            );
            if (mounted) {
              showSuccessSnackBar(context, 'Alerts refreshed');
            }
          },
          icon: const Icon(
            Icons.notifications_none_rounded,
            color: _darkText,
            size: 26,
          ),
        ),
        const SizedBox(width: 4),
        InkWell(
          onTap: () => Navigator.pushNamed(context, '/settings'),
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

  Widget _buildFilterTabs() {
    final filters = ['All', 'Critical', 'Reminders'];

    return Row(
      children: [
        for (int i = 0; i < filters.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: _buildFilterButton(filters[i]),
          ),
        ],
      ],
    );
  }

  Widget _buildFilterButton(String label) {
    final isSelected = selectedFilter == label;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedFilter = label;
        });
      },
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? _tealColor : _mintColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : _darkText,
          ),
        ),
      ),
    );
  }

  Widget _buildAlertCard(AlertItem alert, int idx) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: alert.iconBgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                alert.icon,
                color: alert.iconColor,
                size: 26,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        alert.title,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: alert.titleColor,
                        ),
                      ),
                    ),
                    Text(
                      alert.time,
                      style: const TextStyle(
                        fontSize: 13,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            alert.readingText,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: _darkText,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            alert.description,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.35,
                              color: _mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (alert.hasCallButton)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (alert.sourceAlertIndex != null &&
                              alert.sourceAlertIndex! <
                                  AppState.instance.alerts.length &&
                              AppState.instance.alerts[alert.sourceAlertIndex!]
                                      ['acknowledged'] !=
                                  'true')
                            TextButton(
                              onPressed: () async {
                                try {
                                  await AppState.instance.dismissAlertApi(
                                    alert.sourceAlertIndex!,
                                  );
                                  if (mounted) {
                                    showSuccessSnackBar(
                                      context,
                                      'Alert acknowledged',
                                    );
                                  }
                                } catch (e) {
                                  if (mounted) showErrorSnackBar(context, e);
                                }
                              },
                              child: const Text('Dismiss'),
                            ),
                          _buildCallButton(),
                        ],
                      )
                    else
                      _buildArrowButton(alert),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCallButton() {
    return InkWell(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Calling medical support...')),
        );
      },
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: _tealColor,
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.phone_in_talk_outlined,
              color: Colors.white,
              size: 18,
            ),
            SizedBox(width: 6),
            Text(
              'Call',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArrowButton(AlertItem alert) {
    return InkWell(
      onTap: () {
        if (alert.title == 'Missed medication') {
          Navigator.pushNamed(context, '/medications');
        } else {
          Navigator.pushNamed(context, '/reports');
        }
      },
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: 42,
        height: 42,
        decoration: const BoxDecoration(
          color: _mintColor,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.arrow_forward_rounded,
          color: _tealColor,
          size: 20,
        ),
      ),
    );
  }

  // ignore: unused_element
  Widget _buildBottomNavBar() {
    return Material(
      color: Colors.white,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: Color(0xFFE7EFEC)),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: SafeArea(
          top: false,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                icon: Icons.home_outlined,
                label: 'Home',
                isSelected: false,
                onTap: () => Navigator.pushReplacementNamed(context, '/home'),
              ),
              _buildNavItem(
                icon: Icons.notifications_none_rounded,
                label: 'Alerts',
                isSelected: true,
                onTap: () {},
              ),
              _buildNavItem(
                icon: Icons.bar_chart_rounded,
                label: 'Reports',
                isSelected: false,
                onTap: () => Navigator.pushNamed(context, '/reports'),
              ),
              _buildNavItem(
                icon: Icons.person_outline_rounded,
                label: 'Profile',
                isSelected: false,
                onTap: () => Navigator.pushNamed(context, '/settings'),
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
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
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
              color: _darkText,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: _darkText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
