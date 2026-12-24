part of 'app_state.dart';

extension AppStateApi on AppState {
  void _handleSessionExpired() {
    isLoggedIn = false;
    userId = null;
    notifyListeners();
  }

  /// Clears mock demo arrays when switching to a real backend-authenticated session.
  void _clearCollectionsForLiveSession() {
    medications.clear();
    medicationsDetailed.clear();
    glucoseReadings.clear();
    bpReadings.clear();
    weightReadings.clear();
    symptoms.clear();
    symptomHistory.clear();
    dailyCheckIns.clear();
    mealsLog.clear();
    activityLog.clear();
    connectedDevices.clear();
    devicesDetailed.clear();
    checkinQuestions.clear();
    linkedPatients.clear();
    linkedUsers.clear();
    caregiverPatientsList.clear();
    doctorPatientsList.clear();
    linkRequests.clear();
    notifications.clear();
    alerts.clear();
    rewardOffers.clear();
    aiMessages.clear();
    followUps.clear();
    deniedClinicianSections.clear();
    conditions.clear();
    diabetesType = '';
    doctorName = '';
    doctorPlanNotes = '';
    lastPlanUpdateTime = '';
    shareCode = '';
    selectedPatientReport = {};
    selectedPatient = '';
    selectedPatientId = null;
    badges.clear();
    points = 0;
    streakDays = 0;
    streakPercent = 0;
  }

  /// Restores session from encrypted token storage on SplashScreen launch.
  /// Returns the target route when authenticated, or null if login/onboarding is required.
  Future<String?> tryRestoreSession() async {
    try {
      final tokens = await apiClient.tokenStorage.readTokens();
      if (tokens == null || tokens.accessToken.isEmpty) {
        return null;
      }
      return await hydrateFromAuthMe();
    } catch (_) {
      return null;
    }
  }

  /// Verifies password on `/auth/login`.
  /// Returns `null` when an email OTP verification step is required before issuing tokens.
  Future<String?> loginWithEmail({
    required String emailInput,
    required String password,
  }) async {
    final res = await authApi.login(email: emailInput, password: password);
    if (res['otp_required'] == true || res['access_token'] == null) {
      return null;
    }
    return hydrateFromAuthMe();
  }

  Future<String> verifyLoginOtp({
    required String emailInput,
    required String code,
  }) async {
    await authApi.verifyLoginOtp(email: emailInput, code: code);
    return hydrateFromAuthMe();
  }

  /// Registers a new email/password account on `/auth/register`.
  /// Returns `null` when email OTP verification is required before issuing tokens.
  Future<String?> registerWithEmail({
    required String fullName,
    required String emailInput,
    required String password,
  }) async {
    final res = await authApi.register(
      fullName: fullName,
      email: emailInput,
      password: password,
    );
    if (res['otp_required'] == true || res['access_token'] == null) {
      return null;
    }
    return hydrateFromAuthMe();
  }

  Future<String> verifyRegisterOtp({
    required String emailInput,
    required String code,
  }) async {
    await authApi.verifyRegisterOtp(email: emailInput, code: code);
    return hydrateFromAuthMe();
  }

  Future<String> loginWithGoogleToken(String idToken) async {
    await authApi.googleLogin(idToken: idToken);
    return hydrateFromAuthMe();
  }

  Future<void> logoutApi() async {
    try {
      if (!isDemoMode) {
        await authApi.logout();
      }
      await GoogleAuthService.instance.signOut();
    } finally {
      isLoggedIn = false;
      isDemoMode = true;
      userId = null;
      notifyListeners();
    }
  }

  /// Fetches `/auth/me`, hydrates profile flags & initial data, and returns next route.
  Future<String> hydrateFromAuthMe() async {
    final me = await authApi.getMe();
    isDemoMode = false;
    isLoggedIn = true;
    _clearCollectionsForLiveSession();

    final user = _asMap(me['user']);
    userId = user['id']?.toString();
    name = user['full_name']?.toString() ?? name;
    email = user['email']?.toString() ?? email;
    language = user['language']?.toString() ?? 'en';
    timezone = user['timezone']?.toString() ?? 'Africa/Cairo';

    final apiRole = me['role']?.toString() ?? user['role']?.toString();
    profileSetupComplete = me['profile_complete'] == true;
    conditionsComplete = me['conditions_complete'] == true;
    shareCode = me['share_code']?.toString() ?? '';
    inviteLink = me['invite_link']?.toString() ?? '';
    unreadNotificationCount = ApiMappers.toInt(me['unread_count']) ?? 0;

    final rawConditions = _asList(me['conditions']);
    conditions
      ..clear()
      ..addAll(rawConditions.map((c) => ApiMappers.conditionToUi(c.toString())));
    if (me['diabetes_type'] != null) {
      diabetesType = ApiMappers.diabetesTypeToUi(me['diabetes_type']?.toString());
    }

    if (apiRole == null || apiRole.isEmpty) {
      notifyListeners();
      return '/role';
    }

    role = apiRole;
    if (role == 'Patient') {
      if (!profileSetupComplete) {
        notifyListeners();
        return '/profile';
      }
      if (!conditionsComplete) {
        notifyListeners();
        return '/conditions';
      }
      await refreshPatientDashboard();
      return '/home';
    }

    if (role == 'Caregiver') {
      if (!profileSetupComplete) {
        notifyListeners();
        return '/caregiver-profile';
      }
      await refreshCaregiverDashboard();
      return '/caregiver-home';
    }

    if (role == 'Doctor') {
      if (!profileSetupComplete) {
        notifyListeners();
        return '/doctor-profile';
      }
      await refreshDoctorDashboard();
      return '/doctor-home';
    }

    notifyListeners();
    return '/role';
  }

  Future<void> selectRoleApi(String nextRole) async {
    role = nextRole;
    if (!isDemoMode) {
      await authApi.setRole(nextRole);
    }
    notifyListeners();
  }

  Future<void> savePatientProfileApi({
    required String fullName,
    required String dob,
    required String uiGender,
    required double heightCm,
    required double weightKg,
    String? emergency,
    int? personalBestPef,
  }) async {
    name = fullName;
    dateOfBirth = dob;
    gender = uiGender;
    age = '${ApiMappers.computeAgeFromDob(dob)}';
    height = heightCm.round().toString();
    weight = weightKg.round().toString();
    emergencyContact = emergency ?? '';
    pefPersonalBest = personalBestPef;
    profileSetupComplete = true;

    if (!isDemoMode) {
      final res = await authApi.upsertPatientProfile(
        fullName: fullName,
        dob: dob,
        gender: ApiMappers.genderToApi(uiGender),
        heightCm: heightCm,
        weightKg: weightKg,
        emergencyContact: emergency,
        pefPersonalBest: personalBestPef,
      );
      shareCode = res['share_code']?.toString() ?? shareCode;
      inviteLink = res['invite_link']?.toString() ?? inviteLink;
    }
    notifyListeners();
  }

  Future<void> savePatientConditionsApi({
    required Set<String> uiConditions,
    String? uiDiabetesType,
  }) async {
    // Snapshot first because callers commonly pass `this.conditions` directly;
    // clearing `conditions` before copying would wipe `uiConditions` to empty.
    final nextConditions = Set<String>.from(uiConditions);
    final hasDiabetes = nextConditions.contains('Diabetes');
    final effectiveDiabetesType =
        uiDiabetesType ?? (hasDiabetes ? diabetesType : null);

    if (!isDemoMode) {
      final apiConditions =
          nextConditions.map(ApiMappers.conditionToApi).toList();
      await authApi.updatePatientConditions(
        conditions: apiConditions,
        diabetesType: hasDiabetes
            ? ApiMappers.diabetesTypeToApi(effectiveDiabetesType)
            : null,
      );
    }

    conditions
      ..clear()
      ..addAll(nextConditions);
    if (uiDiabetesType != null) {
      diabetesType = uiDiabetesType;
    }
    conditionsComplete = true;

    if (!isDemoMode) {
      await refreshPatientDashboard();
    } else {
      notifyListeners();
    }
  }

  Future<void> saveCaregiverProfileApi({
    required String fullName,
    required String phone,
    required String relationship,
  }) async {
    name = fullName;
    caregiverPhone = phone;
    caregiverRelationship = relationship;
    profileSetupComplete = true;

    if (!isDemoMode) {
      await authApi.upsertCaregiverProfile(
        fullName: fullName,
        phone: phone,
        relationship: relationship,
      );
      await refreshCaregiverDashboard();
    } else {
      notifyListeners();
    }
  }

  Future<void> saveDoctorProfileApi({
    required String fullName,
    required String phone,
    required String specialtyClinic,
    required String licenseNumber,
  }) async {
    name = fullName;
    doctorName = fullName;
    doctorPhone = phone;
    doctorSpecialty = specialtyClinic;
    doctorLicense = licenseNumber;
    profileSetupComplete = true;

    if (!isDemoMode) {
      await authApi.upsertDoctorProfile(
        fullName: fullName,
        phone: phone,
        specialtyClinic: specialtyClinic,
        licenseNumber: licenseNumber,
      );
      await refreshDoctorDashboard();
    } else {
      notifyListeners();
    }
  }

  Future<void> refreshPatientDashboard() async {
    if (isDemoMode || userId == null) return;
    isSyncing = true;
    notifyListeners();

    try {
      await Future.wait([
        _safeLoad(() => loadVitals(patientId: userId)),
        _safeLoad(() => loadMedications(patientId: userId)),
        _safeLoad(loadDevices),
        _safeLoad(() => loadSymptoms(patientId: userId)),
        _safeLoad(() => loadLifestyle(patientId: userId)),
        _safeLoad(() => loadAlerts(patientId: userId)),
        _safeLoad(loadNotifications),
        _safeLoad(loadRewards),
        _safeLoad(loadSharingSettings),
        _safeLoad(loadPendingLinkRequests),
        _safeLoad(loadCheckinQuestions),
        _safeLoad(() => loadCheckins(patientId: userId)),
        _safeLoad(() => loadFollowUpPlan(userId!)),
        _safeLoad(() => loadReportsApi(patientId: userId!, range: '7 days')),
      ]);
    } finally {
      isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _safeLoad(Future<void> Function() task) async {
    try {
      await task();
    } catch (_) {
      // Partial screen fetches tolerate empty initial state cleanly.
    }
  }

  Future<void> loadVitals({String? patientId}) async {
    if (isDemoMode) return;
    final res = await patientApi.listVitals(patientId: patientId, limit: 50);
    final rows = _asList(res['data']);
    glucoseReadings.clear();
    bpReadings.clear();
    weightReadings.clear();

    for (final raw in rows) {
      final row = _asMap(raw);
      final type = row['vital_type']?.toString();
      final timeStr = ApiMappers.formatTimestamp(row['recorded_at']?.toString());
      final status = row['status']?.toString() ?? 'In target';
      final note = row['note']?.toString() ?? '';

      if (type == 'glucose') {
        final v = ApiMappers.toInt(row['value_primary']) ?? 0;
        glucoseReadings.add({
          'id': row['id']?.toString() ?? '',
          'value': '$v',
          'tag': row['tag']?.toString() ?? 'Random',
          'time': timeStr,
          'note': note,
          'status': status,
        });
      } else if (type == 'bp') {
        final sys = ApiMappers.toInt(row['value_primary']) ?? 0;
        final dia = ApiMappers.toInt(row['value_secondary']) ?? 0;
        bpReadings.add({
          'id': row['id']?.toString() ?? '',
          'systolic': '$sys',
          'diastolic': '$dia',
          'time': timeStr,
          'note': note,
          'status': status,
        });
      } else if (type == 'weight') {
        final wt = ApiMappers.toDouble(row['value_primary']) ?? 0;
        final wtStr = wt == wt.roundToDouble() ? '${wt.round()}' : wt.toStringAsFixed(1);
        weightReadings.add({
          'id': row['id']?.toString() ?? '',
          'value': wtStr,
          'time': timeStr,
          'note': note,
          'status': status,
        });
      }
    }
    notifyListeners();
  }

  /// Logs a vital reading (`glucose`, `bp`, `weight`, `spo2`, `pef`, etc.) to `/vitals`.
  /// Returns full backend response containing `reading`, `status`, `alert_triggered`, `follow_up_prompt`, `needs_personal_best`.
  Future<Map<String, dynamic>> logVitalApi({
    required String vitalType,
    required double valuePrimary,
    double? valueSecondary,
    String? tag,
    String? note,
    String source = 'manual',
  }) async {
    if (isDemoMode) {
      if (vitalType == 'glucose') {
        final v = valuePrimary.round();
        final status = v >= glucoseAlertThreshold
            ? 'Critical'
            : (v <= glucoseLowThreshold ? 'Critical' : 'In target');
        glucoseReadings.insert(0, {
          'value': '$v',
          'tag': tag ?? 'Fasting',
          'time': 'Just now',
          'note': note ?? '',
          'status': status,
        });
        checkGlucoseThresholdAndNotify(v);
        return {
          'status': status,
          'alert_triggered': status == 'Critical'
              ? {'severity': 'Critical', 'title': 'Critical glucose reading'}
              : null,
          'points_earned': 10,
        };
      }
      if (vitalType == 'bp') {
        bpReadings.insert(0, {
          'systolic': '${valuePrimary.round()}',
          'diastolic': '${(valueSecondary ?? 80).round()}',
          'time': 'Just now',
          'note': note ?? '',
          'status': valuePrimary < bpSystolicLow ? 'Warning' : 'In target',
        });
        notifyListeners();
        return {
          'status': valuePrimary < bpSystolicLow ? 'Warning' : 'In target',
          'follow_up_prompt': valuePrimary < bpSystolicLow
              ? {'ask_symptoms': true}
              : null,
          'points_earned': 10,
        };
      }
      if (vitalType == 'weight') {
        final wStr = valuePrimary == valuePrimary.roundToDouble()
            ? '${valuePrimary.round()}'
            : valuePrimary.toStringAsFixed(1);
        weight = wStr;
        weightReadings.insert(0, {
          'value': wStr,
          'time': 'Just now',
          'note': note ?? '',
          'status': 'Stable',
        });
        notifyListeners();
        return {'status': 'Stable', 'points_earned': 10};
      }
      return {'status': 'In target', 'points_earned': 10};
    }

    final res = await patientApi.logVital(
      vitalType: vitalType,
      valuePrimary: valuePrimary,
      valueSecondary: valueSecondary,
      tag: tag,
      note: note,
      source: source,
    );

    if (res['alert_triggered'] is Map) {
      lastAlertTriggered = _asMap(res['alert_triggered']);
    }

    await Future.wait([
      _safeLoad(() => loadVitals(patientId: userId)),
      _safeLoad(() => loadAlerts(patientId: userId)),
      _safeLoad(loadRewards),
      _safeLoad(loadNotifications),
    ]);
    return res;
  }

  Future<void> loadMedications({String? patientId}) async {
    if (isDemoMode) return;
    final res = await patientApi.listMedications(patientId: patientId);
    final rows = _asList(res['data']);
    serverAdherencePercent = ApiMappers.toInt(res['adherence_percent']) ?? 100;

    medicationsDetailed.clear();
    medications.clear();

    for (final raw in rows) {
      final m = _asMap(raw);
      medicationsDetailed.add(m);
      final times = _asList(m['times_json']).map((t) => t.toString()).toList();
      final displayTime = times.isNotEmpty
          ? ApiMappers.format24HourForDisplay(times.first)
          : 'As needed';
      final logs = _asList(m['today_logs']).map(_asMap).toList();
      final isTakenToday = logs.any((l) => l['status'] == 'taken');

      medications.add({
        'id': m['id']?.toString() ?? '',
        'name': m['name']?.toString() ?? '',
        'dose': m['dose']?.toString() ?? '',
        'time': displayTime,
        'taken': isTakenToday ? 'true' : 'false',
        'form': m['form']?.toString() ?? 'pill',
        'repeat': ApiMappers.repeatRuleToUi(m['repeat_rule']?.toString()),
      });
    }
    notifyListeners();
  }

  Future<void> createMedicationApi({
    required String medName,
    required String dose,
    required String uiForm,
    required String uiRepeat,
    required String rawTime,
    bool reminderEnabled = true,
  }) async {
    final form = ApiMappers.medicationFormToApi(uiForm);
    final repeat = ApiMappers.repeatRuleToApi(uiRepeat);
    final hhmm = ApiMappers.timeTo24Hour(rawTime);
    final times = repeat == 'as_needed' ? <String>[] : <String>[hhmm];

    if (isDemoMode) {
      medications.add({
        'name': medName.trim(),
        'dose': dose.trim(),
        'time': rawTime,
        'taken': 'false',
        'form': uiForm,
        'repeat': uiRepeat,
      });
      notifyListeners();
      return;
    }

    await patientApi.createMedication(
      name: medName,
      dose: dose,
      form: form,
      repeatRule: repeat,
      timesJson: times,
      reminderEnabled: reminderEnabled,
    );
    await loadMedications(patientId: userId);
  }

  Future<Map<String, dynamic>> logDoseApi(int index) async {
    if (index < 0 || index >= medications.length) return const {};
    final med = medications[index];
    if (isDemoMode) {
      med['taken'] = 'true';
      notifyListeners();
      return {'points_earned': 5};
    }

    final medId = med['id'] ?? '';
    if (medId.isEmpty) return const {};
    final res = await patientApi.logDose(medicationId: medId);
    await Future.wait([
      _safeLoad(() => loadMedications(patientId: userId)),
      _safeLoad(loadRewards),
    ]);
    return res;
  }

  Future<void> deleteMedicationApi(int index) async {
    if (index < 0 || index >= medications.length) return;
    final med = medications[index];
    if (isDemoMode) {
      medications.removeAt(index);
      notifyListeners();
      return;
    }
    final medId = med['id'] ?? '';
    if (medId.isNotEmpty) {
      await patientApi.deleteMedication(medId);
    }
    await loadMedications(patientId: userId);
  }

  Future<void> loadDevices() async {
    if (isDemoMode) return;
    final res = await patientApi.listDevices();
    final rows = _asList(res['data']);
    devicesDetailed.clear();
    connectedDevices.clear();
    for (final raw in rows) {
      final d = _asMap(raw);
      devicesDetailed.add(d);
      final synced = d['last_synced_at']?.toString();
      connectedDevices.add({
        'id': d['id']?.toString() ?? '',
        'name': d['name']?.toString() ?? 'Medical Device',
        'type': d['device_type']?.toString() ?? 'Sensor',
        'connected': d['is_connected'] == true,
        'lastSync': synced != null
            ? 'Synced ${ApiMappers.formatTimestamp(synced)}'
            : 'Ready to sync',
      });
    }
    notifyListeners();
  }

  Future<void> registerDeviceApi({
    required String deviceName,
    required String deviceType,
  }) async {
    if (isDemoMode) {
      connectedDevices.add({
        'name': deviceName,
        'type': deviceType,
        'connected': true,
        'lastSync': 'Connected just now',
      });
      notifyListeners();
      return;
    }
    await patientApi.registerDevice(name: deviceName, deviceType: deviceType);
    await loadDevices();
  }

  Future<Map<String, dynamic>> syncDeviceApi(int index) async {
    if (index < 0 || index >= connectedDevices.length) return const {};
    final d = connectedDevices[index];
    if (isDemoMode) {
      d['connected'] = true;
      d['lastSync'] = 'Synced just now';
      notifyListeners();
      return {'synced_count': 1};
    }
    final deviceId = d['id']?.toString() ?? '';
    if (deviceId.isEmpty) return const {};

    final deviceType = (d['type'] ?? '').toString().toLowerCase();
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final sampleReading = deviceType.contains('pressure')
        ? {
            'vital_type': 'bp',
            'value_primary': 124,
            'value_secondary': 79,
            'recorded_at': nowIso,
          }
        : deviceType.contains('scale') || deviceType.contains('weight')
            ? {
                'vital_type': 'weight',
                'value_primary': double.tryParse(weight) ?? 76,
                'recorded_at': nowIso,
              }
            : {
                'vital_type': 'glucose',
                'value_primary': 108,
                'tag': 'Fasting',
                'recorded_at': nowIso,
              };

    final res = await patientApi.syncDevice(
      deviceId: deviceId,
      readings: [sampleReading],
    );
    await Future.wait([
      _safeLoad(loadDevices),
      _safeLoad(() => loadVitals(patientId: userId)),
      _safeLoad(() => loadAlerts(patientId: userId)),
      _safeLoad(loadRewards),
    ]);
    return res;
  }

  Future<void> loadCheckinQuestions() async {
    if (isDemoMode) return;
    final res = await patientApi.getCheckinQuestions();
    final rows = _asList(res['data']);
    checkinQuestions
      ..clear()
      ..addAll(rows.map(_asMap));
    notifyListeners();
  }

  Future<void> loadCheckins({String? patientId}) async {
    if (isDemoMode) return;
    final res = await patientApi.listCheckins(patientId: patientId);
    final rows = _asList(res['data']);
    dailyCheckIns.clear();
    for (final raw in rows) {
      final c = _asMap(raw);
      dailyCheckIns.add({
        'feeling': c['feeling']?.toString() ?? 'Good',
        'note': c['note']?.toString() ?? '',
        'time': c['checkin_date']?.toString() ??
            ApiMappers.formatTimestamp(c['created_at']?.toString()),
      });
    }
    notifyListeners();
  }

  Future<Map<String, dynamic>> submitCheckinApi({
    required String feeling,
    required List<Map<String, String>> answers,
    String? note,
  }) async {
    if (isDemoMode) {
      dailyCheckIns.insert(0, {
        'feeling': feeling,
        'note': note ?? '',
        'time': 'Just now',
      });
      notifyListeners();
      return {'points_earned': 15};
    }

    final res = await patientApi.submitCheckin(
      feeling: feeling,
      answers: answers,
      note: note,
    );
    if (res['alert_triggered'] is Map) {
      lastAlertTriggered = _asMap(res['alert_triggered']);
    }
    await Future.wait([
      _safeLoad(() => loadCheckins(patientId: userId)),
      _safeLoad(() => loadAlerts(patientId: userId)),
      _safeLoad(loadRewards),
      _safeLoad(loadNotifications),
    ]);
    return res;
  }

  Future<void> loadSymptoms({String? patientId}) async {
    if (isDemoMode) return;
    final res = await patientApi.listSymptoms(patientId: patientId);
    final rows = _asList(res['data']);
    symptomHistory.clear();
    for (final raw in rows) {
      final s = _asMap(raw);
      final list = _asList(s['symptoms']).map((e) => e.toString()).join(', ');
      symptomHistory.add({
        'symptoms': list,
        'severity': s['severity']?.toString() ?? 'Mild',
        'note': s['note']?.toString() ?? '',
        'time': ApiMappers.formatTimestamp(s['recorded_at']?.toString()),
      });
    }
    notifyListeners();
  }

  Future<Map<String, dynamic>> logSymptomApi({
    required List<String> selectedSymptoms,
    required String severity,
    String? note,
    String? readingId,
  }) async {
    if (isDemoMode) {
      symptomSeverity = severity;
      symptomNotes = note ?? '';
      symptomHistory.insert(0, {
        'symptoms': selectedSymptoms.join(', '),
        'severity': severity,
        'note': note ?? '',
        'time': 'Just now',
      });
      if (severity == 'Severe') {
        alerts.insert(0, {
          'title': 'Critical: Severe symptom reported',
          'detail': selectedSymptoms.join(', '),
          'time': 'Just now',
          'severity': 'Critical',
        });
      }
      notifyListeners();
      return {'points_earned': 10};
    }

    final res = await patientApi.logSymptom(
      symptoms: selectedSymptoms,
      severity: severity,
      note: note,
      readingId: readingId,
    );
    if (res['alert_triggered'] is Map) {
      lastAlertTriggered = _asMap(res['alert_triggered']);
    }
    await Future.wait([
      _safeLoad(() => loadSymptoms(patientId: userId)),
      _safeLoad(() => loadAlerts(patientId: userId)),
      _safeLoad(loadRewards),
      _safeLoad(loadNotifications),
    ]);
    return res;
  }

  Future<void> loadLifestyle({String? patientId}) async {
    if (isDemoMode) return;
    final res = await patientApi.getLifestyleSummary(patientId: patientId);
    final meals = _asList(res['meals']);
    final acts = _asList(res['activities']);
    mealsLog.clear();
    for (final raw in meals) {
      final m = _asMap(raw);
      mealsLog.add({
        'meal': m['meal_type']?.toString() ?? 'Meal',
        'items': m['items']?.toString() ?? '',
        'carbs': m['carbs']?.toString() ?? '-',
        'time': ApiMappers.formatTimestamp(m['recorded_at']?.toString()),
      });
    }
    activityLog.clear();
    for (final raw in acts) {
      final a = _asMap(raw);
      activityLog.add({
        'activity': a['activity_name']?.toString() ?? 'Activity',
        'duration': '${a['duration_min'] ?? 0} min',
        'intensity':
            ApiMappers.activityIntensityToUi(a['intensity']?.toString()),
        'time': ApiMappers.formatTimestamp(a['recorded_at']?.toString()),
      });
    }
    final latestSleep = res['latest_sleep_hours'];
    if (latestSleep != null) {
      lifestyleSleep = '$latestSleep hrs';
    }
    notifyListeners();
  }

  Future<void> logMealApi({
    required String mealType,
    required String items,
    String? carbs,
    double? hydrationLiters,
  }) async {
    if (isDemoMode) {
      mealsLog.insert(0, {
        'meal': mealType,
        'items': items,
        'carbs': (carbs == null || carbs.isEmpty) ? '-' : carbs,
        'time': 'Just now',
      });
      notifyListeners();
      return;
    }
    await patientApi.logMeal(
      mealType: mealType,
      items: items,
      carbs: carbs,
      hydrationLiters: hydrationLiters,
    );
    await Future.wait([
      _safeLoad(() => loadLifestyle(patientId: userId)),
      _safeLoad(loadRewards),
    ]);
  }

  Future<void> logActivityApi({
    required String activityName,
    required int durationMin,
    required String uiIntensity,
    double? sleepHours,
  }) async {
    if (isDemoMode) {
      activityLog.insert(0, {
        'activity': activityName,
        'duration': '$durationMin min',
        'intensity': uiIntensity,
        'time': 'Just now',
      });
      if (sleepHours != null) {
        lifestyleSleep = '$sleepHours hrs';
      }
      notifyListeners();
      return;
    }
    await patientApi.logActivity(
      activityName: activityName,
      durationMin: durationMin,
      intensity: ApiMappers.activityIntensityToApi(uiIntensity),
      sleepHours: sleepHours,
    );
    await Future.wait([
      _safeLoad(() => loadLifestyle(patientId: userId)),
      _safeLoad(loadRewards),
    ]);
  }

  Future<void> loadAlerts({String? patientId}) async {
    if (isDemoMode) return;
    final res = await patientApi.listAlerts(patientId: patientId, limit: 30);
    final rows = _asList(res['data']);
    alerts.clear();
    for (final raw in rows) {
      final a = _asMap(raw);
      alerts.add({
        'id': a['id']?.toString() ?? '',
        'title': a['title']?.toString() ?? 'Alert',
        'detail': a['detail']?.toString() ?? '',
        'time': ApiMappers.formatTimestamp(a['created_at']?.toString()),
        'severity': a['severity']?.toString() ?? 'Warning',
        'acknowledged': a['patient_acknowledged_at'] != null ? 'true' : 'false',
        'patient_name': a['patient_name']?.toString() ?? '',
      });
    }
    notifyListeners();
  }

  Future<void> dismissAlertApi(int index) async {
    if (index < 0 || index >= alerts.length) return;
    final alert = alerts[index];
    if (isDemoMode) {
      alert['acknowledged'] = 'true';
      notifyListeners();
      return;
    }
    final alertId = alert['id'] ?? '';
    if (alertId.isNotEmpty) {
      await patientApi.dismissAlert(alertId);
      alert['acknowledged'] = 'true';
    }
    notifyListeners();
  }

  Future<void> loadNotifications() async {
    if (isDemoMode) return;
    final res = await patientApi.listNotifications(limit: 30);
    final rows = _asList(res['data']);
    final meta = _asMap(res['meta']);
    unreadNotificationCount =
        ApiMappers.toInt(meta['unread_count']) ?? unreadNotificationCount;

    notifications.clear();
    for (final raw in rows) {
      final n = _asMap(raw);
      notifications.add(
        AppNotification(
          id: n['id']?.toString() ?? '',
          title: n['title']?.toString() ?? 'Notification',
          detail: n['detail']?.toString() ?? '',
          time: ApiMappers.formatTimestamp(n['created_at']?.toString()),
          category: n['category']?.toString() ?? 'Reminder',
          targetRole: n['target_role']?.toString() ?? 'All',
          isRead: n['is_read'] == true,
        ),
      );
    }
    notifyListeners();
  }

  Future<void> markAllNotificationsReadApi(String targetRole) async {
    markAllRead(targetRole);
    unreadNotificationCount = 0;
    if (!isDemoMode) {
      await _safeLoad(patientApi.markAllNotificationsRead);
    }
    notifyListeners();
  }

  Future<void> loadSharingSettings() async {
    if (isDemoMode) return;
    final res = await linksApi.getSharingPermissions();
    shareCode = res['share_code']?.toString() ?? shareCode;
    inviteLink = res['invite_link']?.toString() ?? inviteLink;
    emergencyAlertsAutoShare = res['emergency_alerts_auto_share'] == true;

    final perms = _asMap(res['permissions']);
    if (perms.isNotEmpty) {
      patientPermissions.addAll(ApiMappers.permissionsToUi(perms));
    }

    final linked = _asList(res['linked_users']).map(_asMap).toList();
    linkedUsers
      ..clear()
      ..addAll(linked);
    shareWithCaregiver = linked.any((u) => u['role'] == 'Caregiver');
    shareWithDoctor = linked.any((u) => u['role'] == 'Doctor');
    notifyListeners();
  }

  Future<void> loadPendingLinkRequests() async {
    if (isDemoMode) return;
    final res = await linksApi.listPendingRequests(limit: 30);
    final rows = _asList(res['data']);
    linkRequests.clear();
    for (final raw in rows) {
      final r = _asMap(raw);
      linkRequests.add(
        LinkRequest(
          id: r['id']?.toString() ?? '',
          requesterName: r['requester_name']?.toString() ?? 'Care Team Member',
          requesterRole: r['requester_role']?.toString() ?? 'Caregiver',
          code: shareCode,
          time: ApiMappers.formatTimestamp(r['created_at']?.toString()),
          status: LinkRequestStatus.pending,
        ),
      );
    }
    notifyListeners();
  }

  Future<void> respondToLinkRequestApi(
    String requestId, {
    required bool approve,
  }) async {
    if (isDemoMode) {
      respondToLinkRequest(requestId, approve: approve);
      return;
    }
    await linksApi.respondToRequest(requestId: requestId, approve: approve);
    await Future.wait([
      _safeLoad(loadPendingLinkRequests),
      _safeLoad(loadSharingSettings),
      _safeLoad(loadNotifications),
    ]);
  }

  Future<void> updatePermissionApi(String uiKey, String permissionValue) async {
    patientPermissions[uiKey] = permissionValue;
    notifyListeners();
    if (isDemoMode) return;

    final apiKey = ApiMappers.uiToApiPermissionKey[uiKey];
    if (apiKey == null) return;
    await linksApi.updateSharingPermissions(
      permissions: {apiKey: permissionValue},
    );
  }

  Future<void> updateEmergencyAutoShareApi(bool enabled) async {
    emergencyAlertsAutoShare = enabled;
    notifyListeners();
    if (isDemoMode) return;
    await linksApi.updateSharingPermissions(emergencyAlertsAutoShare: enabled);
  }

  Future<void> revokeLinkApi(String linkId) async {
    if (isDemoMode) return;
    await linksApi.revokeLink(linkId);
    await loadSharingSettings();
  }

  Future<Map<String, dynamic>> loadReportsApi({
    required String patientId,
    String range = '7 days',
    String vitalType = 'glucose',
  }) async {
    if (isDemoMode) return selectedPatientReport;
    final apiRange = ApiMappers.reportRangeToApi(range);
    final res = await patientApi.getReports(
      patientId: patientId,
      range: apiRange,
      vitalType: vitalType,
    );
    selectedPatientReport = res;
    notifyListeners();
    return res;
  }

  Future<Map<String, dynamic>> exportReportApi({
    required String patientId,
    String range = '7 days',
  }) async {
    if (isDemoMode) {
      return {
        'download_url': '/demo/export',
        'expires_at': DateTime.now().add(const Duration(hours: 1)).toIso8601String(),
      };
    }
    return patientApi.createReportExport(
      patientId: patientId,
      range: ApiMappers.reportRangeToApi(range),
    );
  }

  Future<void> loadRewards() async {
    if (isDemoMode) return;
    final res = await patientApi.getRewards();
    points = ApiMappers.toInt(res['points']) ?? 0;
    streakDays = ApiMappers.toInt(res['streak_days']) ?? 0;
    streakPercent = (streakDays * 14).clamp(0, 100);

    final rawBadges = _asList(res['badges']);
    badges.clear();
    for (final b in rawBadges) {
      final m = _asMap(b);
      badges.add({
        'code': m['code']?.toString() ?? '',
        'title': m['title']?.toString() ?? '',
        'subtitle': m['subtitle']?.toString() ?? '',
        'earned': m['earned'] == true,
      });
    }

    rewardOffers
      ..clear()
      ..addAll(_asList(res['offers']).map(_asMap));
    notifyListeners();
  }

  Future<Map<String, dynamic>> redeemRewardApi(String offerId) async {
    if (isDemoMode) {
      return {'voucher_code': 'DEMO-1234', 'remaining_points': points};
    }
    final res = await patientApi.redeemReward(offerId);
    await loadRewards();
    return res;
  }

  Future<void> loadAiHistory() async {
    if (isDemoMode) return;
    final res = await patientApi.getAiHistory(limit: 40);
    final rows = _asList(res['data']);
    aiMessages
      ..clear()
      ..addAll(rows.map(_asMap));
    notifyListeners();
  }

  Future<Map<String, dynamic>> sendAiMessageApi(String message) async {
    if (isDemoMode) {
      return {
        'reply':
            'Demo summary: Latest glucose $latestGlucoseValue mg/dL, BP $latestBpValue, adherence $medicationAdherencePercent%. Please consult your doctor for clinical decisions.',
        'disclaimer': 'Educational summary only.',
      };
    }
    final res = await patientApi.sendAiChat(message);
    await _safeLoad(loadAiHistory);
    return res;
  }

  Future<void> updatePreferencesApi({String? newLanguage, String? newTimezone}) async {
    if (newLanguage != null) language = newLanguage;
    if (newTimezone != null) timezone = newTimezone;
    notifyListeners();
    if (isDemoMode) return;
    await authApi.updatePreferences(language: newLanguage, timezone: newTimezone);
  }

  Future<String> requestPatientLinkApi(String code) async {
    if (isDemoMode) {
      return sendLinkRequest(
        requesterName: name,
        requesterRole: role,
        code: code,
      );
    }
    try {
      await linksApi.requestLink(code);
      return 'sent';
    } on ApiException catch (e) {
      if (e.code == 'INVALID_SHARE_CODE' || e.statusCode == 404) {
        return 'invalid';
      }
      rethrow;
    }
  }

  Future<void> refreshCaregiverDashboard() async {
    if (isDemoMode) return;
    isSyncing = true;
    notifyListeners();
    try {
      final res = await linksApi.listCaregiverPatients(limit: 30);
      final rows = _asList(res['data']).map(_asMap).toList();
      caregiverPatientsList
        ..clear()
        ..addAll(rows);
      linkedPatients
        ..clear()
        ..addAll(rows.map((p) => p['name']?.toString() ?? 'Patient'));

      if (rows.isNotEmpty) {
        final keepCurrent = rows.any((p) => p['id']?.toString() == selectedPatientId);
        final active = keepCurrent
            ? rows.firstWhere((p) => p['id']?.toString() == selectedPatientId)
            : rows.first;
        selectedPatientId = active['id']?.toString();
        selectedPatient = active['name']?.toString() ?? '';
        await loadClinicianPatientDetails(selectedPatientId!, isDoctor: false);
      } else {
        await Future.wait([
          _safeLoad(loadAlerts),
          _safeLoad(loadNotifications),
        ]);
      }
    } finally {
      isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> refreshDoctorDashboard({String? search}) async {
    if (isDemoMode) return;
    isSyncing = true;
    notifyListeners();
    try {
      final res = await doctorApi.listPatients(search: search, limit: 30);
      final rows = _asList(res['data']).map(_asMap).toList();
      doctorPatientsList
        ..clear()
        ..addAll(rows);
      linkedPatients
        ..clear()
        ..addAll(rows.map((p) => p['name']?.toString() ?? 'Patient'));

      if (rows.isNotEmpty) {
        final keepCurrent = rows.any((p) => p['id']?.toString() == selectedPatientId);
        final active = keepCurrent
            ? rows.firstWhere((p) => p['id']?.toString() == selectedPatientId)
            : rows.first;
        selectedPatientId = active['id']?.toString();
        selectedPatient = active['name']?.toString() ?? '';
        await loadClinicianPatientDetails(selectedPatientId!, isDoctor: true);
      } else {
        await Future.wait([
          _safeLoad(loadAlerts),
          _safeLoad(loadNotifications),
        ]);
      }
    } finally {
      isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> loadClinicianPatientDetails(
    String patientId, {
    required bool isDoctor,
  }) async {
    if (isDemoMode) return;
    selectedPatientId = patientId;
    deniedClinicianSections.clear();

    final sourceList = isDoctor ? doctorPatientsList : caregiverPatientsList;
    final match = sourceList.where((p) => p['id']?.toString() == patientId);
    if (match.isNotEmpty) {
      final p = match.first;
      selectedPatient = p['name']?.toString() ?? selectedPatient;
      final conds = _asList(p['conditions'])
          .map((e) => ApiMappers.conditionToUi(e.toString()))
          .toList();
      conditions
        ..clear()
        ..addAll(conds);
      if (p['age'] != null) {
        age = '${p['age']}';
      }
      if (p['permissions'] is Map) {
        patientPermissions.addAll(
          ApiMappers.permissionsToUi(_asMap(p['permissions'])),
        );
      }
    }

    Future<void> fetchGuarded(String sectionKey, Future<void> Function() fn) async {
      try {
        await fn();
      } on ApiException catch (e) {
        if (e.isConsentDenied) {
          deniedClinicianSections.add(sectionKey);
        }
      } catch (_) {}
    }

    await Future.wait([
      fetchGuarded('plan', () => loadFollowUpPlan(patientId)),
      fetchGuarded('vitals', () => loadVitals(patientId: patientId)),
      fetchGuarded('medications', () => loadMedications(patientId: patientId)),
      fetchGuarded('alerts', () => loadAlerts(patientId: patientId)),
      fetchGuarded('symptoms', () => loadSymptoms(patientId: patientId)),
      fetchGuarded('reports', () => loadReportsApi(patientId: patientId)),
      _safeLoad(loadNotifications),
    ]);
    notifyListeners();
  }

  Future<void> loadFollowUpPlan(String patientId) async {
    if (isDemoMode) return;
    final plan = await doctorApi.getPatientPlan(patientId);
    final t = _asMap(plan['thresholds']);
    glucoseAlertThreshold =
        ApiMappers.toInt(t['glucose_high']) ?? glucoseAlertThreshold;
    glucoseCriticalLow =
        ApiMappers.toInt(t['glucose_critical_low']) ?? glucoseCriticalLow;
    glucoseLowThreshold =
        ApiMappers.toInt(t['glucose_low']) ?? glucoseLowThreshold;
    tirHigh = ApiMappers.toInt(t['tir_high']) ?? tirHigh;
    bpSystolicHigh = ApiMappers.toInt(t['bp_systolic_high']) ?? bpSystolicHigh;
    bpDiastolicHigh =
        ApiMappers.toInt(t['bp_diastolic_high']) ?? bpDiastolicHigh;
    bpSystolicLow = ApiMappers.toInt(t['bp_systolic_low']) ?? bpSystolicLow;
    bpDiastolicLow = ApiMappers.toInt(t['bp_diastolic_low']) ?? bpDiastolicLow;
    spo2CriticalLow =
        ApiMappers.toInt(t['spo2_critical_low']) ?? spo2CriticalLow;
    pefYellowPercent =
        ApiMappers.toInt(t['pef_yellow_percent']) ?? pefYellowPercent;
    pefRedPercent = ApiMappers.toInt(t['pef_red_percent']) ?? pefRedPercent;
    hfWeightGain24hKg =
        ApiMappers.toDouble(t['hf_weight_gain_24h_kg']) ?? hfWeightGain24hKg;
    hfWeightGain7dKg =
        ApiMappers.toDouble(t['hf_weight_gain_7d_kg']) ?? hfWeightGain7dKg;

    dailyCheckInRequired = plan['checkin_required'] == true;
    notifyCaregiverOnAlert = plan['notify_caregiver'] == true;
    fluidLimitLiters = ApiMappers.toDouble(plan['fluid_limit_liters']);
    doctorName = plan['doctor_name']?.toString() ?? doctorName;
    doctorPlanNotes = plan['plan_notes']?.toString() ?? '';
    lastPlanUpdateTime = plan['updated_at'] != null
        ? ApiMappers.formatTimestamp(plan['updated_at']?.toString())
        : lastPlanUpdateTime;

    followUps
      ..clear()
      ..addAll(_asList(plan['follow_up_tasks']).map((e) => e.toString()));
    notifyListeners();
  }

  Future<void> updateDoctorPlanApi({
    required String patientId,
    required int highThreshold,
    required int lowThreshold,
    required bool checkInRequired,
    required bool notifyCaregiver,
    required String planNotes,
    List<String>? tasks,
  }) async {
    if (isDemoMode) {
      updateDoctorPlan(
        highThreshold: highThreshold,
        lowThreshold: lowThreshold,
        checkInRequired: checkInRequired,
        notifyCaregiver: notifyCaregiver,
        planNotes: planNotes,
      );
      return;
    }

    await doctorApi.updatePatientPlan(
      patientId: patientId,
      thresholds: {
        'glucose_high': highThreshold,
        'glucose_low': lowThreshold,
      },
      checkinRequired: checkInRequired,
      notifyCaregiver: notifyCaregiver,
      planNotes: planNotes,
      followUpTasks: tasks ?? List<String>.from(followUps),
    );
    await loadFollowUpPlan(patientId);
  }

  Future<void> doctorAddMedicationApi({
    required String patientId,
    required String medName,
    required String dose,
    String form = 'pill',
    String repeatRule = 'daily',
    List<String> times = const ['08:00'],
  }) async {
    if (isDemoMode) {
      medications.add({
        'name': medName,
        'dose': dose,
        'time': times.isNotEmpty
            ? ApiMappers.format24HourForDisplay(times.first)
            : '08:00 AM',
        'taken': 'false',
      });
      notifyListeners();
      return;
    }

    await doctorApi.createPatientMedication(
      patientId: patientId,
      name: medName,
      dose: dose,
      form: form,
      repeatRule: repeatRule,
      timesJson: times,
    );
    await loadMedications(patientId: patientId);
  }

  Future<void> doctorUpdateMedicationApi({
    required String patientId,
    required String medicationId,
    String? name,
    String? dose,
    String? form,
    String? repeatRule,
    List<String>? times,
    bool? reminderEnabled,
    bool? isActive,
  }) async {
    if (isDemoMode) return;
    await doctorApi.updatePatientMedication(
      patientId: patientId,
      medicationId: medicationId,
      name: name,
      dose: dose,
      form: form,
      repeatRule: repeatRule,
      timesJson: times,
      reminderEnabled: reminderEnabled,
      isActive: isActive,
    );
    await loadMedications(patientId: patientId);
  }

  Future<void> enterDemoMode(String demoRole) async {
    await apiClient.tokenStorage.clearTokens();
    isDemoMode = true;
    isLoggedIn = true;
    role = demoRole;
    if (conditions.isEmpty) {
      conditions.add('Diabetes');
    }
    if (glucoseReadings.isEmpty) {
      glucoseReadings.addAll([
        {
          'value': '104',
          'tag': 'Fasting',
          'time': 'Today, 08:30 AM',
          'note': 'Feeling good before breakfast',
          'status': 'Optimal',
        },
        {
          'value': '118',
          'tag': 'After meal',
          'time': 'Yesterday, 02:15 PM',
          'note': '',
          'status': 'In target',
        },
      ]);
    }
    if (bpReadings.isEmpty) {
      bpReadings.add({
        'systolic': '122',
        'diastolic': '78',
        'time': 'Today, 09:00 AM',
        'note': '',
        'status': 'In target',
      });
    }
    if (weightReadings.isEmpty) {
      weight = '76';
      weightReadings.add({
        'value': '76',
        'time': 'Today, 07:45 AM',
        'note': '',
        'status': 'Stable',
      });
    }
    if (medications.isEmpty) {
      medications.addAll([
        {'name': 'Metformin', 'dose': '500 mg', 'time': '08:00 AM', 'taken': 'true'},
        {'name': 'Lisinopril', 'dose': '10 mg', 'time': '09:00 PM', 'taken': 'false'},
      ]);
    }
    if (linkedPatients.isEmpty) {
      linkedPatients.addAll(['Ahmed', 'Sarah Ahmed', 'Omar Hassan']);
      selectedPatient = 'Ahmed';
    }
    if (alerts.isEmpty) {
      alerts.addAll([
        {
          'title': 'Critical: High reading',
          'detail': 'Glucose 320 mg/dL at 2:30 PM',
          'time': '2:30 PM',
          'severity': 'Critical',
        },
        {
          'title': 'Medication missed',
          'detail': 'Metformin 8:00 AM',
          'time': '8:00 AM',
          'severity': 'Reminder',
        },
      ]);
    }
    notifyListeners();
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }

  List<dynamic> _asList(dynamic value) => value is List ? value : const [];
}
