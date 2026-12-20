import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/app_state.dart';
import '../../widgets/api_feedback.dart';
import '../theme/caregiver_theme.dart';
import '../widgets/common.dart';
import 'request_declined_screen.dart';

class LinkPatientScreen extends StatefulWidget {
  const LinkPatientScreen({super.key, this.onLinkedRoute});
  final String? onLinkedRoute;

  @override
  State<LinkPatientScreen> createState() => _LinkPatientScreenState();
}

class _LinkPatientScreenState extends State<LinkPatientScreen> {
  final _codes = List.generate(6, (_) => TextEditingController());
  final _nodes = List.generate(6, (_) => FocusNode());
  final _link = TextEditingController();
  String? _error;

  String get _code => _codes.map((c) => c.text).join();
  bool get _codeComplete => _code.length == 6;
  bool get _ready => _codeComplete || _link.text.trim().isNotEmpty;

  @override
  void dispose() {
    for (final c in _codes) {
      c.dispose();
    }
    for (final n in _nodes) {
      n.dispose();
    }
    _link.dispose();
    super.dispose();
  }

  void _fill(String digits, {int from = 0}) {
    for (var k = 0; k < digits.length && from + k < 6; k++) {
      _codes[from + k].text = digits[k];
    }
    final next = (from + digits.length).clamp(0, 5);
    _nodes[next].requestFocus();
  }

  void _onChanged(int i, String v) {
    setState(() => _error = null);
    if (v.length > 1) {
      // Pasted / typed over an existing digit: spread across boxes.
      _codes[i].text = v[0];
      _fill(v.substring(1), from: i + 1);
    } else if (v.isNotEmpty && i < 5) {
      _nodes[i + 1].requestFocus();
    }
    setState(() {});
  }

  KeyEventResult _onKey(int i, KeyEvent e) {
    if (e is KeyDownEvent &&
        e.logicalKey == LogicalKeyboardKey.backspace &&
        _codes[i].text.isEmpty &&
        i > 0) {
      _codes[i - 1].clear();
      _nodes[i - 1].requestFocus();
      setState(() {});
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) {
      setState(() => _error = 'Clipboard is empty.');
      return;
    }
    setState(() {
      _link.text = text;
      _error = null;
      final m = RegExp(r'(\d{6})').firstMatch(text);
      if (m != null) _fill(m.group(1)!);
    });
  }

  String? _extractCode() {
    if (_codeComplete) return _code;
    return RegExp(r'(\d{6})').firstMatch(_link.text)?.group(1);
  }

  Future<void> _send() async {
    final link = _link.text.trim();
    final code = _extractCode();
    if (!_codeComplete && link.isEmpty) {
      setState(() => _error = 'Enter the 6-digit code or paste an invite link.');
      return;
    }
    if (code == null) {
      setState(() => _error = 'That link doesn\'t contain a valid 6-digit code.');
      return;
    }
    setState(() => _error = null);
    FocusScope.of(context).unfocus();

    String result;
    try {
      result = await AppState.instance.requestPatientLinkApi(code);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = formatApiError(e));
      return;
    }
    if (!mounted) return;

    if (result == 'declined') {
      Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => const RequestDeclinedScreen(patientName: 'Ahmed')));
      return;
    }
    if (result == 'invalid') {
      setState(() => _error =
          'No patient found with code $code.${AppState.instance.isDemoMode ? ' Demo code is ${AppState.instance.shareCode}.' : ''}');
      return;
    }

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Request sent', style: careText(18, weight: FontWeight.w800)),
        content: Text(
          'Your request for code $code was sent. Wait for patient approval in Sharing & Notifications.',
          style: careText(14),
        ),
        actions: [
          TextButton(
            onPressed: () {
              final nav = Navigator.of(context);
              nav.pop();
              if (widget.onLinkedRoute != null) {
                nav.pushNamedAndRemoveUntil(
                  widget.onLinkedRoute!,
                  (r) => r.isFirst,
                );
              } else {
                nav.pop();
              }
            },
            child: const Text('OK'),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded, color: CareColors.primary, size: 28),
              ),
              Text('Link to a patient', style: careText(24, weight: FontWeight.w800)),
            ]),
            Padding(
              padding: const EdgeInsets.only(left: 56, bottom: 14),
              child: Text('Enter the code the patient shared with you.',
                  style: careText(15, color: CareColors.gray)),
            ),
            SoftCard(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const CircleIcon(Icons.person_outline_rounded, size: 50),
                  const SizedBox(width: 12),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Patient code', style: careText(18, weight: FontWeight.w700)),
                    Text('Enter the 6-digit code', style: careText(14, color: CareColors.gray)),
                  ]),
                ]),
                const SizedBox(height: 14),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  for (var i = 0; i < 6; i++)
                    Flexible(
                      child: Padding(
                        padding: EdgeInsets.only(right: i == 5 ? 0 : 8),
                        child: AspectRatio(aspectRatio: 1, child: _codeBox(i)),
                      ),
                    ),
                ]),
                const SizedBox(height: 10),
                Text(
                  'Demo patient code: 482915 (0xxxxx simulates declined)',
                  style: careText(12, color: CareColors.gray),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            Row(children: [
              const Expanded(child: Divider(thickness: 1.5)),
              const SizedBox(width: 40),
              const Expanded(child: Divider(thickness: 1.5)),
            ]),
            const SizedBox(height: 14),
            SoftCard(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const CircleIcon(Icons.link_rounded, size: 50),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Paste invite link', style: careText(18, weight: FontWeight.w700)),
                      Text('Paste the link the patient shared',
                          style: careText(14, color: CareColors.gray)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _link,
                      keyboardType: TextInputType.url,
                      onChanged: (_) => setState(() => _error = null),
                      style: careText(14),
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFFD9DEE0))),
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: CareColors.primary, width: 1.5)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  TextButton.icon(
                    onPressed: _paste,
                    icon: const Icon(Icons.content_paste_rounded, size: 20),
                    label: Text('Paste', style: careText(16, weight: FontWeight.w700, color: CareColors.primary)),
                    style: TextButton.styleFrom(
                      foregroundColor: CareColors.primary,
                      backgroundColor: CareColors.chip,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ]),
              ]),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: CareColors.chip.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                const CircleIcon(Icons.verified_user_rounded, size: 48, bg: Color(0xFFBFE6D9)),
                const SizedBox(width: 14),
                Expanded(
                  child: Text('The patient must approve before\nyou can see anything.',
                      style: careText(15, weight: FontWeight.w600)),
                ),
              ]),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Row(children: [
                const Icon(Icons.error_outline, color: CareColors.red, size: 18),
                const SizedBox(width: 6),
                Expanded(child: Text(_error!, style: careText(13, weight: FontWeight.w600, color: CareColors.red))),
              ]),
            ],
            const SizedBox(height: 18),
            PrimaryButton(
              label: 'Send request',
              trailing: Icons.arrow_forward_rounded,
              enabled: _ready,
              onPressed: _send,
            ),
          ]),
        ),
      ),
    );
  }

  Widget _codeBox(int i) {
    final filled = _codes[i].text.isNotEmpty;
    return Focus(
      onKeyEvent: (_, e) => _onKey(i, e),
      child: TextField(
        controller: _codes[i],
        focusNode: _nodes[i],
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        textInputAction: i == 5 ? TextInputAction.done : TextInputAction.next,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
        style: careText(24, weight: FontWeight.w800, color: CareColors.primary),
        onChanged: (v) => _onChanged(i, v),
        decoration: InputDecoration(
          counterText: '',
          contentPadding: EdgeInsets.zero,
          filled: true,
          fillColor: filled ? CareColors.mint : Colors.white,
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: filled ? CareColors.chip : const Color(0xFFD9DEE0), width: 1.4)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: CareColors.primary, width: 2)),
        ),
      ),
    );
  }
}
