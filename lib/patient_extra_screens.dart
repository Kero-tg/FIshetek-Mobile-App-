import 'package:flutter/material.dart';

import 'app_state.dart';
import 'theme.dart';

AppBar extraHeader(String title) => AppBar(title: Text(title));

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String range = '7 days';
  @override
  Widget build(BuildContext context) {
    final readings = AppState.instance.glucoseReadings;
    return Scaffold(
      appBar: extraHeader('Reports'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Wrap(
              spacing: 8,
              children: ['7 days', '30 days', '3 months']
                  .map(
                    (x) => ChoiceChip(
                      label: Text(x),
                      selected: range == x,
                      selectedColor: AppColors.mint,
                      onSelected: (_) => setState(() => range = x),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 20),
            Container(
              height: 220,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Glucose trend',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: CustomPaint(
                      painter: _TrendPainter(),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Summary',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                  ),
                  const SizedBox(height: 14),
                  _summary(
                    'Average',
                    '${readings.isEmpty ? '128' : (readings.map((r) => num.tryParse(r['value'] ?? '128') ?? 128).reduce((a, b) => a + b) / readings.length).round()} mg/dL',
                  ),
                  _summary('In range', readings.isEmpty ? '82%' : '78%'),
                  _summary('Readings', '${readings.length} entries'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summary(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppColors.muted)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    ),
  );
}

class _TrendPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    final points = [0.75, 0.58, 0.66, 0.48, 0.55, 0.36, 0.44];
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final point = Offset(
        size.width * i / (points.length - 1),
        size.height * points[i],
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});
  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final controller = TextEditingController();
  final messages = <Map<String, dynamic>>[
    {
      'fromUser': false,
      'text': 'Hello! I can help explain trends and prepare questions for your care team.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: extraHeader('Health Assistant'),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: messages.length,
                itemBuilder: (_, i) {
                  final message = messages[i];
                  final user = message['fromUser'] as bool;
                  return Align(
                    alignment: user
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      constraints: const BoxConstraints(maxWidth: 280),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: user ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        message['text'] as String,
                        style: TextStyle(
                          color: user ? Colors.white : AppColors.text,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      decoration: const InputDecoration(
                        hintText: 'Ask about your health',
                        prefixIcon: Icon(Icons.chat_bubble_outline),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filled(
                    onPressed: () {
                      final text = controller.text.trim();
                      if (text.isEmpty) return;
                      setState(() {
                        messages.add({'fromUser': true, 'text': text});
                        controller.clear();
                      });
                      Future.delayed(const Duration(milliseconds: 350), () {
                        if (mounted) {
                          setState(
                            () => messages.add({
                              'fromUser': false,
                              'text': 'This assistant is not connected to a medical AI service. Please review this with your healthcare professional.',
                            }),
                          );
                        }
                      });
                    },
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: extraHeader('Rewards'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Your points', style: TextStyle(color: Colors.white70)),
                  SizedBox(height: 6),
                  Text(
                    '1,240',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 14),
                  LinearProgressIndicator(
                    value: .62,
                    color: Colors.white,
                    backgroundColor: Color(0xFF557F79),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'This week',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            ...[
              '3-day check-in streak',
              '5 readings logged',
              'Medication on time',
            ].map(
              (x) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: AppColors.mint,
                      child: Icon(
                        Icons.workspace_premium_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        x,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const Text(
                      '+50',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CriticalAlertsScreen extends StatefulWidget {
  const CriticalAlertsScreen({super.key});
  @override
  State<CriticalAlertsScreen> createState() => _CriticalAlertsScreenState();
}

class _CriticalAlertsScreenState extends State<CriticalAlertsScreen> {
  final acknowledged = <String>{};
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: extraHeader('Critical Alerts'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            ...AppState.instance.alerts.map((alert) {
              final key = alert['title']!;
              final done = acknowledged.contains(key);
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: done ? Colors.white : const Color(0xFFFFF4F2),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: done
                        ? const Color(0xFFE5EBEA)
                        : AppColors.red.withValues(alpha: .35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.red,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            key,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        Text(
                          alert['time']!,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      alert['detail']!,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton(
                        onPressed: done
                            ? null
                            : () => setState(() => acknowledged.add(key)),
                        child: Text(done ? 'Acknowledged' : 'Acknowledge'),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class SharingPermissionsScreen extends StatefulWidget {
  const SharingPermissionsScreen({super.key});
  @override
  State<SharingPermissionsScreen> createState() =>
      _SharingPermissionsScreenState();
}

class _SharingPermissionsScreenState extends State<SharingPermissionsScreen> {
  @override
  Widget build(BuildContext context) {
    final entries = AppState.instance.patientPermissions.entries.toList();
    return Scaffold(
      appBar: extraHeader('Sharing & Permissions'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Icon(Icons.lock_outline_rounded, color: AppColors.primary),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Choose who can view and receive your health information.',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ...entries.map(
              (entry) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    entry.key,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(entry.value),
                  value: entry.value == 'Allowed',
                  activeThumbColor: AppColors.primary,
                  onChanged: (v) => setState(
                    () => AppState.instance.patientPermissions[entry.key] = v
                        ? 'Allowed'
                        : 'Not shared',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileSettingsScreen extends StatelessWidget {
  const ProfileSettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: extraHeader('Profile & Settings'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const CircleAvatar(
              radius: 42,
              backgroundColor: AppColors.primary,
              child: Icon(Icons.person_rounded, color: Colors.white, size: 44),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                AppState.instance.name.isEmpty
                    ? 'Alex'
                    : AppState.instance.name,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 24),
            _setting(
              context,
              Icons.person_outline,
              'Personal information',
              '/profile',
            ),
            _setting(
              context,
              Icons.notifications_outlined,
              'Notifications',
              null,
            ),
            _setting(
              context,
              Icons.lock_outline,
              'Privacy & security',
              '/sharing',
            ),
            _setting(context, Icons.help_outline, 'Help & support', null),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                AppState.instance.isLoggedIn = false;
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/login',
                  (_) => false,
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
              child: const Text('Log Out'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _setting(
    BuildContext context,
    IconData icon,
    String title,
    String? route,
  ) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
    ),
    child: ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: route == null
          ? () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Setting available in the next update'),
              ),
            )
          : () => Navigator.pushNamed(context, route),
    ),
  );
}
