import Foundation
import SwiftData

/// Central SwiftData container factory and main-actor repository for `BrewRecord` persistence.
@MainActor
public final class BrewHistoryStore {
    public let modelContext: ModelContext

    public init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    /// Builds the SwiftData `ModelContainer` for Acaia Pearl Brew.
    /// Set `inMemory: true` for unit tests or SwiftUI previews.
    public static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([BrewRecord.self])
        let configuration = ModelConfiguration(
            "AcaiaPearlBrewHistory",
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    /// Inserts a completed brew draft into SwiftData and persists it immediately.
    @discardableResult
    public func recordBrew(from draft: CompletedBrewDraft) -> BrewRecord {
        let record = BrewRecord(draft: draft)
        modelContext.insert(record)
        saveChanges()
        return record
    }

    /// Inserts a manually created brew record into SwiftData and persists it immediately.
    @discardableResult
    public func insert(_ record: BrewRecord) -> BrewRecord {
        modelContext.insert(record)
        saveChanges()
        return record
    }

    /// Removes a brew record from SwiftData and persists immediately.
    public func delete(_ record: BrewRecord) {
        modelContext.delete(record)
        saveChanges()
    }

    /// Persists pending changes on the underlying `ModelContext`.
    public func saveChanges() {
        if modelContext.hasChanges {
            try? modelContext.save()
        }
    }

    /// Fetches all saved brew records ordered newest-first.
    public func fetchAll() -> [BrewRecord] {
        let descriptor = FetchDescriptor<BrewRecord>(
            sortBy: [SortDescriptor(\.brewedAt, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }
}
