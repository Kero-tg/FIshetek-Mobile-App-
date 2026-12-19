# AGENTS.md — FiS7etk Backend AI Engineering Instructions

> **Note:** Canonical engineering docs live in `../docs/backend/` (relative to `backend/`). Read this file plus the relevant doc sections before writing any code.

For the full rulebook, see [`../docs/backend/AGENTS.md`](../docs/backend/AGENTS.md). Key invariants enforced everywhere:

1. **Language & Stack:** Plain JavaScript (ESM `"type": "module"`) + Express.js + PostgreSQL (`pg`) + Zod + Vitest/Supertest. **No TypeScript.**
2. **5-Layer Module Pattern:** Every module in `src/modules/<module>/` separates `<module>.routes.js` -> `<module>.validator.js` -> `<module>.controller.js` -> `<module>.service.js` -> `<module>.repository.js` (ALL parameterized `$1, $2` SQL queries live exclusively in `*.repository.js`).
3. **ConsentGuard (`Rule 1`):** Every Caregiver/Doctor access requires an active `patient_links` row (`revoked_at IS NULL`) and `"Allowed"` permission (`"Ask first"` = `403 Forbidden`).
4. **Write Boundaries & BOLA (`Rule 2`):** Caregivers never write patient data (`403`). Doctors write ONLY `PUT /patients/:id/plan` and `POST/PUT /patients/:id/medications*` (`403` elsewhere). All resource queries by ID enforce ownership (`AND patient_id = $patientId`).
5. **Doctor Audit & Notifications (`Rule 3`):** Every Doctor edit runs inside `withTransaction`, logs before/after diff to `plan_change_log`, regenerates only future `scheduled` logs on med edits, and notifies Patient + all linked Caregivers.
6. **Server-Side Thresholds (`Rule 4`):** Resolve `follow_up_plans` with `NULL` fallback via `src/config/clinicalDefaults.js`.
7. **Alert Dismiss (`Rule 5`):** `POST /alerts/:id/dismiss` sets `patient_acknowledged_at = NOW()` and **never deletes**.
8. **Doctor License (`Rule 6`):** `license_number` is required (`422`).
9. **AI Safety (`Rule 7`):** `POST /ai/chat` is Patient-only, non-diagnostic, and always returns `disclaimer`.
10. **Concurrency & Envelopes (`Rules 8–9`):** `FOR UPDATE` on rewards redemption; `ON CONFLICT (device_id, recorded_at)` on BLE sync; unified `{ error: { code, message, details } }` and `{ data, meta }`.
