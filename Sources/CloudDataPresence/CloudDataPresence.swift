import Foundation

public struct CloudDataPresenceReference: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public var updatedAt: Date
    public var recordCount: Int

    public init(
        schemaVersion: Int = Self.currentSchemaVersion,
        updatedAt: Date = Date(),
        recordCount: Int
    ) {
        self.schemaVersion = schemaVersion
        self.updatedAt = updatedAt
        self.recordCount = recordCount
    }

    public var indicatesExistingData: Bool {
        schemaVersion == Self.currentSchemaVersion && recordCount > 0
    }
}

public struct CloudDataPresenceSnapshot: Equatable, Sendable {
    public var key: String
    public var reference: CloudDataPresenceReference

    public init(key: String, reference: CloudDataPresenceReference) {
        self.key = key
        self.reference = reference
    }
}

public struct CloudDataPresenceSummary: Equatable, Sendable {
    public var snapshots: [CloudDataPresenceSnapshot]

    public init(snapshots: [CloudDataPresenceSnapshot]) {
        self.snapshots = snapshots
    }

    public var totalRecordCount: Int {
        snapshots.reduce(0) { $0 + $1.reference.recordCount }
    }

    public var updatedAt: Date? {
        snapshots.map(\.reference.updatedAt).max()
    }

    public var indicatesExistingData: Bool {
        snapshots.contains { $0.reference.indicatesExistingData }
    }
}

public protocol CloudDataPresenceKeyValueStore: AnyObject {
    @discardableResult
    func synchronize() -> Bool
    func data(forKey defaultName: String) -> Data?
    func set(_ value: Any?, forKey defaultName: String)
}

extension NSUbiquitousKeyValueStore: CloudDataPresenceKeyValueStore {}

public enum CloudDataPresenceStore {
    @discardableResult
    public static func publish(
        recordCount: Int,
        forKey key: String,
        updatedAt: Date = Date(),
        keyValueStore: CloudDataPresenceKeyValueStore = NSUbiquitousKeyValueStore.default
    ) -> CloudDataPresenceReference? {
        guard recordCount > 0 else { return nil }

        let reference = CloudDataPresenceReference(
            updatedAt: updatedAt,
            recordCount: recordCount
        )
        guard let data = try? JSONEncoder().encode(reference) else {
            return nil
        }

        keyValueStore.set(data, forKey: key)
        keyValueStore.synchronize()
        return reference
    }

    @discardableResult
    public static func publish(
        recordCountsByKey: [String: Int],
        updatedAt: Date = Date(),
        keyValueStore: CloudDataPresenceKeyValueStore = NSUbiquitousKeyValueStore.default
    ) -> CloudDataPresenceSummary? {
        let snapshots = recordCountsByKey.compactMap { key, count -> CloudDataPresenceSnapshot? in
            guard let reference = publish(
                recordCount: count,
                forKey: key,
                updatedAt: updatedAt,
                keyValueStore: keyValueStore
            ) else {
                return nil
            }
            return CloudDataPresenceSnapshot(key: key, reference: reference)
        }
        return snapshots.isEmpty ? nil : CloudDataPresenceSummary(snapshots: snapshots)
    }

    public static func loadReference(
        forKey key: String,
        keyValueStore: CloudDataPresenceKeyValueStore = NSUbiquitousKeyValueStore.default
    ) -> CloudDataPresenceReference? {
        keyValueStore.synchronize()

        guard let data = keyValueStore.data(forKey: key),
              let reference = try? JSONDecoder().decode(CloudDataPresenceReference.self, from: data),
              reference.indicatesExistingData else {
            return nil
        }

        return reference
    }

    public static func loadReferences(
        forKeys keys: [String],
        keyValueStore: CloudDataPresenceKeyValueStore = NSUbiquitousKeyValueStore.default
    ) -> [CloudDataPresenceSnapshot] {
        keys.compactMap { key in
            guard let reference = loadReference(
                forKey: key,
                keyValueStore: keyValueStore
            ) else {
                return nil
            }
            return CloudDataPresenceSnapshot(key: key, reference: reference)
        }
    }

    public static func loadSummary(
        forKeys keys: [String],
        keyValueStore: CloudDataPresenceKeyValueStore = NSUbiquitousKeyValueStore.default
    ) -> CloudDataPresenceSummary? {
        let snapshots = loadReferences(forKeys: keys, keyValueStore: keyValueStore)
        return snapshots.isEmpty ? nil : CloudDataPresenceSummary(snapshots: snapshots)
    }
}
