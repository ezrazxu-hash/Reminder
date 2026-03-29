import Foundation
import SwiftData

@MainActor
final class SwiftDataTimerUnitRepository: TimerUnitRepository {
    private let context: ModelContext
    private let maxCount: Int

    init(context: ModelContext, maxCount: Int) {
        self.context = context
        self.maxCount = maxCount
    }

    func fetchAll() -> [TimerUnit] {
        let descriptor = FetchDescriptor<TimerUnitRecord>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        let records = (try? context.fetch(descriptor)) ?? []
        return records.map { $0.toTimerUnit() }
    }

    func fetchEnabled() -> [TimerUnit] {
        let descriptor = FetchDescriptor<TimerUnitRecord>(
            predicate: #Predicate { $0.enabled == true },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        let records = (try? context.fetch(descriptor)) ?? []
        return records.map { $0.toTimerUnit() }
    }

    func save(_ timerUnit: TimerUnit) throws {
        let timerUnitID = timerUnit.id
        let descriptor = FetchDescriptor<TimerUnitRecord>(
            predicate: #Predicate { $0.id == timerUnitID }
        )

        if let existing = try context.fetch(descriptor).first {
            existing.apply(timerUnit)
        } else {
            let count = try context.fetchCount(FetchDescriptor<TimerUnitRecord>())
            guard count < maxCount else {
                throw TimerUnitRepositoryError.limitReached
            }
            context.insert(TimerUnitRecord(timerUnit: timerUnit))
        }

        try context.save()
    }

    func delete(id: UUID) throws {
        let targetID = id
        let descriptor = FetchDescriptor<TimerUnitRecord>(
            predicate: #Predicate { $0.id == targetID }
        )
        guard let record = try context.fetch(descriptor).first else {
            throw TimerUnitRepositoryError.notFound
        }

        context.delete(record)
        try context.save()
    }

    func toggle(id: UUID, enabled: Bool) throws {
        let targetID = id
        let descriptor = FetchDescriptor<TimerUnitRecord>(
            predicate: #Predicate { $0.id == targetID }
        )
        guard let record = try context.fetch(descriptor).first else {
            throw TimerUnitRepositoryError.notFound
        }

        record.enabled = enabled
        record.updatedAt = Date()
        try context.save()
    }
}
