import 'package:flutter/material.dart';

import 'app_state.dart';
import 'theme.dart';

AppBar header(String title) => AppBar(title: Text(title));

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({super.key});
  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  int nav = 0;

  @override
  Widget build(BuildContext context) {
    final name = AppState.instance.name.isEmpty
        ? 'Alex'
        : AppState.instance.name.split(' ').first;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 78,
        title: Row(
          children: [
            const CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.primary,
              child: Icon(Icons.person, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Good morning',
                    style: TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => Navigator.pushNamed(context, '/critical-alerts'),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Daily progress',
                          style: TextStyle(color: Colors.white70),
                        ),
                        SizedBox(height: 6),
                        Text(
                          '3 of 5 completed',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 64,
                    height: 64,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: .6,
                          strokeWidth: 7,
                          color: Colors.white,
                          backgroundColor: Color(0xFF557F79),
                        ),
                        Text(
                          '60%',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Quick actions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 12),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.45,
              children: [
                actionCard(
                  'Log reading',
                  Icons.monitor_heart_rounded,
                  AppColors.orange,
                  () => Navigator.pushNamed(context, '/glucose'),
                ),
                actionCard(
                  'Daily check-in',
                  Icons.fact_check_rounded,
                  AppColors.primary,
                  () => Navigator.pushNamed(context, '/checkin'),
                ),
                actionCard(
                  'Medications',
                  Icons.medication_rounded,
                  AppColors.red,
                  () => Navigator.pushNamed(context, '/medications'),
                ),
                actionCard(
                  'Symptoms',
                  Icons.healing_rounded,
                  AppColors.orange,
                  () => Navigator.pushNamed(context, '/symptoms'),
                ),
                actionCard(
                  'Reports',
                  Icons.insights_rounded,
                  AppColors.primary,
                  () => Navigator.pushNamed(context, '/reports'),
                ),
                actionCard(
                  'AI assistant',
                  Icons.smart_toy_outlined,
                  AppColors.orange,
                  () => Navigator.pushNamed(context, '/ai'),
                ),
                actionCard(
                  'Rewards',
                  Icons.workspace_premium_rounded,
                  AppColors.red,
                  () => Navigator.pushNamed(context, '/rewards'),
                ),
                actionCard(
                  'Sharing',
                  Icons.lock_outline_rounded,
                  AppColors.primary,
                  () => Navigator.pushNamed(context, '/sharing'),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Today',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pushNamed(context, '/lifestyle'),
                  child: const Text('Lifestyle'),
                ),
              ],
            ),
            insightCard(
              'Glucose',
              '128 mg/dL',
              'Latest reading',
              Icons.water_drop_rounded,
              AppColors.red,
            ),
            insightCard(
              'Next medication',
              'Metformin · 8:00 PM',
              'Take 1 tablet',
              Icons.schedule_rounded,
              AppColors.primary,
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: nav,
        onTap: (i) {
          setState(() => nav = i);
          if (i == 1) Navigator.pushNamed(context, '/glucose');
          if (i == 2) Navigator.pushNamed(context, '/medications');
          if (i == 3) Navigator.pushNamed(context, '/lifestyle');
          if (i == 4) Navigator.pushNamed(context, '/settings');
        },
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.muted,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.show_chart_rounded),
            label: 'Tracking',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.medication_rounded),
            label: 'Medication',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.self_improvement_rounded),
            label: 'Lifestyle',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget actionCard(
    String title,
    IconData icon,
    Color color,
    VoidCallback tap,
  ) {
    return InkWell(
      onTap: tap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE7ECEB)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget insightCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: AppColors.muted)),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class BloodGlucoseScreen extends StatefulWidget {
  const BloodGlucoseScreen({super.key});
  @override
  State<BloodGlucoseScreen> createState() => _BloodGlucoseScreenState();
}

class _BloodGlucoseScreenState extends State<BloodGlucoseScreen> {
  final form = GlobalKey<FormState>();
  final reading = TextEditingController();
  String timing = 'Before meal';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: header('Log Blood Glucose'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Enter your reading',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 24),
                Center(
                  child: Container(
                    width: 180,
                    height: 180,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.mint,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primary, width: 3),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 130,
                          child: TextFormField(
                            controller: reading,
                            textAlign: TextAlign.center,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(
                              fontSize: 38,
                              fontWeight: FontWeight.w800,
                            ),
                            decoration: const InputDecoration(
                              hintText: '--',
                              border: InputBorder.none,
                              filled: false,
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) return 'Required';
                              final n = num.tryParse(v);
                              if (n == null || n < 20 || n > 600) {
                                return 'Enter 20–600';
                              }
                              return null;
                            },
                          ),
                        ),
                        const Text(
                          'mg/dL',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  'When did you measure?',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children:
                      ['Before meal', 'After meal', 'Fasting', 'Before bed']
                          .map(
                            (x) => ChoiceChip(
                              label: Text(x),
                              selected: timing == x,
                              selectedColor: AppColors.mint,
                              onSelected: (_) => setState(() => timing = x),
                            ),
                          )
                          .toList(),
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: () {
                    if (!form.currentState!.validate()) return;
                    AppState.instance.glucoseReadings.add({
                      'value': reading.text,
                      'timing': timing,
                      'date': DateTime.now().toIso8601String(),
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Reading saved successfully'),
                      ),
                    );
                    Navigator.pop(context);
                  },
                  child: const Text('Save Reading'),
                ),
              ],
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
  int mood = 3;
  double energy = 3;
  bool medicine = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: header('Daily Check-in'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(
              'How are you feeling today?',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 20),
            const Text('Mood'),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [1, 2, 3, 4, 5]
                  .map(
                    (n) => InkWell(
                      onTap: () => setState(() => mood = n),
                      child: CircleAvatar(
                        radius: 26,
                        backgroundColor: mood == n
                            ? AppColors.primary
                            : const Color(0xFFE9EFEE),
                        child: Icon(
                          n < 3
                              ? Icons.sentiment_dissatisfied
                              : n == 3
                              ? Icons.sentiment_neutral
                              : Icons.sentiment_satisfied,
                          color: mood == n ? Colors.white : AppColors.muted,
                          size: 30,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 28),
            const Text('Energy level'),
            Slider(
              value: energy,
              min: 1,
              max: 5,
              divisions: 4,
              label: energy.round().toString(),
              activeColor: AppColors.primary,
              onChanged: (v) => setState(() => energy = v),
            ),
            const SizedBox(height: 20),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Medication taken'),
              subtitle: const Text('I took my medication today'),
              value: medicine,
              activeThumbColor: AppColors.primary,
              onChanged: (v) => setState(() => medicine = v),
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Daily check-in saved')),
                );
                Navigator.pop(context);
              },
              child: const Text('Save Check-in'),
            ),
          ],
        ),
      ),
    );
  }
}
