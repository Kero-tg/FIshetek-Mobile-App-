import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/app_state.dart';
import 'health_screens.dart';
import '../../theme/app_theme.dart';

AppBar extraHeader(String title) => AppBar(title: Text(title));

void showShareDataSheet(BuildContext context) {
  final shareUrl = 'https://fis7etk.app/share/${AppState.instance.shareCode}';
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFDCE5E2),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Share Health Data',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFFCEBC8),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Coming soon · UI preview (Backend pending)',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFFB36B00),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            width: 170,
            height: 170,
            decoration: BoxDecoration(
              color: AppColors.mint,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.primary, width: 1.5),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.qr_code_2_rounded,
                  size: 110,
                  color: AppColors.primary,
                ),
                Text(
                  AppState.instance.shareCode,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F7F6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    shareUrl,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: shareUrl));
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Share link copied! (Coming soon)'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Copy'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    ),
  );
}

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
    final avg = readings.isEmpty
        ? 112
        : (readings
                      .map((r) => num.tryParse('${r['value']}') ?? 112)
                      .reduce((a, b) => a + b) /
                  readings.length)
              .round();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        actions: [
          IconButton(
            tooltip: 'Streak & Badges',
            onPressed: () => Navigator.pushNamed(context, '/rewards'),
            icon: const Icon(
              Icons.local_fire_department_rounded,
              color: AppColors.primary,
            ),
          ),
          TextButton.icon(
            onPressed: () => showShareDataSheet(context),
            icon: const Icon(Icons.share_outlined, size: 18),
            label: const Text('Share'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Streak quick banner in Reports
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.pushNamed(context, '/rewards'),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.mint,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 18,
                      backgroundColor: Colors.white,
                      child: Icon(
                        Icons.local_fire_department_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${AppState.instance.streakDays}-Day Streak · ${AppState.instance.streakPercent}% Goal',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                    const Text(
                      'Badges →',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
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
            const SizedBox(height: 16),
            Container(
              height: 220,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE3ECE9)),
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
                border: Border.all(color: const Color(0xFFE3ECE9)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Summary',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                  ),
                  const SizedBox(height: 14),
                  _summary('Average glucose', '$avg mg/dL'),
                  _summary('In target range', readings.isEmpty ? '82%' : '85%'),
                  _summary('Glucose entries', '${readings.length} entries'),
                  _summary(
                    'Blood pressure entries',
                    '${AppState.instance.bpReadings.length} entries',
                  ),
                  _summary(
                    'Weight',
                    '${AppState.instance.weight.isEmpty ? '76' : AppState.instance.weight} kg',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => showShareDataSheet(context),
              icon: const Icon(Icons.qr_code_rounded),
              label: const Text('Share Report with Doctor / Caregiver'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const PatientBottomNav(currentIndex: 1),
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
    final points = [
      Offset(0, size.height * .65),
      Offset(size.width * .2, size.height * .45),
      Offset(size.width * .4, size.height * .55),
      Offset(size.width * .6, size.height * .3),
      Offset(size.width * .8, size.height * .38),
      Offset(size.width, size.height * .22),
    ];
    final line = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, line);
    final dot = Paint()..color = AppColors.primary;
    for (final p in points) {
      canvas.drawCircle(p, 5, dot);
    }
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
      'text':
          'Hello! I can help explain your glucose trends and prepare questions for your care team.',
    },
  ];

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: extraHeader('AI Assist'),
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
                    alignment:
                        user ? Alignment.centerRight : Alignment.centerLeft,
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
                              'text':
                                  'This assistant is not connected to a medical AI service. Please review this with your healthcare professional.',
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
      bottomNavigationBar: const PatientBottomNav(currentIndex: 2),
    );
  }
}

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final badges = AppState.instance.badges;
    return Scaffold(
      appBar: extraHeader('Streak & Badges'),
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
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Healthy Streak',
                          style: TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${AppState.instance.streakDays} Days',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${AppState.instance.points} pts · ${AppState.instance.streakPercent}% weekly goal',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white24,
                    child: Icon(
                      Icons.local_fire_department_rounded,
                      color: Colors.white,
                      size: 34,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Badges',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.95,
              ),
              itemCount: badges.length,
              itemBuilder: (_, i) {
                final b = badges[i];
                final earned = b['earned'] == true;
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: earned ? Colors.white : const Color(0xFFF3F6F5),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: earned
                          ? AppColors.primary
                          : const Color(0xFFE0EAE7),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor:
                            earned ? AppColors.mint : const Color(0xFFE5EAE8),
                        child: Icon(
                          earned
                              ? Icons.workspace_premium_rounded
                              : Icons.lock_outline_rounded,
                          color: earned ? AppColors.primary : AppColors.muted,
                          size: 20,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        b['title'].toString(),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: earned ? AppColors.text : AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        b['subtitle'].toString(),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                );
              },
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
  @override
  Widget build(BuildContext context) {
    final alerts = AppState.instance.alerts;
    return Scaffold(
      appBar: extraHeader('Critical Alerts'),
      body: SafeArea(
        child: alerts.isEmpty
            ? const Center(child: Text('No critical alerts right now.'))
            : ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: alerts.length,
                itemBuilder: (_, i) {
                  final a = alerts[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.red.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          backgroundColor: Color(0xFFFDECEC),
                          child: Icon(
                            Icons.warning_amber_rounded,
                            color: AppColors.red,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                a['title'] ?? '',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                a['detail'] ?? '',
                                style: const TextStyle(color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          a['time'] ?? '',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  );
                },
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
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        final entries = state.patientPermissions.entries.toList();
        final requests = state.linkRequests;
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
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.qr_code_2_rounded,
                            color: AppColors.primary,
                            size: 28,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Your Invite Code: ${state.shareCode}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Share this code with your caregiver or doctor so they can send you a link request.',
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () => showShareDataSheet(context),
                        icon: const Icon(Icons.share_rounded, size: 18),
                        label: const Text('Open Share Link / QR Code'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Link Requests',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                const SizedBox(height: 10),
                if (requests.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Text(
                      'No link requests yet.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  )
                else
                  ...requests.map(
                    (req) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: req.status == LinkRequestStatus.pending
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: AppColors.mint,
                                child: Icon(
                                  req.requesterRole == 'Doctor'
                                      ? Icons.medical_services_outlined
                                      : Icons.favorite_outline_rounded,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      req.requesterName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                    Text(
                                      '${req.requesterRole} • ${req.time}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: req.status == LinkRequestStatus.approved
                                      ? AppColors.mint
                                      : req.status == LinkRequestStatus.declined
                                      ? AppColors.criticalBg
                                      : const Color(0xFFFEF3C7),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  req.status.name.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color:
                                        req.status == LinkRequestStatus.approved
                                        ? AppColors.primary
                                        : req.status ==
                                              LinkRequestStatus.declined
                                        ? AppColors.red
                                        : AppColors.orange,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (req.status == LinkRequestStatus.pending) ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () {
                                      state.respondToLinkRequest(
                                        req.id,
                                        approve: false,
                                      );
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Declined ${req.requesterName}',
                                          ),
                                        ),
                                      );
                                    },
                                    child: const Text('Decline'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () {
                                      state.respondToLinkRequest(
                                        req.id,
                                        approve: true,
                                      );
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Approved ${req.requesterName}',
                                          ),
                                        ),
                                      );
                                    },
                                    child: const Text('Approve'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
                const Text(
                  'Recipients',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE3ECE9)),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text(
                          'Caregiver access',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text('Allow caregiver to view vitals'),
                        value: state.shareWithCaregiver,
                        activeThumbColor: AppColors.primary,
                        onChanged: (v) {
                          state.shareWithCaregiver = v;
                          state.addNotification(
                            title: v
                                ? 'Caregiver sharing enabled'
                                : 'Caregiver sharing paused',
                            detail: v
                                ? '${state.name} enabled caregiver access.'
                                : '${state.name} paused caregiver access.',
                            category: 'Request',
                            targetRole: 'Caregiver',
                          );
                        },
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        title: const Text(
                          'Doctor access',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text('Allow doctor to monitor trends'),
                        value: state.shareWithDoctor,
                        activeThumbColor: AppColors.primary,
                        onChanged: (v) {
                          state.shareWithDoctor = v;
                          state.addNotification(
                            title: v
                                ? 'Doctor sharing enabled'
                                : 'Doctor sharing paused',
                            detail: v
                                ? '${state.name} enabled doctor access.'
                                : '${state.name} paused doctor access.',
                            category: 'Request',
                            targetRole: 'Doctor',
                          );
                        },
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        title: const Text(
                          'Auto-send critical alerts',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text('Notify on dangerous readings'),
                        value: state.emergencyAlertsAutoShare,
                        activeThumbColor: AppColors.primary,
                        onChanged: (v) =>
                            state.setEmergencyAlertsAutoShare(v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Data Permissions',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                const SizedBox(height: 10),
                ...entries.map(
                  (entry) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE3ECE9)),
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
                      onChanged: (v) => state.togglePermission(entry.key, v),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class ProfileSettingsScreen extends StatelessWidget {
  const ProfileSettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return Scaffold(
      appBar: extraHeader('Profile'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE3ECE9)),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 32,
                    backgroundColor: AppColors.primary,
                    child: Icon(
                      Icons.person_rounded,
                      color: Colors.white,
                      size: 34,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.name.isEmpty ? 'Ahmed' : s.name,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${s.gender.isEmpty ? 'Male' : s.gender} · ${s.height} cm · ${s.weight} kg',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: s.conditions
                              .map(
                                (c) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.mint,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    c,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _setting(
              context,
              Icons.person_outline,
              'Personal information',
              '/profile',
            ),
            _setting(
              context,
              Icons.medical_information_outlined,
              'Health conditions',
              '/conditions',
            ),
            _setting(
              context,
              Icons.sync_rounded,
              'Connected devices & Sync',
              '/devices',
            ),
            _setting(
              context,
              Icons.share_outlined,
              'Sharing & Permissions',
              '/sharing',
            ),
            _setting(
              context,
              Icons.local_fire_department_outlined,
              'Streak & Badges',
              '/rewards',
            ),
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined, color: AppColors.primary),
                title: const Text(
                  'Dark Mode',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                value: s.themeMode == ThemeMode.dark,
                onChanged: (_) => s.toggleThemeMode(),
              ),
            ),
            _setting(
              context,
              Icons.notifications_outlined,
              'Critical Alerts',
              '/alerts',
            ),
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
      bottomNavigationBar: const PatientBottomNav(currentIndex: 3),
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
      border: Border.all(color: const Color(0xFFE3ECE9)),
    ),
    child: ListTile(
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: AppColors.mint,
        child: Icon(icon, color: AppColors.primary, size: 18),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: route != null ? () => Navigator.pushNamed(context, route) : null,
    ),
  );
}
