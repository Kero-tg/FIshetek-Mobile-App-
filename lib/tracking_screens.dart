import 'package:flutter/material.dart';

import 'app_state.dart';
import 'theme.dart';

AppBar trackingHeader(String title) => AppBar(title: Text(title));

class ConnectedDevicesScreen extends StatefulWidget {
  const ConnectedDevicesScreen({super.key});
  @override
  State<ConnectedDevicesScreen> createState() => _ConnectedDevicesScreenState();
}

class _ConnectedDevicesScreenState extends State<ConnectedDevicesScreen> {
  final connected = {0: true, 1: false};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: trackingHeader('Connected Devices'),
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
                  Icon(
                    Icons.bluetooth_searching_rounded,
                    color: AppColors.primary,
                    size: 34,
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Devices sync automatically when nearby',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            deviceCard(
              0,
              'Glucose Meter',
              'Last sync: Today, 9:20 AM',
              Icons.monitor_heart_rounded,
            ),
            deviceCard(
              1,
              'Smartwatch',
              'Ready to connect',
              Icons.watch_rounded,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Scanning for nearby devices...')),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Add Device'),
            ),
          ],
        ),
      ),
    );
  }

  Widget deviceCard(int id, String title, String subtitle, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5EBEA)),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppColors.pale,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          Switch(
            value: connected[id]!,
            activeThumbColor: AppColors.primary,
            onChanged: (v) => setState(() => connected[id] = v),
          ),
        ],
      ),
    );
  }
}

class MedicationManagementScreen extends StatelessWidget {
  const MedicationManagementScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final meds = AppState.instance.medications;
    return Scaffold(
      appBar: trackingHeader('My Medications'),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, '/add-medication'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: meds.isEmpty
            ? ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const SizedBox(height: 40),
                  const Center(
                    child: Icon(
                      Icons.medication_rounded,
                      size: 72,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Center(
                    child: Text(
                      'No medications added',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Center(
                    child: Text(
                      'Add your medication schedule to stay on track',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, '/add-medication'),
                    child: const Text('Add Medication'),
                  ),
                ],
              )
            : ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: meds.length,
                itemBuilder: (_, i) {
                  final m = meds[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.mint,
                        child: Icon(
                          Icons.medication_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                      title: Text(
                        m['name']!,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text('${m['dose']} · ${m['time']}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () {
                          AppState.instance.medications.removeAt(i);
                          Navigator.pushReplacementNamed(
                            context,
                            '/medications',
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class AddMedicationScreen extends StatefulWidget {
  const AddMedicationScreen({super.key});
  @override
  State<AddMedicationScreen> createState() => _AddMedicationScreenState();
}

class _AddMedicationScreenState extends State<AddMedicationScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final dose = TextEditingController();
  TimeOfDay time = const TimeOfDay(hour: 8, minute: 0);
  String frequency = 'Once daily';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: trackingHeader('Add Medication'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Medication name',
                    prefixIcon: Icon(Icons.medication_outlined),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: dose,
                  decoration: const InputDecoration(
                    labelText: 'Dose',
                    hintText: 'e.g. 500 mg',
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: frequency,
                  decoration: const InputDecoration(labelText: 'Frequency'),
                  items: ['Once daily', 'Twice daily', 'As needed']
                      .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                      .toList(),
                  onChanged: (v) => setState(() => frequency = v!),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  tileColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: Color(0xFFE1E8E6)),
                  ),
                  leading: const Icon(
                    Icons.schedule_rounded,
                    color: AppColors.primary,
                  ),
                  title: const Text('Reminder time'),
                  trailing: Text(
                    time.format(context),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onTap: () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: time,
                    );
                    if (t != null) setState(() => time = t);
                  },
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: () {
                    if (!form.currentState!.validate()) return;
                    AppState.instance.medications.add({
                      'name': name.text,
                      'dose': dose.text,
                      'time': time.format(context),
                      'frequency': frequency,
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Medication added')),
                    );
                    Navigator.pop(context);
                  },
                  child: const Text('Add Medication'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SymptomTrackingScreen extends StatefulWidget {
  const SymptomTrackingScreen({super.key});
  @override
  State<SymptomTrackingScreen> createState() => _SymptomTrackingScreenState();
}

class _SymptomTrackingScreenState extends State<SymptomTrackingScreen> {
  final symptoms = [
    'Headache',
    'Fatigue',
    'Dizziness',
    'Thirst',
    'Blurred vision',
    'Nausea',
    'Frequent urination',
    'No symptoms',
  ];
  final icons = [
    Icons.psychology_alt_outlined,
    Icons.battery_2_bar_rounded,
    Icons.sync_problem_rounded,
    Icons.local_drink_outlined,
    Icons.visibility_outlined,
    Icons.sick_outlined,
    Icons.water_drop_outlined,
    Icons.check_circle_outline_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: trackingHeader('Symptom Tracking'),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'How are you feeling?',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text(
                'Select any symptoms you experience',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.25,
                  ),
                  itemCount: symptoms.length,
                  itemBuilder: (_, i) {
                    final symptom = symptoms[i];
                    final selected = AppState.instance.symptoms.contains(
                      symptom,
                    );
                    return InkWell(
                      onTap: () => setState(() {
                        if (selected) {
                          AppState.instance.symptoms.remove(symptom);
                        } else {
                          AppState.instance.symptoms.add(symptom);
                        }
                      }),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        decoration: BoxDecoration(
                          color: selected ? AppColors.mint : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : const Color(0xFFE4EAE9),
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              icons[i],
                              size: 34,
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.muted,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              symptom,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppState.instance.symptoms.isEmpty
                            ? 'No symptoms saved'
                            : 'Symptoms saved successfully',
                      ),
                    ),
                  );
                  Navigator.pop(context);
                },
                child: const Text('Save Symptoms'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LifestyleTrackingScreen extends StatefulWidget {
  const LifestyleTrackingScreen({super.key});
  @override
  State<LifestyleTrackingScreen> createState() =>
      _LifestyleTrackingScreenState();
}

class _LifestyleTrackingScreenState extends State<LifestyleTrackingScreen> {
  double exercise = 30;
  String sleep = '7–8 hours';
  String meals = 'Balanced';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: trackingHeader('Lifestyle'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(
              'Today’s lifestyle',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.directions_run_rounded,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Physical activity',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      Text(
                        '${exercise.round()} min',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: exercise,
                    min: 0,
                    max: 120,
                    divisions: 24,
                    activeColor: AppColors.primary,
                    onChanged: (v) => setState(() => exercise = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            choiceSection(
              'Sleep',
              [
                'Less than 6 hours',
                '6–7 hours',
                '7–8 hours',
                'More than 8 hours',
              ],
              sleep,
              (v) => setState(() => sleep = v),
            ),
            const SizedBox(height: 16),
            choiceSection(
              'Meal quality',
              ['Balanced', 'Mostly healthy', 'Needs improvement'],
              meals,
              (v) => setState(() => meals = v),
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: () {
                AppState.instance.lifestyleActivity = '${exercise.round()} min';
                AppState.instance.lifestyleSleep = sleep;
                AppState.instance.lifestyleMeals = meals;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Lifestyle values saved')),
                );
                Navigator.pop(context);
              },
              child: const Text('Save Lifestyle'),
            ),
          ],
        ),
      ),
    );
  }

  Widget choiceSection(
    String title,
    List<String> choices,
    String selected,
    ValueChanged<String> onSelect,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: choices
                .map(
                  (x) => ChoiceChip(
                    label: Text(x),
                    selected: selected == x,
                    selectedColor: AppColors.mint,
                    onSelected: (_) => onSelect(x),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}
