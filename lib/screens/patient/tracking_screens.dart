import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/api_feedback.dart';

AppBar trackingHeader(String title) => AppBar(title: Text(title));

class ConnectedDevicesScreen extends StatefulWidget {
  const ConnectedDevicesScreen({super.key});
  @override
  State<ConnectedDevicesScreen> createState() => _ConnectedDevicesScreenState();
}

class _ConnectedDevicesScreenState extends State<ConnectedDevicesScreen> {
  bool _syncing = false;

  Future<void> _syncNow() async {
    setState(() => _syncing = true);
    try {
      final devices = AppState.instance.connectedDevices;
      var syncedAny = false;
      for (var i = 0; i < devices.length; i++) {
        if (devices[i]['connected'] == true) {
          await AppState.instance.syncDeviceApi(i);
          syncedAny = true;
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            syncedAny
                ? 'All connected devices synced!'
                : 'No connected devices to sync.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      showErrorSnackBar(context, e);
    } finally {
      if (mounted) {
        setState(() => _syncing = false);
      }
    }
  }

  Future<void> _addDeviceDialog() async {
    final nameCtrl = TextEditingController();
    String type = 'Glucometer';
    final added = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Add Device'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Device name',
                  hintText: 'e.g. FreeStyle Libre 3',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: type,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Device type'),
                items: const [
                  DropdownMenuItem(
                    value: 'Glucometer',
                    child: Text('Glucometer', overflow: TextOverflow.ellipsis),
                  ),
                  DropdownMenuItem(
                    value: 'Blood Pressure Monitor',
                    child: Text(
                      'Blood Pressure Monitor',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'Smart Scale',
                    child: Text('Smart Scale', overflow: TextOverflow.ellipsis),
                  ),
                  DropdownMenuItem(
                    value: 'Smartwatch',
                    child: Text('Smartwatch', overflow: TextOverflow.ellipsis),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setModalState(() => type = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx, true);
              },
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
    if (added == true && nameCtrl.text.trim().isNotEmpty) {
      try {
        await AppState.instance.registerDeviceApi(
          deviceName: nameCtrl.text.trim(),
          deviceType: type,
        );
        if (mounted) {
          setState(() {});
          showSuccessSnackBar(context, 'Device registered');
        }
      } catch (e) {
        if (mounted) showErrorSnackBar(context, e);
      }
    }
    nameCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final devices = AppState.instance.connectedDevices;
    return Scaffold(
      appBar: trackingHeader('Device Sync'),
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
                    size: 28,
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Sync readings automatically from your glucometer, BP monitor, or smart scale.',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ...devices.asMap().entries.map((entry) {
              final idx = entry.key;
              final d = entry.value;
              final isConnected = d['connected'] == true;
              final icon = d['type'] == 'Glucometer'
                  ? Icons.water_drop_outlined
                  : d['type'] == 'Blood Pressure Monitor'
                  ? Icons.monitor_heart_outlined
                  : d['type'] == 'Smartwatch'
                  ? Icons.watch_rounded
                  : Icons.monitor_weight_outlined;
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE5EBEA)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppColors.mint,
                      child: Icon(icon, color: AppColors.primary, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d['name'].toString(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${d['type']} · ${d['lastSync']}',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: isConnected,
                      activeThumbColor: AppColors.primary,
                      onChanged: (v) => setState(() {
                        d['connected'] = v;
                        d['lastSync'] = v ? 'Synced just now' : 'Disconnected';
                      }),
                    ),
                    IconButton(
                      tooltip: 'Remove device',
                      onPressed: () => setState(() => devices.removeAt(idx)),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _addDeviceDialog,
              icon: const Icon(Icons.add),
              label: const Text('Add Device'),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _syncing ? null : _syncNow,
              icon: _syncing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.sync_rounded),
              label: Text(_syncing ? 'Syncing...' : 'Sync Now'),
            ),
          ],
        ),
      ),
    );
  }
}

class MedicationManagementScreen extends StatefulWidget {
  const MedicationManagementScreen({super.key});
  @override
  State<MedicationManagementScreen> createState() =>
      _MedicationManagementScreenState();
}

class _MedicationManagementScreenState
    extends State<MedicationManagementScreen> {
  Future<void> _editMedicationDialog(int index) async {
    final m = AppState.instance.medications[index];
    final nameCtrl = TextEditingController(text: m['name'] ?? '');
    final doseCtrl = TextEditingController(text: m['dose'] ?? '');
    final timeCtrl = TextEditingController(text: m['time'] ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Medication'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Medication name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: doseCtrl,
              decoration: const InputDecoration(labelText: 'Dose'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: timeCtrl,
              decoration: const InputDecoration(labelText: 'Time'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true && nameCtrl.text.trim().isNotEmpty) {
      setState(() {
        AppState.instance.medications[index] = {
          'name': nameCtrl.text.trim(),
          'dose': doseCtrl.text.trim(),
          'time': timeCtrl.text.trim(),
          'taken': m['taken'] ?? 'false',
        };
      });
    }
    nameCtrl.dispose();
    doseCtrl.dispose();
    timeCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final meds = AppState.instance.medications;
    return Scaffold(
      appBar: trackingHeader('My Medications'),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.pushNamed(context, '/add-medication');
          if (mounted) setState(() {});
        },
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
                    onPressed: () async {
                      await Navigator.pushNamed(context, '/add-medication');
                      if (mounted) setState(() {});
                    },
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
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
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
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${m['dose']} · ${m['time']}'),
                          const SizedBox(height: 6),
                          if (m['taken'] != 'true')
                            OutlinedButton.icon(
                              onPressed: () async {
                                try {
                                  final res =
                                      await AppState.instance.logDoseApi(i);
                                  if (!context.mounted) return;
                                  setState(() {});
                                  final pts = res['points_earned'] ?? 5;
                                  showSuccessSnackBar(
                                    context,
                                    'Marked ${m['name']} as taken · +$pts pts',
                                  );
                                } catch (e) {
                                  if (context.mounted) {
                                    showErrorSnackBar(context, e);
                                  }
                                }
                              },
                              icon: const Icon(Icons.check_rounded, size: 16),
                              label: const Text('Take Now'),
                              style: OutlinedButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                              ),
                            )
                          else
                            const Text(
                              'Taken today',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Edit medication',
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: AppColors.primary,
                            ),
                            onPressed: () => _editMedicationDialog(i),
                          ),
                          IconButton(
                            tooltip: 'Delete medication',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              try {
                                await AppState.instance
                                    .deleteMedicationApi(i);
                                if (mounted) setState(() {});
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
  String medForm = 'pill';
  bool _saving = false;

  @override
  void dispose() {
    name.dispose();
    dose.dispose();
    super.dispose();
  }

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
                  onPressed: _saving
                      ? null
                      : () async {
                          if (!form.currentState!.validate()) return;
                          setState(() => _saving = true);
                          try {
                            final hhmm =
                                '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
                            final uiRepeat = frequency == 'Once daily'
                                ? 'Daily'
                                : frequency;
                            await AppState.instance.createMedicationApi(
                              medName: name.text.trim(),
                              dose: dose.text.trim(),
                              uiForm: medForm,
                              uiRepeat: uiRepeat,
                              rawTime: hhmm,
                            );
                            if (!context.mounted) return;
                            showSuccessSnackBar(context, 'Medication added');
                            Navigator.pop(context);
                          } catch (e) {
                            if (!context.mounted) return;
                            showErrorSnackBar(context, e);
                          } finally {
                            if (mounted) {
                              setState(() => _saving = false);
                            }
                          }
                        },
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Add Medication'),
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
  final List<(String label, IconData icon)> symptoms = const [
    ('Headache', Icons.psychology_alt_outlined),
    ('Fatigue', Icons.battery_2_bar_rounded),
    ('Dizziness', Icons.sync_problem_rounded),
    ('Thirst', Icons.local_drink_outlined),
    ('Blurred vision', Icons.visibility_outlined),
    ('Nausea', Icons.sick_outlined),
    ('Frequent urination', Icons.water_drop_outlined),
    ('Shortness of breath', Icons.air_rounded),
  ];

  String severity = AppState.instance.symptomSeverity;
  final notesController = TextEditingController(
    text: AppState.instance.symptomNotes,
  );

  @override
  void dispose() {
    notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: trackingHeader('Symptoms'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'How are you feeling?',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Select any symptoms, severity level, and notes.',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 18),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 2.5,
              ),
              itemCount: symptoms.length,
              itemBuilder: (_, i) {
                final item = symptoms[i];
                final selected = AppState.instance.symptoms.contains(item.$1);
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() {
                    if (selected) {
                      AppState.instance.symptoms.remove(item.$1);
                    } else {
                      AppState.instance.symptoms.add(item.$1);
                    }
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.mint : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? AppColors.primary
                            : const Color(0xFFE1E8E6),
                        width: selected ? 1.6 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 15,
                          backgroundColor: selected
                              ? Colors.white
                              : AppColors.mint,
                          child: Icon(
                            item.$2,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.$1,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE3ECE9)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Severity',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: ['Mild', 'Moderate', 'Severe'].map((level) {
                      final active = severity == level;
                      final color = level == 'Severe'
                          ? AppColors.red
                          : level == 'Moderate'
                          ? const Color(0xFFE79A1E)
                          : AppColors.primary;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => setState(() => severity = level),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: active ? color : Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: active ? color : const Color(0xFFDCE5E2),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                level,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: active ? Colors.white : AppColors.text,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Notes (optional)',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Describe when it started or triggers...',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                if (AppState.instance.symptoms.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please select at least one symptom.'),
                    ),
                  );
                  return;
                }
                try {
                  final res = await AppState.instance.logSymptomApi(
                    selectedSymptoms: AppState.instance.symptoms.toList(),
                    severity: severity,
                    note: notesController.text.trim(),
                  );
                  if (!context.mounted) return;
                  final pts = res['points_earned'] ?? 10;
                  showSuccessSnackBar(
                    context,
                    'Symptoms & severity saved · +$pts pts',
                  );
                  if (severity == 'Severe' ||
                      res['alert_triggered']?['severity'] == 'Critical') {
                    Navigator.pushReplacementNamed(context, '/critical-alerts');
                  } else {
                    Navigator.pop(context);
                  }
                } catch (e) {
                  if (!context.mounted) return;
                  showErrorSnackBar(context, e);
                }
              },
              child: const Text('Save Symptoms'),
            ),
          ],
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
  final mealNameController = TextEditingController();
  final carbsController = TextEditingController();
  String mealType = 'Breakfast';

  final activityNameController = TextEditingController();
  double exerciseMinutes = 30;
  String activityIntensity = 'Moderate';
  String sleep = '7–8 hours';
  bool _editMode = false;

  @override
  void dispose() {
    mealNameController.dispose();
    carbsController.dispose();
    activityNameController.dispose();
    super.dispose();
  }

  Future<void> _editMealDialog(int index) async {
    final item = AppState.instance.mealsLog[index];
    final descCtrl = TextEditingController(text: item['items'] ?? '');
    final carbsCtrl = TextEditingController(
      text: (item['carbs'] ?? '').replaceAll('g', '').replaceAll('—', ''),
    );
    String type = item['meal'] ?? 'Breakfast';
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text('Edit Meal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'Meal type'),
                items: const ['Breakfast', 'Lunch', 'Dinner', 'Snack']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModal(() => type = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(labelText: 'Meal description'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: carbsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Carbs (g)'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (saved == true && descCtrl.text.trim().isNotEmpty) {
      setState(() {
        AppState.instance.mealsLog[index] = {
          'meal': type,
          'items': descCtrl.text.trim(),
          'carbs': carbsCtrl.text.trim().isEmpty
              ? '—'
              : '${carbsCtrl.text.trim()}g',
          'time': item['time'] ?? 'Just now',
        };
      });
    }
    descCtrl.dispose();
    carbsCtrl.dispose();
  }

  Future<void> _editActivityDialog(int index) async {
    final item = AppState.instance.activityLog[index];
    final nameCtrl = TextEditingController(text: item['activity'] ?? '');
    final durCtrl = TextEditingController(
      text: (item['duration'] ?? '30').replaceAll(' min', ''),
    );
    String intensity = item['intensity'] ?? 'Moderate';
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text('Edit Activity'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Activity name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: durCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Duration (min)'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: intensity,
                decoration: const InputDecoration(labelText: 'Intensity'),
                items: const ['Light', 'Moderate', 'Intense']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModal(() => intensity = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (saved == true && nameCtrl.text.trim().isNotEmpty) {
      setState(() {
        AppState.instance.activityLog[index] = {
          'activity': nameCtrl.text.trim(),
          'duration': '${durCtrl.text.trim().isEmpty ? '30' : durCtrl.text.trim()} min',
          'intensity': intensity,
          'time': item['time'] ?? 'Just now',
        };
      });
    }
    nameCtrl.dispose();
    durCtrl.dispose();
  }

  Future<void> _addMeal() async {
    final name = mealNameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a meal name first.')),
      );
      return;
    }
    final carbsRaw = carbsController.text.trim();
    try {
      await AppState.instance.logMealApi(
        mealType: mealType,
        items: name,
        carbs: carbsRaw.isEmpty ? null : '${carbsRaw}g',
      );
      if (!mounted) return;
      setState(() {
        mealNameController.clear();
        carbsController.clear();
      });
      showSuccessSnackBar(context, 'Meal logged (+5 pts)');
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    }
  }

  Future<void> _addActivity() async {
    final act = activityNameController.text.trim().isEmpty
        ? 'Walking'
        : activityNameController.text.trim();
    try {
      await AppState.instance.logActivityApi(
        activityName: act,
        durationMin: exerciseMinutes.round(),
        uiIntensity: activityIntensity,
      );
      if (!mounted) return;
      setState(() {
        AppState.instance.lifestyleActivity = '${exerciseMinutes.round()} min';
        activityNameController.clear();
      });
      showSuccessSnackBar(context, 'Activity logged (+10 pts)');
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: trackingHeader('Meals & Activity'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Meals',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE3ECE9)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    children: ['Breakfast', 'Lunch', 'Dinner', 'Snack']
                        .map(
                          (m) => ChoiceChip(
                            label: Text(m),
                            selected: mealType == m,
                            selectedColor: AppColors.mint,
                            onSelected: (_) => setState(() => mealType = m),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: mealNameController,
                          decoration: const InputDecoration(
                            hintText: 'Meal description',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: carbsController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            hintText: 'Carbs (g)',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _addMeal,
                    icon: const Icon(Icons.add),
                    label: const Text('Log Meal'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            ...AppState.instance.mealsLog.asMap().entries.map(
              (entry) {
                final idx = entry.key;
                final m = entry.value;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE3ECE9)),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.mint,
                        child: Icon(
                          Icons.restaurant_rounded,
                          color: AppColors.primary,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${m['meal']}: ${m['items']}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              'Carbs: ${m['carbs']} · ${m['time']}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit meal',
                        onPressed: () => _editMealDialog(idx),
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 19,
                          color: AppColors.primary,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Delete meal',
                        onPressed: () => setState(
                          () => AppState.instance.mealsLog.removeAt(idx),
                        ),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 19,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            const Text(
              'Physical Activity',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE3ECE9)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: activityNameController,
                    decoration: const InputDecoration(
                      hintText: 'Activity (e.g. Walking, Cycling)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Text(
                        'Duration',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      Text(
                        '${exerciseMinutes.round()} min',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: exerciseMinutes,
                    min: 5,
                    max: 120,
                    divisions: 23,
                    activeColor: AppColors.primary,
                    onChanged: (v) => setState(() => exerciseMinutes = v),
                  ),
                  Wrap(
                    spacing: 8,
                    children: ['Light', 'Moderate', 'Intense']
                        .map(
                          (x) => ChoiceChip(
                            label: Text(x),
                            selected: activityIntensity == x,
                            selectedColor: AppColors.mint,
                            onSelected: (_) =>
                                setState(() => activityIntensity = x),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _addActivity,
                    icon: const Icon(Icons.directions_run_rounded),
                    label: const Text('Log Activity'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            ...AppState.instance.activityLog.asMap().entries.map(
              (entry) {
                final idx = entry.key;
                final a = entry.value;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE3ECE9)),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.mint,
                        child: Icon(
                          Icons.directions_run_rounded,
                          color: AppColors.primary,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${a['activity']} (${a['duration']})',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              '${a['intensity']} · ${a['time']}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit activity',
                        onPressed: () => _editActivityDialog(idx),
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 19,
                          color: AppColors.primary,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Delete activity',
                        onPressed: () => setState(
                          () => AppState.instance.activityLog.removeAt(idx),
                        ),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 19,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      setState(() => _editMode = !_editMode);
                      if (AppState.instance.mealsLog.isNotEmpty) {
                        _editMealDialog(0);
                      } else if (AppState.instance.activityLog.isNotEmpty) {
                        _editActivityDialog(0);
                      }
                    },
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      AppState.instance.lifestyleSleep = sleep;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Meals & Activity saved!'),
                        ),
                      );
                      Navigator.pop(context);
                    },
                    child: const Text('Done'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
