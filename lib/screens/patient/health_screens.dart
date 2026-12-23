import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/api_feedback.dart';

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
  void initState() {
    super.initState();
    if (!AppState.instance.isDemoMode && AppState.instance.isLoggedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        AppState.instance.refreshPatientDashboard();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final firstName = AppState.instance.name.trim().isEmpty
            ? 'Ahmed'
            : AppState.instance.name.trim().split(' ').first;
        final glucoseVal = AppState.instance.latestGlucoseValue;
        final glucoseStatus = AppState.instance.latestGlucoseStatus;
        final isHigh = glucoseStatus.contains('High') ||
            glucoseStatus.contains('Low') ||
            glucoseStatus.contains('Critical') ||
            glucoseStatus.contains('Warning');

        return Scaffold(
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: AppState.instance.refreshPatientDashboard,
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
                      if (AppState.instance.alerts.isNotEmpty ||
                          AppState.instance.unreadNotificationCount > 0)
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
      ),
      bottomNavigationBar: const PatientBottomNav(currentIndex: 0),
    );
      },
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
  bool _saving = false;
  bool _usedVoice = false;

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
        _usedVoice = true;
      });
    }
  }

  void _quickLog() {
    _saveReading(quick: true);
  }

  Future<void> _saveReading({bool quick = false}) async {
    if (_saving) return;
    final raw = valueController.text.trim();
    final numVal = double.tryParse(raw);
    if (numVal == null || numVal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid positive number.')),
      );
      return;
    }

    double? diaVal;
    if (_tab == 1) {
      diaVal = double.tryParse(diastolicController.text.trim());
      if (diaVal == null || diaVal <= 0 || numVal <= diaVal) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Systolic BP must be greater than diastolic BP.'),
          ),
        );
        return;
      }
    }

    setState(() => _saving = true);
    try {
      final vitalType = _tab == 0
          ? 'glucose'
          : _tab == 1
          ? 'bp'
          : 'weight';
      final res = await AppState.instance.logVitalApi(
        vitalType: vitalType,
        valuePrimary: numVal,
        valueSecondary: diaVal,
        tag: _tab == 0 ? (quick ? 'Quick log' : 'Fasting') : null,
        note: noteController.text.trim(),
        source: _usedVoice ? 'voice' : 'manual',
      );
      if (!mounted) return;

      final followUp = res['follow_up_prompt'];
      final readingId = res['reading']?['id']?.toString();
      if (followUp != null) {
        await _showLowBpSymptomDialog(readingId);
        if (!mounted) return;
      }

      final alert = res['alert_triggered'];
      final alertSeverity =
          alert is Map ? alert['severity']?.toString() : null;
      if (alertSeverity == 'Critical') {
        await showDialog<void>(
          context: context,
          builder: (dlgCtx) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: AppColors.red),
                SizedBox(width: 8),
                Text('Critical Alert'),
              ],
            ),
            content: Text(
              'Your reading ($raw $_unit) is outside safe limits. Caregivers and doctors have been notified.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dlgCtx);
                  Navigator.pushNamed(context, '/critical-alerts');
                },
                child: const Text('View Critical Alerts'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(dlgCtx);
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

      final pts = res['points_earned'] ?? 10;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            quick
                ? 'One-tap quick log saved ($raw $_unit) · +$pts pts'
                : 'Reading saved ($raw $_unit) · +$pts pts',
          ),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      showErrorSnackBar(context, e);
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _showLowBpSymptomDialog(String? readingId) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: const Text('Low Blood Pressure Follow-up'),
        content: const Text(
          'Your blood pressure is below target. Are you feeling dizzy, lightheaded, or unusual fatigue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx, false),
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dlgCtx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
            child: const Text('Yes, I feel dizzy'),
          ),
        ],
      ),
    );
    if (yes == true) {
      try {
        await AppState.instance.logSymptomApi(
          selectedSymptoms: const ['Dizziness', 'Fatigue'],
          severity: 'Severe',
          note: 'Reported after low BP reading',
          readingId: readingId,
        );
      } catch (e) {
        if (mounted) showErrorSnackBar(context, e);
      }
    }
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
                            onPressed: _saving ? null : _quickLog,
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
                onPressed: _saving ? null : () => _saveReading(quick: false),
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Row(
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
  bool _submitting = false;
  final Map<int, String> _selectedAnswers = {};
  final TextEditingController noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (!AppState.instance.isDemoMode &&
        AppState.instance.checkinQuestions.isEmpty) {
      AppState.instance.loadCheckinQuestions().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  List<Map<String, dynamic>> get _steps {
    final feelingStep = <String, dynamic>{
      'id': '_feeling',
      'text': 'How are you feeling today?',
      'options': const ['Good', 'Okay', 'Not well'],
    };
    if (!AppState.instance.isDemoMode &&
        AppState.instance.checkinQuestions.isNotEmpty) {
      return [
        feelingStep,
        ...AppState.instance.checkinQuestions.map(
          (q) => {
            'id': q['question_id']?.toString() ?? 'meds_taken',
            'text': q['text']?.toString() ?? '',
            'options': (q['options'] as List? ?? ['yes', 'no'])
                .map((e) => e.toString())
                .toList(),
          },
        ),
      ];
    }
    return [
      feelingStep,
      const {
        'id': 'meds_taken',
        'text': 'Did you take all your scheduled medications today?',
        'options': ['yes', 'no'],
      },
      if (AppState.instance.isDemoMode)
        const {
          'id': 'energy_level',
          'text': 'How was your energy level?',
          'options': ['High', 'Moderate', 'Low'],
        },
    ];
  }

  String _formatOption(String raw) {
    if (raw == 'yes') return 'Yes';
    if (raw == 'no') return 'No';
    return raw;
  }

  @override
  void dispose() {
    noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allSteps = _steps;
    if (step >= allSteps.length) {
      step = allSteps.length - 1;
    }
    final q = allSteps[step];
    final options = (q['options'] as List).cast<String>();
    final total = allSteps.length;

    return Scaffold(
      appBar: header('Daily check-in'),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Question ${step + 1} of $total',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: List.generate(
                  total,
                  (i) => Expanded(
                    child: Container(
                      height: 6,
                      margin: EdgeInsets.only(right: i < total - 1 ? 8 : 0),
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
                      q['text'].toString(),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: options.map((option) {
                        final selected = _selectedAnswers[step] == option;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => setState(
                                () => _selectedAnswers[step] = option,
                              ),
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
                                  _formatOption(option),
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
                      controller: noteCtrl,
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
                onPressed: _submitting
                    ? null
                    : () async {
                        if (_selectedAnswers[step] == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please select an answer first.'),
                            ),
                          );
                          return;
                        }
                        if (step < total - 1) {
                          setState(() => step++);
                          return;
                        }

                        final feeling = _selectedAnswers[0] ?? 'Good';
                        final apiAnswers = <Map<String, String>>[];
                        for (var i = 1; i < allSteps.length; i++) {
                          apiAnswers.add({
                            'question_id': allSteps[i]['id'].toString(),
                            'answer': _selectedAnswers[i] ?? 'no',
                          });
                        }

                        setState(() => _submitting = true);
                        try {
                          final res = await AppState.instance.submitCheckinApi(
                            feeling: feeling,
                            answers: apiAnswers,
                            note: noteCtrl.text.trim(),
                          );
                          if (!context.mounted) return;
                          final pts = res['points_earned'] ?? 15;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Daily check-in completed! +$pts pts',
                              ),
                            ),
                          );
                          if (res['alert_triggered'] is Map &&
                              res['alert_triggered']['severity'] == 'Critical') {
                            Navigator.pushReplacementNamed(
                              context,
                              '/critical-alerts',
                            );
                          } else {
                            Navigator.pop(context);
                          }
                        } catch (e) {
                          if (!context.mounted) return;
                          showErrorSnackBar(context, e);
                        } finally {
                          if (mounted) {
                            setState(() => _submitting = false);
                          }
                        }
                      },
                child: _submitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(step < total - 1 ? 'Next' : 'Submit Check-in'),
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
