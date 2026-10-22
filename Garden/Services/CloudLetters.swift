#if LETTERS // Letters are archived for now: see README, "Bringing letters back".
@preconcurrency import CloudKit
import UIKit

/// CloudKit transport for letters (§7.6).
///
/// The writer owns a custom zone `Letters` in their private database and shares the whole
/// zone with a `CKShare`. The listener reads it through their shared database and writes
/// `deliveredAt`, `readAt` and `Reaction` records back, so participants need read-write access.
@MainActor
final class CloudLetters {
    static let containerID = "iCloud.app.garden.meditation"
    static let zoneName = "Letters"

    private lazy var container = CKContainer(identifier: Self.containerID)
    private var privateDB: CKDatabase { container.privateCloudDatabase }
    private var sharedDB: CKDatabase { container.sharedCloudDatabase }
    private let writerZone = CKRecordZone.ID(zoneName: zoneName, ownerName: CKCurrentUserDefaultName)

    struct SentUpdate: Sendable {
        var id: UUID
        var deliveredAt: Date?
        var readAt: Date?
        var hearted: Bool
    }

    func accountAvailable() async -> Bool {
        (try? await container.accountStatus()) == .available
    }

    // MARK: Pairing

    /// Creates the zone and its share (or returns the existing share) for the writer.
    func becomeWriter() async throws -> CKShare {
        _ = try await privateDB.modifyRecordZones(saving: [CKRecordZone(zoneID: writerZone)], deleting: [])
        let shareID = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: writerZone)
        if let existing = try? await privateDB.record(for: shareID) as? CKShare { return existing }
        let share = CKShare(recordZoneID: writerZone)
        share[CKShare.SystemFieldKey.title] = "Letters from the garden" as CKRecordValue
        share.publicPermission = .none
        let result = try await privateDB.modifyRecords(saving: [share], deleting: [])
        guard case .success(let saved) = result.saveResults[shareID], let saved = saved as? CKShare else {
            throw CKError(.internalError)
        }
        await subscribeAsWriter()
        return saved
    }

    var cloudContainer: CKContainer { container }

    /// The listener accepts the writer's invitation.
    func accept(_ metadata: CKShare.Metadata) async throws {
        _ = try await container.accept(metadata)
        let zone = metadata.share.recordID.zoneID
        UserDefaults.standard.set([zone.zoneName, zone.ownerName], forKey: "letters.sharedZone")
        await subscribeAsListener()
    }

    private var listenerZone: CKRecordZone.ID? {
        guard let parts = UserDefaults.standard.stringArray(forKey: "letters.sharedZone"), parts.count == 2 else { return nil }
        return CKRecordZone.ID(zoneName: parts[0], ownerName: parts[1])
    }

    // MARK: Writer

    func upload(_ letter: Letter) async throws {
        let record = CKRecord(recordType: "Letter", recordID: CKRecord.ID(recordName: letter.id.uuidString, zoneID: writerZone))
        record["id"] = letter.id.uuidString
        record["title"] = letter.title
        record["body"] = letter.body
        record["sealColor"] = letter.seal.rawValue
        record["signOff"] = letter.signOff
        record["deliveryRule"] = letter.rule.rawValue
        record["deliverAt"] = letter.deliverAt
        record["createdAt"] = letter.createdAt
        var photoURL: URL?
        if let photo = letter.photo {
            let url = URL.temporaryDirectory.appending(path: "\(letter.id.uuidString).jpg")
            try photo.write(to: url)
            record["photo"] = CKAsset(fileURL: url)
            photoURL = url
        }
        defer { if let photoURL { try? FileManager.default.removeItem(at: photoURL) } }
        let result = try await privateDB.modifyRecords(saving: [record], deleting: [], savePolicy: .changedKeys)
        if case .failure(let error) = result.saveResults[record.recordID] { throw error }
    }

    /// Delivered/read states and hearts from the listener.
    func fetchSentUpdates() async throws -> [SentUpdate] {
        let records = try await changes(in: privateDB, zone: writerZone, tokenKey: "letters.token.writer")
        var updates: [UUID: SentUpdate] = [:]
        for r in records where r.recordType == "Letter" {
            guard let id = UUID(uuidString: r.recordID.recordName) else { continue }
            updates[id] = SentUpdate(id: id, deliveredAt: r["deliveredAt"] as? Date, readAt: r["readAt"] as? Date,
                                     hearted: updates[id]?.hearted ?? false)
        }
        for r in records where r.recordType == "Reaction" {
            guard let ref = r["letterRef"] as? CKRecord.Reference,
                  let id = UUID(uuidString: ref.recordID.recordName) else { continue }
            var u = updates[id] ?? SentUpdate(id: id, hearted: true)
            u.hearted = true
            updates[id] = u
        }
        return Array(updates.values)
    }

    // MARK: Listener

    func fetchIncoming() async throws -> [Letter] {
        guard let zone = listenerZone else { return [] }
        let records = try await changes(in: sharedDB, zone: zone, tokenKey: "letters.token.listener")
        return records.filter { $0.recordType == "Letter" }.compactMap(Self.letter(from:))
    }

    func updateListenerState(_ letter: Letter) async throws {
        guard let zone = listenerZone else { return }
        let id = CKRecord.ID(recordName: letter.id.uuidString, zoneID: zone)
        let record = try await sharedDB.record(for: id)
        record["deliveredAt"] = letter.deliveredAt
        record["readAt"] = letter.readAt
        _ = try await sharedDB.modifyRecords(saving: [record], deleting: [], savePolicy: .changedKeys)
    }

    func sendHeart(for letter: Letter) async throws {
        guard let zone = listenerZone else { return }
        let reaction = CKRecord(recordType: "Reaction", recordID: CKRecord.ID(recordName: UUID().uuidString, zoneID: zone))
        reaction["letterRef"] = CKRecord.Reference(recordID: CKRecord.ID(recordName: letter.id.uuidString, zoneID: zone),
                                                   action: .none)
        reaction["kind"] = "heart"
        reaction["createdAt"] = Date.now
        _ = try await sharedDB.modifyRecords(saving: [reaction], deleting: [])
    }

    // MARK: Subscriptions

    /// Silent pushes when the writer's shared zone changes.
    func subscribeAsListener() async {
        let sub = CKDatabaseSubscription(subscriptionID: "shared-letters")
        let info = CKSubscription.NotificationInfo()
        info.shouldSendContentAvailable = true
        sub.notificationInfo = info
        _ = try? await sharedDB.modifySubscriptions(saving: [sub], deleting: [])
    }

    /// A visible push to the writer when a heart arrives.
    func subscribeAsWriter() async {
        let sub = CKRecordZoneSubscription(zoneID: writerZone, subscriptionID: "reactions")
        sub.recordType = "Reaction"
        let info = CKSubscription.NotificationInfo()
        info.title = "💛 She loved your letter"
        info.soundName = "default"
        info.shouldSendContentAvailable = true
        sub.notificationInfo = info
        _ = try? await privateDB.modifySubscriptions(saving: [sub], deleting: [])
    }

    // MARK: Helpers

    private func changes(in db: CKDatabase, zone: CKRecordZone.ID, tokenKey: String) async throws -> [CKRecord] {
        var token = UserDefaults.standard.data(forKey: tokenKey).flatMap {
            try? NSKeyedUnarchiver.unarchivedObject(ofClass: CKServerChangeToken.self, from: $0)
        }
        var records: [CKRecord] = []
        var more = true
        while more {
            let result = try await db.recordZoneChanges(inZoneWith: zone, since: token)
            records += result.modificationResultsByID.values.compactMap { try? $0.get().record }
            token = result.changeToken
            more = result.moreComing
        }
        if let token, let data = try? NSKeyedArchiver.archivedData(withRootObject: token, requiringSecureCoding: true) {
            UserDefaults.standard.set(data, forKey: tokenKey)
        }
        return records
    }

    private static func letter(from r: CKRecord) -> Letter? {
        guard let id = UUID(uuidString: r.recordID.recordName) else { return nil }
        let photo = (r["photo"] as? CKAsset)?.fileURL.flatMap { try? Data(contentsOf: $0) }
        return Letter(id: id, title: r["title"] as? String ?? "", body: r["body"] as? String ?? "", photo: photo,
                      seal: SealColor(rawValue: r["sealColor"] as? String ?? "") ?? .clay,
                      signOff: r["signOff"] as? String ?? "— me",
                      rule: DeliveryRule(rawValue: r["deliveryRule"] as? String ?? "") ?? .now,
                      deliverAt: r["deliverAt"] as? Date, createdAt: r["createdAt"] as? Date ?? .now,
                      deliveredAt: r["deliveredAt"] as? Date, readAt: r["readAt"] as? Date)
    }
}

enum ImageScaler {
    /// Downscales to 1600 px on the longest edge and re-encodes as JPEG.
    static func jpeg(fromImageData data: Data, maxEdge: CGFloat = 1600) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let longest = max(image.size.width, image.size.height)
        let scale = min(1, maxEdge / max(1, longest))
        let size = CGSize(width: (image.size.width * scale).rounded(), height: (image.size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return resized.jpegData(compressionQuality: 0.85)
    }
}
#endif
