import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/api_feedback.dart';

AppBar pageHeader(String title) => AppBar(title: Text(title));

class PatientProfileScreen extends StatefulWidget {
  const PatientProfileScreen({super.key});
  @override
  State<PatientProfileScreen> createState() => _PatientProfileScreenState();
}

class _PatientProfileScreenState extends State<PatientProfileScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(text: AppState.instance.name);
  final dobController = TextEditingController(
    text: AppState.instance.dateOfBirth,
  );
  final height = TextEditingController(text: AppState.instance.height);
  final weight = TextEditingController(text: AppState.instance.weight);
  final emergency = TextEditingController(
    text: AppState.instance.emergencyContact,
  );
  String? selectedGender = AppState.instance.gender.isEmpty
      ? null
      : AppState.instance.gender;
  bool loading = false;

  @override
  void dispose() {
    name.dispose();
    dobController.dispose();
    height.dispose();
    weight.dispose();
    emergency.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(1990, 5, 14),
      firstDate: DateTime(1920),
      lastDate: now,
    );
    if (picked != null) {
      setState(() {
        dobController.text =
            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
        AppState.instance.age = '${now.year - picked.year}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: pageHeader('Set up your profile'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Set up your profile',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Help us personalize your experience for better health care.',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Full name',
                    hintText: 'Enter your full name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Full name is required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: dobController,
                  readOnly: true,
                  onTap: _pickDob,
                  decoration: const InputDecoration(
                    labelText: 'Date of birth',
                    hintText: 'Select your date of birth',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                    suffixIcon: Icon(Icons.keyboard_arrow_down_rounded),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Date of birth is required'
                      : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedGender,
                  decoration: const InputDecoration(
                    labelText: 'Gender',
                    hintText: 'Select your gender',
                    prefixIcon: Icon(Icons.wc_outlined),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Male', child: Text('Male')),
                    DropdownMenuItem(value: 'Female', child: Text('Female')),
                    DropdownMenuItem(
                      value: 'Prefer not to say',
                      child: Text('Prefer not to say'),
                    ),
                  ],
                  onChanged: (v) => setState(() => selectedGender = v),
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Please select your gender' : null,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: height,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Height (cm)',
                          hintText: 'Enter height',
                          prefixIcon: Icon(Icons.straighten_outlined),
                        ),
                        validator: (v) {
                          final val = double.tryParse(v?.trim() ?? '');
                          if (val == null || val < 40 || val > 260) {
                            return '40–260';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: weight,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Weight (kg)',
                          hintText: 'Enter weight',
                          prefixIcon: Icon(Icons.monitor_weight_outlined),
                        ),
                        validator: (v) {
                          final val = double.tryParse(v?.trim() ?? '');
                          if (val == null || val < 10 || val > 400) {
                            return '10–400';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: emergency,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Emergency contact (optional)',
                    hintText: 'Enter emergency contact number',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: loading
                      ? null
                      : () async {
                          if (!form.currentState!.validate()) return;
                          setState(() => loading = true);
                          try {
                            await AppState.instance.savePatientProfileApi(
                              fullName: name.text.trim(),
                              dob: dobController.text.trim(),
                              uiGender: selectedGender ?? 'Male',
                              heightCm: double.parse(height.text.trim()),
                              weightKg: double.parse(weight.text.trim()),
                              emergency: emergency.text.trim(),
                            );
                            if (!context.mounted) return;
                            Navigator.pushNamed(context, '/conditions');
                          } catch (e) {
                            if (!context.mounted) return;
                            showErrorSnackBar(context, e);
                          } finally {
                            if (mounted) {
                              setState(() => loading = false);
                            }
                          }
                        },
                  child: loading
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
                            Text('Continue'),
                            SizedBox(width: 8),
                            Icon(Icons.arrow_forward_rounded, size: 18),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ConditionSelectionScreen extends StatefulWidget {
  const ConditionSelectionScreen({super.key});
  @override
  State<ConditionSelectionScreen> createState() =>
      _ConditionSelectionScreenState();
}

class _ConditionSelectionScreenState extends State<ConditionSelectionScreen> {
  bool loading = false;
  final List<(String title, String? subtitle, IconData icon)> choices = const [
    ('Diabetes', 'Type 1 / Type 2', Icons.water_drop_outlined),
    ('Hypertension', null, Icons.speed_outlined),
    ('Asthma', null, Icons.air_rounded),
    ('Heart failure', null, Icons.monitor_heart_outlined),
    ('COPD', null, Icons.wind_power_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: pageHeader('Select your conditions'),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Select your conditions',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Select all that apply. Features are tailored to your choice.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ListView.builder(
                  itemCount: choices.length,
                  itemBuilder: (_, i) {
                    final item = choices[i];
                    final selected = AppState.instance.conditions.contains(
                      item.$1,
                    );
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          setState(() {
                            if (selected) {
                              AppState.instance.conditions.remove(item.$1);
                            } else {
                              AppState.instance.conditions.add(item.$1);
                            }
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: selected ? AppColors.mint : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : const Color(0xFFE1E8E6),
                              width: selected ? 1.8 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundColor: selected
                                    ? Colors.white
                                    : AppColors.mint,
                                child: Icon(
                                  item.$3,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.$1,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.text,
                                      ),
                                    ),
                                    if (item.$2 != null)
                                      Text(
                                        item.$2!,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.muted,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Icon(
                                selected
                                    ? Icons.check_box_rounded
                                    : Icons.check_box_outline_blank_rounded,
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.muted,
                                size: 24,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'You can change this later in Profile.',
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ),
              ElevatedButton(
                onPressed: loading
                    ? null
                    : () async {
                        if (AppState.instance.conditions.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Please select at least one health condition to continue.',
                              ),
                            ),
                          );
                          return;
                        }
                        if (AppState.instance.conditions.contains('Diabetes')) {
                          Navigator.pushNamed(context, '/diabetes');
                          return;
                        }
                        setState(() => loading = true);
                        try {
                          await AppState.instance.savePatientConditionsApi(
                            uiConditions: Set<String>.from(
                              AppState.instance.conditions,
                            ),
                          );
                          if (!context.mounted) return;
                          Navigator.pushNamedAndRemoveUntil(
                            context,
                            '/home',
                            (_) => false,
                          );
                        } catch (e) {
                          if (!context.mounted) return;
                          showErrorSnackBar(context, e);
                        } finally {
                          if (mounted) {
                            setState(() => loading = false);
                          }
                        }
                      },
                child: loading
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
                          Text('Continue'),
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
}

class DiabetesTypeScreen extends StatefulWidget {
  const DiabetesTypeScreen({super.key});
  @override
  State<DiabetesTypeScreen> createState() => _DiabetesTypeScreenState();
}

class _DiabetesTypeScreenState extends State<DiabetesTypeScreen> {
  bool loading = false;
  final List<(String title, String subtitle)> types = const [
    ('Type 1 Diabetes', 'Glucose + insulin dose tracking'),
    ('Type 2 Diabetes', 'Glucose + medication tracking'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: pageHeader('Diabetes type'),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Diabetes type',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose your type. Tracking options differ for each.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ListView.builder(
                  itemCount: types.length,
                  itemBuilder: (_, i) {
                    final type = types[i];
                    final selected = AppState.instance.diabetesType == type.$1;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => setState(
                          () => AppState.instance.diabetesType = type.$1,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: selected ? AppColors.mint : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : const Color(0xFFE1E8E6),
                              width: selected ? 1.8 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                selected
                                    ? Icons.radio_button_checked_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.muted,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      type.$1,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.text,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      type.$2,
                                      style: const TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              ElevatedButton(
                onPressed: loading
                    ? null
                    : () async {
                        if (AppState.instance.diabetesType.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('Please select an option to continue'),
                            ),
                          );
                          return;
                        }
                        setState(() => loading = true);
                        try {
                          await AppState.instance.savePatientConditionsApi(
                            uiConditions: {
                              ...AppState.instance.conditions,
                              'Diabetes',
                            },
                            uiDiabetesType: AppState.instance.diabetesType,
                          );
                          if (!context.mounted) return;
                          Navigator.pushNamedAndRemoveUntil(
                            context,
                            '/home',
                            (_) => false,
                          );
                        } catch (e) {
                          if (!context.mounted) return;
                          showErrorSnackBar(context, e);
                        } finally {
                          if (mounted) {
                            setState(() => loading = false);
                          }
                        }
                      },
                child: loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
