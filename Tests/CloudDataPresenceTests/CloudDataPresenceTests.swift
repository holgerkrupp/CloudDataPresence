import XCTest
@testable import CloudDataPresence

final class CloudDataPresenceTests: XCTestCase {
    func testPublishAndLoadSingleReference() {
        let store = MemoryKeyValueStore()
        let date = Date(timeIntervalSince1970: 42)

        let published = CloudDataPresenceStore.publish(
            recordCount: 12,
            forKey: "database.main",
            updatedAt: date,
            keyValueStore: store
        )
        let loaded = CloudDataPresenceStore.loadReference(
            forKey: "database.main",
            keyValueStore: store
        )

        XCTAssertEqual(published, loaded)
        XCTAssertEqual(loaded?.recordCount, 12)
        XCTAssertEqual(loaded?.updatedAt, date)
        XCTAssertEqual(store.synchronizeCallCount, 2)
    }

    func testZeroRecordCountsAreNotPublished() {
        let store = MemoryKeyValueStore()

        let published = CloudDataPresenceStore.publish(
            recordCount: 0,
            forKey: "database.empty",
            keyValueStore: store
        )

        XCTAssertNil(published)
        XCTAssertNil(store.data(forKey: "database.empty"))
    }

    func testInvalidOrEmptyReferencesDoNotIndicateExistingData() throws {
        let store = MemoryKeyValueStore()
        let emptyReference = CloudDataPresenceReference(recordCount: 0)
        let oldReference = CloudDataPresenceReference(schemaVersion: 0, recordCount: 10)

        store.set(try JSONEncoder().encode(emptyReference), forKey: "empty")
        store.set(try JSONEncoder().encode(oldReference), forKey: "old")
        store.set(Data("not json".utf8), forKey: "broken")

        XCTAssertNil(CloudDataPresenceStore.loadReference(forKey: "empty", keyValueStore: store))
        XCTAssertNil(CloudDataPresenceStore.loadReference(forKey: "old", keyValueStore: store))
        XCTAssertNil(CloudDataPresenceStore.loadReference(forKey: "broken", keyValueStore: store))
    }

    func testMultipleKeysBuildSummaryFromPositiveCounts() {
        let store = MemoryKeyValueStore()
        let date = Date(timeIntervalSince1970: 100)

        let published = CloudDataPresenceStore.publish(
            recordCountsByKey: [
                "database.subscriptions": 3,
                "database.playback": 7,
                "database.empty": 0
            ],
            updatedAt: date,
            keyValueStore: store
        )
        let loaded = CloudDataPresenceStore.loadSummary(
            forKeys: [
                "database.subscriptions",
                "database.playback",
                "database.empty"
            ],
            keyValueStore: store
        )

        XCTAssertEqual(published?.totalRecordCount, 10)
        XCTAssertEqual(loaded?.totalRecordCount, 10)
        XCTAssertEqual(loaded?.updatedAt, date)
        XCTAssertEqual(loaded?.snapshots.map(\.key).sorted(), [
            "database.playback",
            "database.subscriptions"
        ])
    }
}

private final class MemoryKeyValueStore: CloudDataPresenceKeyValueStore {
    private var values: [String: Data] = [:]
    private(set) var synchronizeCallCount = 0

    func synchronize() -> Bool {
        synchronizeCallCount += 1
        return true
    }

    func data(forKey defaultName: String) -> Data? {
        values[defaultName]
    }

    func set(_ value: Any?, forKey defaultName: String) {
        values[defaultName] = value as? Data
    }
}
