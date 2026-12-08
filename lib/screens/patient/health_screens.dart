import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../theme/app_theme.dart';

AppBar header(String title) => AppBar(title: Text(title));

/// Shared 4-tab bottom navigation bar matching the approved Patient Home wireframe.
class PatientBottomNav extends StatelessWidget {
  const PatientBottomNav({super.key, required this.currentIndex});
  final int currentIndex;

  void _onTap(BuildContext context, int index) {
    if (index == currentIndex) return;
    switch (index) {
      case 0:
        Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
      case 1:
        Navigator.pushReplacementNamed(context, '/reports');
      case 2:
        Navigator.pushReplacementNamed(context, '/ai');
      case 3:
        Navigator.pushReplacementNamed(context, '/settings');
    }
  }

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: currentIndex,
      backgroundColor: Colors.white,
      indicatorColor: AppColors.mint,
      onDestinationSelected: (i) => _onTap(context, i),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded, color: AppColors.primary),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.bar_chart_outlined),
          selectedIcon: Icon(Icons.bar_chart_rounded, color: AppColors.primary),
          label: 'Reports',
        ),
        NavigationDestination(
          icon: Icon(Icons.psychology_outlined),
          selectedIcon: Icon(Icons.psychology_rounded, color: AppColors.primary),
          label: 'AI Assist',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded, color: AppColors.primary),
          label: 'Profile',
        ),
      ],
    );
  }
}

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({super.key});
  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  @override
  Widget build(BuildContext context) {
    final firstName = AppState.instance.name.trim().isEmpty
        ? 'Ahmed'
        : AppState.instance.name.trim().split(' ').first;
    final latestGlucose = AppState.instance.glucoseReadings.isNotEmpty
        ? AppState.instance.glucoseReadings.first
        : null;
    final glucoseVal = latestGlucose?['value']?.toString() ?? '104';
    final glucoseStatus = latestGlucose?['status']?.toString() ?? 'Optimal';
    final isHigh = glucoseStatus.contains('High') || glucoseStatus.contains('Low');

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.monitor_heart_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FiS7etk',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      Text(
                        'Your daily health companion',
                        style: TextStyle(fontSize: 11, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Critical Alerts',
                  onPressed: () => Navigator.pushNamed(context, '/alerts'),
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(
                        Icons.notifications_none_rounded,
                        color: AppColors.text,
                        size: 26,
                      ),
                      if (AppState.instance.alerts.isNotEmpty)
                        const Positioned(
                          right: 0,
                          top: 0,
                          child: CircleAvatar(
                            radius: 4.5,
                            backgroundColor: AppColors.red,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => Navigator.pushNamed(context, '/settings'),
                  child: const CircleAvatar(
                    radius: 19,
                    backgroundColor: AppColors.mint,
                    child: Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'Good morning, $firstName',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              "Here's your health overview for today.",
              style: TextStyle(color: AppColors.muted, fontSize: 14),
            ),
            const SizedBox(height: 16),
            // 7-Day Healthy Streak card (navigates to Streak & Badges)
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.pushNamed(context, '/rewards'),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE3ECE9)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${AppState.instance.streakDays}-Day Healthy Streak',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.text,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Keep up the great work! Tap for badges',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 60,
                      height: 60,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CircularProgressIndicator(
                            value: AppState.instance.streakPercent / 100,
                            strokeWidth: 6,
                            color: AppColors.primary,
                            backgroundColor: AppColors.mint,
                          ),
                          Text(
                            '${AppState.instance.streakPercent}%',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: AppColors.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // 3 quick questions check-in banner
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => Navigator.pushNamed(context, '/checkin'),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 15,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE3ECE9)),
                ),
                child: const Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '3 quick questions',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.text,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Complete your daily check-in.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.mint,
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: AppColors.primary,
                        size: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            // 2x2 Quick actions matching Patient Home.png
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.35,
              children: [
                _quickAction(
                  context,
                  Icons.assignment_outlined,
                  'Log reading',
                  '/glucose',
                ),
                _quickAction(
                  context,
                  Icons.medication_outlined,
                  'Medications',
                  '/medications',
                ),
                _quickAction(
                  context,
                  Icons.monitor_heart_outlined,
                  'Symptoms',
                  '/symptoms',
                ),
                _quickAction(
                  context,
                  Icons.restaurant_rounded,
                  'Meals & Activity',
                  '/lifestyle',
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Latest Glucose Card + Device Sync shortcut
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE3ECE9)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Glucose',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () =>
                            Navigator.pushNamed(context, '/devices'),
                        icon: const Icon(Icons.sync_rounded, size: 16),
                        label: const Text(
                          'Device Sync',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        glucoseVal,
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          color: isHigh ? AppColors.red : AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'mg/dL',
                        style: TextStyle(color: AppColors.muted, fontSize: 14),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isHigh
                          ? AppColors.red.withValues(alpha: 0.12)
                          : AppColors.mint,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      glucoseStatus,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isHigh ? AppColors.red : AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const PatientBottomNav(currentIndex: 0),
    );
  }

  Widget _quickAction(
    BuildContext context,
    IconData icon,
    String label,
    String route,
  ) => InkWell(
    borderRadius: BorderRadius.circular(16),
    onTap: () async {
      await Navigator.pushNamed(context, route);
      if (mounted) setState(() {});
    },
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3ECE9)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: AppColors.mint,
            child: Icon(icon, color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class BloodGlucoseScreen extends StatefulWidget {
  const BloodGlucoseScreen({super.key});
  @override
  State<BloodGlucoseScreen> createState() => _BloodGlucoseScreenState();
}

class _BloodGlucoseScreenState extends State<BloodGlucoseScreen> {
  int _tab = 0; // 0: Glucose, 1: Blood pressure, 2: Weight
  final valueController = TextEditingController(text: '120');
  final diastolicController = TextEditingController(text: '80');
  final noteController = TextEditingController();

  @override
  void dispose() {
    valueController.dispose();
    diastolicController.dispose();
    noteController.dispose();
    super.dispose();
  }

  String get _unit => _tab == 0
      ? 'mg/dL'
      : _tab == 1
      ? 'mmHg'
      : 'kg';

  String get _statusLabel {
    final val = int.tryParse(valueController.text.trim()) ?? 0;
    if (_tab == 0) {
      if (val <= 0) return 'Enter a reading';
      if (val < 70) return 'Low — Critical';
      if (val > AppState.instance.glucoseAlertThreshold) {
        return 'High — Critical';
      }
      if (val > 180) return 'Above target';
      return 'In target range';
    }
    if (_tab == 1) {
      if (val >= 180) return 'High — Critical';
      if (val > 140) return 'Elevated';
      return 'In target range';
    }
    return 'Stable';
  }

  bool get _isCritical {
    final val = int.tryParse(valueController.text.trim()) ?? 0;
    if (_tab == 0) {
      return val > 0 &&
          (val < 70 || val > AppState.instance.glucoseAlertThreshold);
    }
    if (_tab == 1) {
      return val >= 180;
    }
    return false;
  }

  void _switchTab(int index) {
    setState(() {
      _tab = index;
      if (index == 0) {
        valueController.text = '120';
      } else if (index == 1) {
        valueController.text = '122';
        diastolicController.text = '78';
      } else {
        valueController.text =
            AppState.instance.weight.isEmpty ? '76' : AppState.instance.weight;
      }
    });
  }

  Future<void> _openVoiceInput() async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.mic_rounded, color: AppColors.primary),
            SizedBox(width: 8),
            Text('Voice Input'),
          ],
        ),
        content: const Text(
          'Listening... Say your reading (e.g. "134" for glucose).\nTap "Use Sample" to simulate voice recognition.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(
              context,
              _tab == 0 ? '134' : _tab == 1 ? '125' : '75',
            ),
            child: const Text('Use Sample'),
          ),
        ],
      ),
    );
    if (result != null) {
      setState(() {
        valueController.text = result;
        noteController.text = 'Logged via voice input';
      });
    }
  }

  void _quickLog() {
    _saveReading(quick: true);
  }

  void _saveReading({bool quick = false}) {
    final raw = valueController.text.trim();
    final numVal = num.tryParse(raw);
    if (numVal == null || numVal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid positive number.')),
      );
      return;
    }

    final status = _statusLabel;
    final critical = _isCritical;

    if (_tab == 0) {
      AppState.instance.glucoseReadings.insert(0, {
        'value': raw,
        'tag': quick ? 'Quick log' : 'Manual',
        'time': 'Just now',
        'note': noteController.text.trim(),
        'status': status,
      });
      AppState.instance.checkGlucoseThresholdAndNotify(
        int.tryParse(raw) ?? 100,
      );
    } else if (_tab == 1) {
      AppState.instance.bpReadings.insert(0, {
        'systolic': raw,
        'diastolic': diastolicController.text.trim(),
        'time': 'Just now',
        'note': noteController.text.trim(),
        'status': status,
      });
      AppState.instance.addNotification(
        title: 'Blood pressure logged',
        detail:
            '${AppState.instance.name} logged $raw/${diastolicController.text.trim()} mmHg ($status).',
        category: critical ? 'Critical' : 'Reminder',
        targetRole: 'All',
      );
    } else {
      AppState.instance.weight = raw;
      AppState.instance.weightReadings.insert(0, {
        'value': raw,
        'time': 'Just now',
        'note': noteController.text.trim(),
        'status': status,
      });
      AppState.instance.addNotification(
        title: 'Weight logged',
        detail: '${AppState.instance.name} logged weight $raw kg.',
        category: 'Reminder',
        targetRole: 'All',
      );
    }

    if (critical) {
      AppState.instance.alerts.insert(0, {
        'title': 'Critical: Dangerous reading',
        'detail': _tab == 0
            ? 'Glucose $raw mg/dL recorded just now'
            : 'Blood pressure $raw/${diastolicController.text} mmHg recorded',
        'time': 'Just now',
        'severity': 'Critical',
      });
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.red),
              SizedBox(width: 8),
              Text('Critical Alert'),
            ],
          ),
          content: Text(
            'Your reading ($raw $_unit) is outside safe limits. Caregivers have been notified.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/alerts');
              },
              child: const Text('View Alerts'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          quick
              ? 'One-tap quick log saved ($raw $_unit)!'
              : 'Reading saved ($raw $_unit)!',
        ),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isCrit = _isCritical;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Record a reading'),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pushNamed(context, '/devices'),
            icon: const Icon(Icons.sync_rounded, size: 18),
            label: const Text('Sync'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Track your health, one step at a time.',
                style: TextStyle(color: AppColors.muted, fontSize: 14),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFE3ECE9)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 3-tab selector: Glucose | Blood pressure | Weight
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F4),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          _segment('Glucose', 0),
                          _segment('Blood pressure', 1),
                          _segment('Weight', 2),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        SizedBox(
                          width: _tab == 1 ? 82 : 120,
                          child: TextField(
                            controller: valueController,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            onChanged: (_) => setState(() {}),
                            style: TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                              color: isCrit ? AppColors.red : AppColors.primary,
                            ),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        if (_tab == 1) ...[
                          const Text(
                            '/',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w700,
                              color: AppColors.muted,
                            ),
                          ),
                          SizedBox(
                            width: 72,
                            child: TextField(
                              controller: diastolicController,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 34,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                filled: false,
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(width: 6),
                        Text(
                          _unit,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isCrit
                              ? AppColors.red.withValues(alpha: 0.12)
                              : AppColors.mint,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _statusLabel,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: isCrit ? AppColors.red : AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Voice input + One-tap quick log
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _openVoiceInput,
                            icon: const Icon(Icons.mic_none_rounded, size: 18),
                            label: const Text('Voice input'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              foregroundColor: AppColors.text,
                              side: const BorderSide(color: Color(0xFFDCE5E2)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _quickLog,
                            icon: const Icon(Icons.bolt_rounded, size: 18),
                            label: const Text('One-tap quick log'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              foregroundColor: AppColors.text,
                              side: const BorderSide(color: Color(0xFFDCE5E2)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Note (optional)',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: noteController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        hintText: 'Add a note to this reading',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => _saveReading(quick: false),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Save & Record Reading'),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward_rounded, size: 18),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _segment(String title, int index) {
    final active = _tab == index;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _switchTab(index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: active ? Colors.white : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class DailyCheckInScreen extends StatefulWidget {
  const DailyCheckInScreen({super.key});
  @override
  State<DailyCheckInScreen> createState() => _DailyCheckInScreenState();
}

class _DailyCheckInScreenState extends State<DailyCheckInScreen> {
  int step = 0;
  final List<String?> answers = [null, null, null];
  final List<TextEditingController> notes = List.generate(
    3,
    (_) => TextEditingController(),
  );

  final questions = const [
    ('How are you feeling today?', ['Good', 'Okay', 'Not well']),
    ('Did you take your medications?', ['All taken', 'Missed some', 'Not yet']),
    ('How was your energy level?', ['High', 'Moderate', 'Low']),
  ];

  @override
  void dispose() {
    for (final c in notes) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = questions[step];
    return Scaffold(
      appBar: header('Daily check-in'),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Question ${step + 1} of 3',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: List.generate(
                  3,
                  (i) => Expanded(
                    child: Container(
                      height: 6,
                      margin: EdgeInsets.only(right: i < 2 ? 8 : 0),
                      decoration: BoxDecoration(
                        color: i <= step
                            ? AppColors.primary
                            : const Color(0xFFE0EAE7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE3ECE9)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      q.$1,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: q.$2.map((option) {
                        final selected = answers[step] == option;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () =>
                                  setState(() => answers[step] = option),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                  horizontal: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.primary
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: selected
                                        ? AppColors.primary
                                        : const Color(0xFFDCE5E2),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  option,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? Colors.white
                                        : AppColors.text,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: notes[step],
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Add a note (optional)',
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () {
                  if (answers[step] == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please select an answer first.'),
                      ),
                    );
                    return;
                  }
                  if (step < 2) {
                    setState(() => step++);
                  } else {
                    AppState.instance.dailyCheckIns.insert(0, {
                      'feeling': answers[0] ?? '',
                      'meds': answers[1] ?? '',
                      'energy': answers[2] ?? '',
                      'note': notes.map((c) => c.text.trim()).where((s) => s.isNotEmpty).join(' · '),
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Daily check-in completed!')),
                    );
                    Navigator.pop(context);
                  }
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(step < 2 ? 'Next' : 'Submit Check-in'),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_rounded, size: 18),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
