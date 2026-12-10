import CloudKit
import Foundation

/// The iCloud way on CloudKit: one custom zone `MochiLink` in the private database of the user's account, records of
/// the type `LinkFrame` with three fields, and on the phone one zone subscription that wakes the app.
///
/// The schema this needs in the CloudKit Console (Development, then deployed to Production):
///   record type `LinkFrame`: `tag` String, `to` String, `payload` Bytes, `alert` Int64 (Queryable). Frames are read
///   by zone changes, never by a query; only `alert` needs its index, for the phone's second subscription, which shows
///   a visible notification when the Mac stores a frame with a new question (`alert` 1). Until `alert` is deployed to
///   Production, the Mac stores such frames without it and the phone keeps only the silent push: nothing breaks.
///   The zone and the subscriptions are created by the apps themselves.
final class CloudKitBackend: CloudBackend, @unchecked Sendable {
    private let container: CKContainer
    private let database: CKDatabase
    private let zone = CKRecordZone.ID(zoneName: CloudLink.zoneName, ownerName: CKCurrentUserDefaultName)

    init(containerID: String = CloudLink.containerID) {
        container = CKContainer(identifier: containerID)
        database = container.privateCloudDatabase
    }

    /// The phone's subscription. The Mac looks every few seconds instead and needs none (a second subscription would
    /// only send the phone a second silent push for every change).
    static func subscriptionID(_ side: LinkSide) -> String { "mochi-link-" + side.rawValue }

    func prepare(side: LinkSide) async throws {
        do {
            guard try await container.accountStatus() == .available else { throw CloudProblem.noAccount }
            let zones = try await database.modifyRecordZones(saving: [CKRecordZone(zoneID: zone)], deleting: [])
            _ = try zones.saveResults[zone]?.get()
            switch side {
            case .phone:
                let subscription = CKRecordZoneSubscription(zoneID: zone, subscriptionID: Self.subscriptionID(.phone))
                let info = CKSubscription.NotificationInfo()
                info.shouldSendContentAvailable = true
                subscription.notificationInfo = info
                let saved = try await database.modifySubscriptions(saving: [subscription], deleting: [])
                _ = try saved.saveResults[subscription.subscriptionID]?.get()
                // A visible notification for a new question, shown by iOS even when the app was swiped away or iOS
                // holds back the silent pushes. Without the `alert` field in the schema this fails: then only the
                // silent push remains, as before.
                if let text = CloudLink.alertText { try? await saveAlertSubscription(text) }
            case .mac:
                // Left behind by earlier test builds of the Mac app; it is fine if there is none.
                _ = try? await database.modifySubscriptions(saving: [], deleting: [Self.subscriptionID(.mac)])
            }
        } catch { throw Self.problem(error) }
    }

    private func saveAlertSubscription(_ text: String) async throws {
        let subscription = CKQuerySubscription(recordType: CloudLink.recordType, predicate: NSPredicate(format: "alert == 1"),
                                               subscriptionID: CloudLink.alertSubscriptionID, options: [.firesOnRecordCreation])
        subscription.zoneID = zone
        let info = CKSubscription.NotificationInfo()
        info.alertBody = text
        info.soundName = "default"
        subscription.notificationInfo = info
        let saved = try await database.modifySubscriptions(saving: [subscription], deleting: [])
        _ = try saved.saveResults[subscription.subscriptionID]?.get()
    }

    func save(_ frame: CloudFrame) async throws {
        do { try await save(frame, alert: frame.alert) } catch let problem as CloudProblem {
            // The schema in Production may not know `alert` yet: the frame itself must still arrive.
            guard frame.alert, case .other = problem else { throw problem }
            try await save(frame, alert: false)
        }
    }

    private func save(_ frame: CloudFrame, alert: Bool) async throws {
        let record = CKRecord(recordType: CloudLink.recordType, recordID: CKRecord.ID(recordName: frame.id, zoneID: zone))
        record["tag"] = frame.tag
        record["to"] = frame.to
        record["payload"] = frame.payload
        if alert { record["alert"] = 1 as Int64 }
        do {
            let write = try await database.modifyRecords(saving: [record], deleting: [])
            _ = try write.saveResults[record.recordID]?.get()
        } catch { throw Self.problem(error) }
    }

    func changes(since token: Data?) async throws -> CloudChanges {
        let since = token.flatMap { try? NSKeyedUnarchiver.unarchivedObject(ofClass: CKServerChangeToken.self, from: $0) }
        do {
            let changes = try await database.recordZoneChanges(inZoneWith: zone, since: since)
            var frames = [CloudFrame]()
            var incomplete = false
            for (id, result) in changes.modificationResultsByID {
                let record: CKRecord
                switch result {
                case .success(let modification): record = modification.record
                case .failure(let error):
                    // Gone meanwhile: nothing to read. Anything else (network, busy) may work next time: the page is
                    // read again then, the others of it are taken now (CloudLink).
                    if (error as? CKError)?.code != .unknownItem { incomplete = true }
                    continue
                }
                // A record of another kind or shape is not one of ours: left alone, also next time.
                guard let tag = record["tag"] as? String, let to = record["to"] as? String,
                      let payload = record["payload"] as? Data else { continue }
                frames.append(CloudFrame(id: id.recordName, tag: tag, to: to, payload: payload, created: record.creationDate))
            }
            let archived = try? NSKeyedArchiver.archivedData(withRootObject: changes.changeToken, requiringSecureCoding: true)
            return CloudChanges(frames: frames, token: archived, more: changes.moreComing, incomplete: incomplete)
        } catch { throw Self.problem(error) }
    }

    func delete(_ ids: [String]) async throws {
        for offset in stride(from: 0, to: ids.count, by: 200) {
            let batch = ids[offset..<min(offset + 200, ids.count)].map { CKRecord.ID(recordName: $0, zoneID: zone) }
            do {
                let result = try await database.modifyRecords(saving: [], deleting: batch, atomically: false)
                for deletion in result.deleteResults.values {
                    do { try deletion.get() } catch let error as CKError where error.code == .unknownItem { continue }
                }
            } catch { throw Self.problem(error) }
        }
    }

    /// CloudKit's errors in the terms the link acts on.
    static func problem(_ error: Error) -> CloudProblem {
        if let problem = error as? CloudProblem { return problem }
        guard let error = error as? CKError else { return .other(error.localizedDescription) }
        switch error.code {
        case .notAuthenticated, .accountTemporarilyUnavailable, .managedAccountRestricted, .permissionFailure: return .noAccount
        case .quotaExceeded: return .full
        case .changeTokenExpired: return .tokenExpired
        case .zoneNotFound, .userDeletedZone: return .zoneGone
        case .networkUnavailable, .networkFailure, .serviceUnavailable, .requestRateLimited, .zoneBusy, .operationCancelled:
            return .temporary(retryAfter: error.retryAfterSeconds)
        case .limitExceeded: return .tooLarge
        case .partialFailure:
            // The first real cause decides.
            if let first = error.partialErrorsByItemID?.values.first { return problem(first) }
            return .other(error.localizedDescription)
        default: return .other(error.localizedDescription)
        }
    }
}

extension CloudLink {
    /// The words of the visible notification for a new question, in the phone's language. Set by the phone app before
    /// its link starts; without them the phone keeps only the silent push.
    nonisolated(unsafe) public static var alertText: String?
    static let alertSubscriptionID = "mochi-link-phone-alert"

    /// True for the visible notification iCloud shows for a new question (the app replaces it with its own, or the
    /// open app shows the question as a card).
    public static func isQuestionAlert(_ userInfo: [AnyHashable: Any]) -> Bool {
        CKNotification(fromRemoteNotificationDictionary: userInfo)?.subscriptionID == alertSubscriptionID
    }
}
