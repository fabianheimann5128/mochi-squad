import CloudKit
import Foundation

/// The way through the user's own iCloud, for when phone and Mac are not in the same network. Frames are stored as
/// records in the private database of the user's iCloud account (which only their own devices can reach), already
/// sealed, and deleted once the other side has read them. There is no server of Mochi Squad in between.
///
/// Both apps need the iCloud entitlement for `containerID`. Without it (a build from source), CloudKit would stop the
/// app, so `available` must be checked first and the link then works in the local network only.
public final class CloudLink: @unchecked Sendable {
    public static let containerID = "iCloud.dev.mochisquad.link"
    static let zoneName = "MochiLink"
    static let recordType = "LinkFrame"

    private let tag: String
    private let side: LinkSide
    private let container: CKContainer
    private let database: CKDatabase
    private let zone = CKRecordZone.ID(zoneName: zoneName, ownerName: CKCurrentUserDefaultName)
    private let queue = DispatchQueue(label: "mochi.link.cloud")
    private var prepared = false
    private var fetching = false
    private var again = false
    /// Where reading the zone's changes left off; kept by the app between launches.
    public var changeToken: Data?
    public var onFrame: ((Data) -> Void)?
    public var onTokenChange: ((Data?) -> Void)?
    /// The last problem, for the app to show ("iCloud is off", "not signed in").
    public var onProblem: ((String?) -> Void)?

    /// True if this build may use iCloud at all. Without the entitlement CloudKit would end the app.
    public static var available: Bool {
        #if os(macOS)
        guard let task = SecTaskCreateFromSelf(nil),
              let value = SecTaskCopyValueForEntitlement(task, "com.apple.developer.icloud-container-identifiers" as CFString, nil) as? [String]
        else { return false }
        return value.contains(containerID)
        #else
        return true
        #endif
    }

    public init(tag: String, side: LinkSide) {
        self.tag = tag
        self.side = side
        container = CKContainer(identifier: Self.containerID)
        database = container.privateCloudDatabase
    }

    /// Makes sure the zone and the subscription that wakes the other device exist.
    public func prepare() async throws {
        if queue.sync(execute: { prepared }) { return }
        let status = try await container.accountStatus()
        guard status == .available else {
            onProblem?("iCloud")
            throw CKError(.notAuthenticated)
        }
        let zones = try await database.modifyRecordZones(saving: [CKRecordZone(zoneID: zone)], deleting: [])
        _ = try zones.saveResults[zone]?.get()
        let subscription = CKRecordZoneSubscription(zoneID: zone, subscriptionID: "mochi-link-" + side.rawValue)
        let info = CKSubscription.NotificationInfo()
        info.shouldSendContentAvailable = true
        subscription.notificationInfo = info
        let subscriptions = try await database.modifySubscriptions(saving: [subscription], deleting: [])
        _ = try subscriptions.saveResults[subscription.subscriptionID]?.get()
        queue.sync { prepared = true }
        onProblem?(nil)
    }

    /// Stores a sealed frame for the other side.
    public func send(_ data: Data) async throws {
        try await prepare()
        let record = CKRecord(recordType: Self.recordType, recordID: CKRecord.ID(recordName: UUID().uuidString, zoneID: zone))
        record["tag"] = tag
        record["to"] = side.other.rawValue
        record["payload"] = data
        let write = try await database.modifyRecords(saving: [record], deleting: [])
        _ = try write.saveResults[record.recordID]?.get()
    }

    /// Reads what is new in the zone: frames for this side are handed on and deleted, everything else is left.
    /// Called on a push from iCloud, when the app becomes active, and now and then as a fallback.
    public func fetch() async {
        let start: Bool = queue.sync {
            if fetching { again = true; return false }
            fetching = true; return true
        }
        guard start else { return }
        var resetToken = false
        repeat {
            do {
                try await prepare()
                try await readChanges()
                onProblem?(nil)
            } catch let error as CKError where error.code == .changeTokenExpired && !resetToken {
                changeToken = nil
                onTokenChange?(nil)
                resetToken = true
                continue
            } catch {
                onProblem?(error.localizedDescription)
            }
            let finished = queue.sync {
                if again { again = false; return false }
                fetching = false
                return true
            }
            if finished { return }
        } while true
    }

    private func readChanges() async throws {
        var token = changeToken.flatMap { try? NSKeyedUnarchiver.unarchivedObject(ofClass: CKServerChangeToken.self, from: $0) }
        var more = true
        while more {
            let changes = try await database.recordZoneChanges(inZoneWith: zone, since: token)
            var done = [CKRecord.ID]()
            for (id, result) in changes.modificationResultsByID {
                let modification = try result.get()
                let record = modification.record
                guard record["tag"] as? String == tag, record["to"] as? String == side.rawValue,
                      let payload = record["payload"] as? Data else { continue }
                onFrame?(payload)
                done.append(id)
            }
            try await remove(done)
            token = changes.changeToken
            more = changes.moreComing
            let archived = try? NSKeyedArchiver.archivedData(withRootObject: changes.changeToken, requiringSecureCoding: true)
            changeToken = archived
            onTokenChange?(archived)
        }
    }

    /// Removes everything of this pairing from iCloud, when the pairing ends.
    public func clear() async {
        do {
            try await prepare()
            var token: CKServerChangeToken?
            while true {
                let changes = try await database.recordZoneChanges(inZoneWith: zone, since: token)
                let mine = try changes.modificationResultsByID.compactMap { id, result -> CKRecord.ID? in
                    try result.get().record["tag"] as? String == tag ? id : nil
                }
                try await remove(mine)
                guard changes.moreComing else { return }
                token = changes.changeToken
            }
        } catch { onProblem?(error.localizedDescription) }
    }

    private func remove(_ ids: [CKRecord.ID]) async throws {
        for offset in stride(from: 0, to: ids.count, by: 200) {
            let batch = Array(ids[offset..<min(offset + 200, ids.count)])
            let result = try await database.modifyRecords(saving: [], deleting: batch, atomically: false)
            for deletion in result.deleteResults.values {
                do { try deletion.get() } catch let error as CKError where error.code == .unknownItem { continue }
            }
        }
    }
}
