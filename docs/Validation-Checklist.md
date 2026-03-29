# Validation Checklist

## P0 Must validate

- Notification permission request works on Apple Watch
- A single future local notification triggers on time
- Three alert styles are distinguishable enough in practice
- Scheduler can cancel and rebuild notifications after edits
- Disabled or deleted timer units no longer trigger future reminders
- Occurrence calculation handles:
  - date-range boundaries
  - weekday filtering
  - end-time inclusion
  - fixed-interval stepping

## P1 Strongly recommended

- Notification queue behavior under dense schedules
- Behavior when multiple timer units hit the same minute
- Reminder continuity when app is not opened for over 24 hours
- App-side cleanup of reminder history
- Watch restart / app reinstall behavior

## P2 Future-facing

- Notification identifier stability for future cross-device deduplication
- Repository replacement path from local-only to synced storage
- Data model sufficiency for iPhone + Watch collaboration
