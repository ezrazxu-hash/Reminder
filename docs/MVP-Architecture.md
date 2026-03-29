# WatchTimer MVP Architecture

## Goals

- Ship a pure Apple Watch MVP first
- Preserve the domain model and scheduling logic for future iPhone + Watch collaboration
- Keep reminder rules simple and deterministic

## Product constraints

- No cross-day daily window
- No complex custom rules
- Timer unit cap: 12
- Cap should be shown in small helper text in-app
- Future notification scheduling uses a 24-hour rolling window

## Architecture layers

### UI layer

- `TimerUnitListView`
- `TimerUnitDetailView`
- `TimerUnitEditorView`
- `ReminderHistoryView`

### View model layer

- `TimerUnitListViewModel`
- `TimerUnitEditorViewModel`

### Domain layer

- `TimerUnit`
- `ReminderOccurrence`
- `AlertStyle`
- `OccurrenceCalculator`

### Service layer

- `NotificationScheduling`
- `WatchNotificationScheduler`
- `ReminderHistoryStore`

### Persistence layer

- `TimerUnitRepository`
- in-memory repository for MVP scaffolding
- later replaceable with SwiftData-backed repository

## Key design choices

### 1. Time representation

Daily times are stored as minute offsets in the day. This keeps scheduling logic predictable and easy to test.

### 2. Scheduler ownership

The current MVP assumes `watchLocalOnly`. The abstraction already leaves room for a future `phonePrimaryWatchAssist` mode.

### 3. Notification window

The scheduler should only keep upcoming notifications for the next 24 hours. This limits queue growth and makes rescheduling tractable.

### 4. Future iPhone transition

The following modules should survive the migration almost unchanged:

- `TimerUnit`
- `ReminderOccurrence`
- `OccurrenceCalculator`

The following modules are expected to evolve:

- `TimerUnitRepository`
- `WatchNotificationScheduler`
- sync metadata and conflict handling

## Overall architecture

```mermaid
flowchart TB
    UI["Watch UI"] --> VM["View Models"]
    VM --> Repo["TimerUnitRepository"]
    VM --> Scheduler["NotificationScheduling"]
    VM --> History["ReminderHistoryStore"]
    Scheduler --> Calc["OccurrenceCalculator"]
    Scheduler --> Center["UNUserNotificationCenter"]
    Repo --> Store["SwiftData / Local Store"]
    History --> Store
    FuturePhone["Future iPhone App"] -. sync .-> Sync["SyncService (future)"]
    Sync -. shared models .-> Repo
    Sync -. scheduling handoff .-> Scheduler
```
