# Operations Runbook — Sakshi Vani

No live cloud resources are modified from this repository automatically. Run the commands below directly in your own authenticated terminal when ready.

## 1. Firestore Security Rules Deployment
```bash
firebase deploy --only firestore:rules
```
Source of truth: `firestore.rules` (mirrored in `firebase/firestore.rules`, wired by `firebase.json`).

## 2. Daily Automated Firestore Backups & Restore Drill
Create a dedicated backup bucket in a separate region/project (or enable Firestore Managed Scheduled Backups in Google Cloud Console):

```bash
# Daily export (configure via Cloud Scheduler or gcloud firestore backups schedules)
gcloud firestore backups schedules create \
  --database='(default)' \
  --recurrence=daily \
  --retention=14d
```

**Restore drill (always into a separate test database, never overwrite `(default)`):**
```bash
gcloud firestore databases restore \
  --source-backup=projects/<PROJECT_ID>/locations/<LOC>/backups/<BACKUP_ID> \
  --destination-database=restore-drill-$(date +%Y%m%d)
```
Verify document counts match expected `users/{uid}/{reflections,favorites,progress_prayers}`, then delete the temporary `restore-drill-*` database.

## 3. Cloudflare Email OTP Worker — Deploy, Health Check & Rollback
```bash
cd cloudflare/email-otp-worker
npm run typecheck
npm test
npm run deploy
```

**Post-deploy health check:**
```bash
curl -fsS https://sakshivani-email-otp.neelimaguria42.workers.dev/health
```
Expected HTTP `200`: `{"ok":true,"service":"sakshivani-email-otp"}` with an `X-Request-Id` response header.

**Instant rollback if health check fails:**
```bash
npx wrangler rollback
```

## 4. External Uptime Monitoring
Configure an external monitor (e.g., UptimeRobot, Better Stack, or Cloudflare Health Checks) to poll:
- `GET https://sakshivani-email-otp.neelimaguria42.workers.dev/health` every **1 minute**
- Alert after **2 consecutive failures**.
