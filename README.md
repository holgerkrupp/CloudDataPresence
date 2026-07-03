# CloudDataPresence

CloudDataPresence publishes tiny `NSUbiquitousKeyValueStore` markers that say
"this iCloud account has data for this app already." A fresh device can load
those markers before CloudKit/SwiftData has finished importing the real records
and decide whether to show sync progress instead of treating the user as new.

The package does not know about CloudKit containers, SwiftData models, or table
names. Each app counts the local records that matter and passes one count, or
several counts keyed by logical dataset, into `CloudDataPresenceStore`.

```swift
import CloudDataPresence

enum PresenceKeys {
    static let subscriptions = "cloudPresence.subscriptions.v1"
    static let playback = "cloudPresence.playback.v1"
}

CloudDataPresenceStore.publish(
    recordCountsByKey: [
        PresenceKeys.subscriptions: subscriptionCount,
        PresenceKeys.playback: playbackStateCount
    ]
)

let summary = CloudDataPresenceStore.loadSummary(
    forKeys: [
        PresenceKeys.subscriptions,
        PresenceKeys.playback
    ]
)

if let summary, summary.indicatesExistingData {
    // Show CloudKit import/progress UI for this returning iCloud account.
}
```

Only positive counts are published. A missing marker means either the user is
new, iCloud KVS has not delivered the marker yet, or no existing device has
published one.
