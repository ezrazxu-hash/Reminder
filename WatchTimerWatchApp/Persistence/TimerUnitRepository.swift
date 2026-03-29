import Foundation

@MainActor
protocol TimerUnitRepository: AnyObject {
    func fetchAll() -> [TimerUnit]
    func fetchEnabled() -> [TimerUnit]
    func save(_ timerUnit: TimerUnit) throws
    func replaceAll(with timerUnits: [TimerUnit]) throws
    func delete(id: UUID) throws
    func toggle(id: UUID, enabled: Bool) throws
}

enum TimerUnitRepositoryError: Error {
    case limitReached
    case notFound
}

@MainActor
final class InMemoryTimerUnitRepository: TimerUnitRepository {
    private var storage: [TimerUnit]
    private let maxCount: Int

    init(seed: [TimerUnit] = [], maxCount: Int = 12) {
        self.storage = seed
        self.maxCount = maxCount
    }

    func fetchAll() -> [TimerUnit] {
        storage.sorted { $0.updatedAt > $1.updatedAt }
    }

    func fetchEnabled() -> [TimerUnit] {
        fetchAll().filter(\.enabled)
    }

    func save(_ timerUnit: TimerUnit) throws {
        if let index = storage.firstIndex(where: { $0.id == timerUnit.id }) {
            storage[index] = timerUnit
            return
        }

        guard storage.count < maxCount else {
            throw TimerUnitRepositoryError.limitReached
        }

        storage.append(timerUnit)
    }

    func replaceAll(with timerUnits: [TimerUnit]) throws {
        guard timerUnits.count <= maxCount else {
            throw TimerUnitRepositoryError.limitReached
        }

        storage = timerUnits
    }

    func delete(id: UUID) throws {
        guard let index = storage.firstIndex(where: { $0.id == id }) else {
            throw TimerUnitRepositoryError.notFound
        }

        storage.remove(at: index)
    }

    func toggle(id: UUID, enabled: Bool) throws {
        guard let index = storage.firstIndex(where: { $0.id == id }) else {
            throw TimerUnitRepositoryError.notFound
        }

        storage[index].enabled = enabled
        storage[index].updatedAt = Date()
    }
}
