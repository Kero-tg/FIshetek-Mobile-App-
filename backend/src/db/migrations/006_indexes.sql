CREATE UNIQUE INDEX uq_link_requests_pending
  ON link_requests (patient_id, requester_id)
  WHERE status = 'pending';

CREATE UNIQUE INDEX uq_patient_links_active
  ON patient_links (patient_id, linked_user_id)
  WHERE revoked_at IS NULL;

CREATE UNIQUE INDEX uq_vital_readings_device_time
  ON vital_readings (device_id, recorded_at)
  WHERE device_id IS NOT NULL;

CREATE INDEX idx_patient_links_linked_user
  ON patient_links (linked_user_id)
  WHERE revoked_at IS NULL;

CREATE INDEX idx_vital_readings_patient_type_time
  ON vital_readings (patient_id, vital_type, recorded_at DESC);

CREATE INDEX idx_vital_readings_patient_time
  ON vital_readings (patient_id, recorded_at DESC);

CREATE INDEX idx_med_logs_cron_due
  ON medication_logs (status, scheduled_at)
  WHERE status = 'scheduled';

CREATE INDEX idx_med_logs_patient_time
  ON medication_logs (patient_id, scheduled_at DESC);

CREATE INDEX idx_alerts_patient_severity_time
  ON alerts (patient_id, severity, created_at DESC);

CREATE INDEX idx_alerts_reading_id
  ON alerts (reading_id)
  WHERE reading_id IS NOT NULL;

CREATE INDEX idx_alerts_unack_critical
  ON alerts (patient_id)
  WHERE severity = 'Critical' AND patient_acknowledged_at IS NULL;

CREATE INDEX idx_notifications_user_unread
  ON notifications (user_id, is_read, created_at DESC);

CREATE INDEX idx_plan_change_log_patient
  ON plan_change_log (patient_id, created_at DESC);

CREATE INDEX idx_ai_messages_patient_time
  ON ai_messages (patient_id, created_at DESC);

CREATE INDEX idx_report_exports_expires
  ON report_exports (expires_at);
