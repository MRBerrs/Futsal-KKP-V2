# Black-box Test Plan

The Flutter widget tests exercise visible behavior through screens and fake API repositories. They do not modify a production database.

## Automated checks

Run from `flutter_app` with the Flutter SDK:

```powershell
flutter analyze
flutter test --reporter expanded
```

Covered cases:

| Area | Scenario | Expected result |
| --- | --- | --- |
| Booking | Schedule list is empty | An empty-schedule message and reload action appear. |
| Booking | All slots are occupied | The customer sees that no slot is available. |
| Booking | Slot becomes occupied between load and submit | Booking is rejected, schedule refreshes, and the stale selection is cleared. |
| My bookings | Admin rejects a payment | Rejected status and admin note appear; customer can retry payment. |
| My bookings | Status changes while the screen is open | The list refreshes and shows the latest payment result. |
| Notifications | Connection handshake fails | A connection message and retry action appear. |
| Notifications | Retry succeeds | The empty state or returned notifications appear. |
| Settings | 24-hour mode is saved | `jam_buka` and `jam_tutup` are sent as `null`. |
| Feedback | Required fields are empty | Submission is blocked with validation feedback. |
| Feedback | Valid feedback is submitted | A success confirmation appears. |
| PDF | Receipt, booking invoice, and four reports are generated | Each output starts with a valid PDF signature. |
| API connection | TLS handshake failure | The app presents a connection failure and can retry safe GET requests. |

## Manual end-to-end checks before release

Use a staging database and a test customer/admin account:

1. Book an available slot; verify the booking is created once and the chosen slot immediately becomes unavailable.
2. Submit a payment proof; verify the customer sees `Menunggu verifikasi` and the admin sees the same transaction as pending.
3. Reject the proof with an admin note; refresh customer bookings and verify `Ditolak`, the note, and retry action appear.
4. Approve a proof; verify paid totals, booking payment status, and notifications agree on both accounts.
5. Open the proof as admin (image and PDF if enabled), then verify print actions create the corresponding receipt/invoice/report.
6. Check each generated document for the business heading/address, filtered date range where applicable, Jakarta print date, Admin role, and Siska signature.
7. Test a slot conflict by submitting the same field/time from two sessions; only one booking should succeed.
8. Test login with both username and email, then verify registration rejects duplicate usernames/emails without leaving an orphan member.
9. Load notifications on customer and admin accounts; verify booking/payment events belong only to the correct user or role.

Manual end-to-end checks require a running API and staging database; widget tests alone do not prove server/database behavior.

## Latest local run

Executed on 1 December 2026:

- `flutter analyze`: passed, no issues.
- `flutter test --no-pub --reporter expanded`: passed, 24 tests.
- PHP syntax check: passed, 58 files.
- Android release APK build: passed using the Windows short path for the Flutter SDK; output was 58.1 MB.

The initial settings test run hung because the test did not mock `SharedPreferences`; the fixture now initializes the mock before rendering the settings screen. Live API/database scenarios above still need staging verification.
