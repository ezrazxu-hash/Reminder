import Combine
import Foundation
import SwiftData

@MainActor
final class ReminderHistoryStore: ObservableObject {
    @Published private(set) var items: [ReminderOccurrence] = []
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
        reload()
    }

    func record(_ occurrence: ReminderOccurrence) {
        let occurrenceID = occurrence.id
        let descriptor = FetchDescriptor<ReminderHistoryRecord>(
            predicate: #Predicate { $0.id == occurrenceID }
        )

        if let existing = try? context.fetch(descriptor).first {
            existing.apply(occurrence)
        } else {
            context.insert(ReminderHistoryRecord(occurrence: occurrence))
        }

        try? context.save()
        reload()
    }

    func cleanup(expiredBefore cutoff: Date) {
        let descriptor = FetchDescriptor<ReminderHistoryRecord>()
        let records = (try? context.fetch(descriptor)) ?? []

        for record in records where record.scheduledTime < cutoff && record.statusRawValue != ReminderOccurrence.Status.cleaned.rawValue {
            record.statusRawValue = ReminderOccurrence.Status.cleaned.rawValue
        }

        try? context.save()
        reload()
    }

    func removeScheduled(after cutoff: Date) {
        let descriptor = FetchDescriptor<ReminderHistoryRecord>()
        let records = (try? context.fetch(descriptor)) ?? []

        for record in records where record.statusRawValue == ReminderOccurrence.Status.scheduled.rawValue {
            context.delete(record)
        }

        try? context.save()
        reload()
    }

    private func reload() {
        let descriptor = FetchDescriptor<ReminderHistoryRecord>(
            sortBy: [SortDescriptor(\.scheduledTime, order: .reverse)]
        )
        let records = (try? context.fetch(descriptor)) ?? []
        items = records.map { $0.toOccurrence() }
    }
}
