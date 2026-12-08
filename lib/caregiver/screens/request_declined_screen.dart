import 'package:flutter/material.dart';
import '../theme/caregiver_theme.dart';
import '../widgets/common.dart';
import 'link_patient_screen.dart';

class RequestDeclinedScreen extends StatelessWidget {
  const RequestDeclinedScreen({super.key, this.patientName = 'Alex'});
  final String patientName;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1FAF5),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                width: 180,
                height: 180,
                child: Stack(alignment: Alignment.center, children: [
                  Container(
                    width: 180,
                    height: 180,
                    decoration: const BoxDecoration(color: Color(0xFFDDF2EA), shape: BoxShape.circle),
                  ),
                  const Icon(Icons.person_rounded, size: 110, color: CareColors.primary),
                  Positioned(
                    right: 28,
                    bottom: 34,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: const CircleIcon(Icons.close_rounded,
                          size: 44, bg: Color(0xFFF9BDBD), color: CareColors.red),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 22),
              Text('Request declined', style: careText(30, weight: FontWeight.w800)),
              const SizedBox(height: 14),
              Text('$patientName declined your request.',
                  style: careText(17, weight: FontWeight.w700, color: CareColors.gray)),
              const SizedBox(height: 8),
              Text('You can ask again or contact the patient.',
                  textAlign: TextAlign.center, style: careText(15, color: CareColors.gray)),
              const SizedBox(height: 36),
              PrimaryButton(
                label: 'Try again',
                leading: Icons.refresh_rounded,
                onPressed: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const LinkPatientScreen())),
              ),
              const SizedBox(height: 12),
              OutlineButtonX(label: 'Back', onPressed: () => Navigator.of(context).maybePop()),
            ]),
          ),
        ),
      ),
    );
  }
}
