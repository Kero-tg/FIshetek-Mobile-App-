import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/app_state.dart';
import '../../services/api_config.dart';
import '../../theme/app_theme.dart';
import '../../widgets/api_feedback.dart';
import 'health_screens.dart';

AppBar extraHeader(String title) => AppBar(title: Text(title));

void showShareDataSheet(BuildContext context) {
  final state = AppState.instance;
  final shareUrl = state.inviteLink.isNotEmpty
      ? state.inviteLink
      : 'https://fis7etk.app/share/${state.shareCode}';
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
              color: AppColors.mint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Verified patient invite code',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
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
                        content: Text('Share link copied to clipboard!'),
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
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    final state = AppState.instance;
    if (state.isDemoMode || state.userId == null) return;
    setState(() => _loading = true);
    try {
      await state.loadReportsApi(patientId: state.userId!, range: range);
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _exportReport() async {
    final state = AppState.instance;
    final pid = state.userId ?? 'demo';
    try {
      final res = await state.exportReportApi(patientId: pid, range: range);
      if (!mounted) return;
      final url = ApiConfig.resolveUrl(res['download_url']?.toString() ?? '');
      showSuccessSnackBar(context, 'Report ready: $url');
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        final readings = state.glucoseReadings;
        final report = state.selectedPatientReport;
        final rawSeries = report['series'] is List
            ? (report['series'] as List)
                .map((e) => (e is Map ? (e['value'] as num?)?.toDouble() : null))
                .whereType<double>()
                .toList()
            : const <double>[];

        final localAvg = readings.isEmpty
            ? 112
            : (readings
                          .map((r) => num.tryParse('${r['value']}') ?? 112)
                          .reduce((a, b) => a + b) /
                      readings.length)
                  .round();
        final avgText = report['average'] != null
            ? '${report['average']} mg/dL'
            : '$localAvg mg/dL';
        final tirText = report['tir_percent'] != null
            ? '${report['tir_percent']}%'
            : (readings.isEmpty ? '82%' : '85%');
        final adherenceText = report['adherence_percent'] != null
            ? '${report['adherence_percent']}%'
            : '${state.medicationAdherencePercent}%';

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
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: LinearProgressIndicator(color: AppColors.primary),
                  ),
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
                            '${state.streakDays}-Day Streak · ${state.streakPercent}% Goal',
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
                          onSelected: (_) {
                            setState(() => range = x);
                            _loadReport();
                          },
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
                          painter: _TrendPainter(values: rawSeries),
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
                      _summary('Average glucose', avgText),
                      _summary('In target range (TIR)', tirText),
                      _summary('Medication adherence', adherenceText),
                      if (report['highest'] != null)
                        _summary('Highest reading', '${report['highest']} mg/dL'),
                      if (report['lowest'] != null)
                        _summary('Lowest reading', '${report['lowest']} mg/dL'),
                      _summary('Glucose entries', '${readings.length} entries'),
                      _summary(
                        'Blood pressure entries',
                        '${state.bpReadings.length} entries',
                      ),
                      _summary(
                        'Weight',
                        '${state.weight.isEmpty ? '76' : state.weight} kg',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _exportReport,
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('Export Report'),
                ),
                const SizedBox(height: 10),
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
      },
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
  _TrendPainter({this.values = const []});

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    final List<Offset> points;
    if (values.length >= 2) {
      final minV = values.reduce((a, b) => a < b ? a : b);
      final maxV = values.reduce((a, b) => a > b ? a : b);
      final span = (maxV - minV).abs() < 1 ? 1.0 : (maxV - minV);
      points = List.generate(values.length, (i) {
        final x = (i / (values.length - 1)) * size.width;
        final norm = (values[i] - minV) / span;
        final y = size.height * (0.85 - norm * 0.65);
        return Offset(x, y);
      });
    } else {
      points = [
        Offset(0, size.height * .65),
        Offset(size.width * .2, size.height * .45),
        Offset(size.width * .4, size.height * .55),
        Offset(size.width * .6, size.height * .3),
        Offset(size.width * .8, size.height * .38),
        Offset(size.width, size.height * .22),
      ];
    }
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
  bool shouldRepaint(covariant _TrendPainter oldDelegate) =>
      oldDelegate.values != values;
}

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});
  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final controller = TextEditingController();
  final _scrollController = ScrollController();
  bool _sending = false;
  final messages = <Map<String, dynamic>>[
    {
      'fromUser': false,
      'text':
          'Hello! I can help explain your recorded trends and prepare questions for your care team.',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    if (AppState.instance.isDemoMode) return;
    try {
      await AppState.instance.loadAiHistory();
      if (!mounted) return;
      final history = AppState.instance.aiMessages;
      if (history.isNotEmpty) {
        setState(() {
          messages
            ..clear()
            ..addAll(
              history.reversed.map(
                (m) => {
                  'fromUser': m['sender'] == 'user',
                  'text': m['content']?.toString() ?? '',
                },
              ),
            );
        });
      }
    } catch (_) {
      // Keep welcome greeting when offline/empty.
    }
  }

  @override
  void dispose() {
    controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    if (_sending) return;
    final text = controller.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _sending = true;
      messages.add({'fromUser': true, 'text': text});
      controller.clear();
    });
    _scrollToBottom();
    try {
      final res = await AppState.instance.sendAiMessageApi(text);
      if (!mounted) return;
      final reply = res['reply']?.toString() ?? 'No response returned.';
      final disclaimer = res['disclaimer']?.toString() ?? '';
      setState(() {
        messages.add({
          'fromUser': false,
          'text': disclaimer.isEmpty ? reply : '$reply\n\n$disclaimer',
        });
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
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
                controller: _scrollController,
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
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: const InputDecoration(
                        hintText: 'Ask about your health',
                        prefixIcon: Icon(Icons.chat_bubble_outline),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filled(
                    onPressed: _sending ? null : _sendMessage,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    icon: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_rounded),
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
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        final badges = state.badges;
        final offers = state.rewardOffers;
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
                              '${state.streakDays} Days',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${state.points} pts · ${state.streakPercent}% weekly goal',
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
                            backgroundColor: earned
                                ? AppColors.mint
                                : const Color(0xFFE5EAE8),
                            child: Icon(
                              earned
                                  ? Icons.workspace_premium_rounded
                                  : Icons.lock_outline_rounded,
                              color:
                                  earned ? AppColors.primary : AppColors.muted,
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
                if (offers.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  const Text(
                    'Partner Offers',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  ...offers.map((offer) {
                    final offerId = offer['id']?.toString() ?? '';
                    final cost = offer['points_cost'] ?? 0;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: ListTile(
                        title: Text(
                          offer['title']?.toString() ?? 'Reward',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${offer['partner_name'] ?? ''} · $cost pts',
                        ),
                        trailing: ElevatedButton(
                          onPressed: () async {
                            try {
                              final res = await state.redeemRewardApi(offerId);
                              if (!context.mounted) return;
                              final voucher =
                                  res['voucher_code']?.toString() ?? '';
                              await showDialog<void>(
                                context: context,
                                builder: (dlgCtx) => AlertDialog(
                                  title: const Text('Reward Redeemed'),
                                  content: Text(
                                    'Voucher code: $voucher\nRemaining points: ${res['remaining_points'] ?? state.points}',
                                  ),
                                  actions: [
                                    ElevatedButton(
                                      onPressed: () => Navigator.pop(dlgCtx),
                                      child: const Text('Done'),
                                    ),
                                  ],
                                ),
                              );
                            } catch (e) {
                              if (context.mounted) {
                                showErrorSnackBar(context, e);
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(84, 36),
                          ),
                          child: const Text('Redeem'),
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        );
      },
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
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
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
                      final ack = a['acknowledged'] == 'true';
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        a['title'] ?? '',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        a['detail'] ?? '',
                                        style: const TextStyle(
                                          color: AppColors.muted,
                                        ),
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
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  onPressed: () => showSuccessSnackBar(
                                    context,
                                    'Emergency services: dial 123 or call your caregiver',
                                  ),
                                  icon: const Icon(
                                    Icons.phone_in_talk_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Call 123'),
                                ),
                                const SizedBox(width: 8),
                                if (!ack)
                                  OutlinedButton(
                                    onPressed: () async {
                                      try {
                                        await AppState.instance
                                            .dismissAlertApi(i);
                                        if (context.mounted) {
                                          showSuccessSnackBar(
                                            context,
                                            'Alert acknowledged',
                                          );
                                        }
                                      } catch (e) {
                                        if (context.mounted) {
                                          showErrorSnackBar(context, e);
                                        }
                                      }
                                    },
                                    child: const Text('Acknowledge'),
                                  )
                                else
                                  const Text(
                                    'Acknowledged',
                                    style: TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        );
      },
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
  void initState() {
    super.initState();
    if (!AppState.instance.isDemoMode) {
      Future.wait([
        AppState.instance.loadSharingSettings(),
        AppState.instance.loadPendingLinkRequests(),
      ]).catchError((_) => <void>[]);
    }
  }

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
                                    onPressed: () async {
                                      try {
                                        await state.respondToLinkRequestApi(
                                          req.id,
                                          approve: false,
                                        );
                                        if (context.mounted) {
                                          showSuccessSnackBar(
                                            context,
                                            'Declined ${req.requesterName}',
                                          );
                                        }
                                      } catch (e) {
                                        if (context.mounted) {
                                          showErrorSnackBar(context, e);
                                        }
                                      }
                                    },
                                    child: const Text('Decline'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () async {
                                      try {
                                        await state.respondToLinkRequestApi(
                                          req.id,
                                          approve: true,
                                        );
                                        if (context.mounted) {
                                          showSuccessSnackBar(
                                            context,
                                            'Approved ${req.requesterName}',
                                          );
                                        }
                                      } catch (e) {
                                        if (context.mounted) {
                                          showErrorSnackBar(context, e);
                                        }
                                      }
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
                        onChanged: (v) async {
                          try {
                            await state.updateEmergencyAutoShareApi(v);
                          } catch (e) {
                            if (context.mounted) showErrorSnackBar(context, e);
                          }
                        },
                      ),
                    ],
                  ),
                ),
                if (state.linkedUsers.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const Text(
                    'Active Linked Care Team',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  ...state.linkedUsers.map(
                    (lu) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE3ECE9)),
                      ),
                      child: ListTile(
                        title: Text(
                          lu['full_name']?.toString() ?? 'Care Member',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(lu['role']?.toString() ?? ''),
                        trailing: TextButton(
                          onPressed: () async {
                            try {
                              await state.revokeLinkApi(
                                lu['link_id']?.toString() ?? '',
                              );
                              if (context.mounted) {
                                showSuccessSnackBar(context, 'Link revoked');
                              }
                            } catch (e) {
                              if (context.mounted) {
                                showErrorSnackBar(context, e);
                              }
                            }
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.red,
                          ),
                          child: const Text('Revoke'),
                        ),
                      ),
                    ),
                  ),
                ],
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
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE3ECE9)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.key,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                entry.value,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        DropdownButton<String>(
                          value: const ['Allowed', 'Ask first', 'Not shared']
                                  .contains(entry.value)
                              ? entry.value
                              : 'Allowed',
                          underline: const SizedBox.shrink(),
                          items: const [
                            DropdownMenuItem(
                              value: 'Allowed',
                              child: Text('Allowed'),
                            ),
                            DropdownMenuItem(
                              value: 'Ask first',
                              child: Text('Ask first'),
                            ),
                            DropdownMenuItem(
                              value: 'Not shared',
                              child: Text('Not shared'),
                            ),
                          ],
                          onChanged: (v) async {
                            if (v == null) return;
                            try {
                              await state.updatePermissionApi(entry.key, v);
                            } catch (e) {
                              if (context.mounted) {
                                showErrorSnackBar(context, e);
                              }
                            }
                          },
                        ),
                      ],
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
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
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
                secondary:
                    const Icon(Icons.dark_mode_outlined, color: AppColors.primary),
                title: const Text(
                  'Dark Mode',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                value: s.themeMode == ThemeMode.dark,
                onChanged: (_) => s.toggleThemeMode(),
              ),
            ),
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: SwitchListTile(
                secondary:
                    const Icon(Icons.language_rounded, color: AppColors.primary),
                title: const Text(
                  'Arabic Check-ins (AR)',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                value: s.language == 'ar',
                onChanged: (isAr) async {
                  try {
                    await s.updatePreferencesApi(newLanguage: isAr ? 'ar' : 'en');
                  } catch (e) {
                    if (context.mounted) showErrorSnackBar(context, e);
                  }
                },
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
              onPressed: () async {
                await AppState.instance.logoutApi();
                if (!context.mounted) return;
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
      },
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
