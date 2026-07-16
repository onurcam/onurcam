import FirebaseFirestore
import Foundation

/// The single Firestore touchpoint. Maps plain Codable models to documents via
/// `Firestore.Encoder`/`Decoder` (which convert `Date` ↔ `Timestamp`); nothing
/// outside `Services/` sees a Firebase type.
final class FirestoreService: UserRepository, DogRepository, MembershipRepository,
                              CarePeriodRepository, OfferRepository, ReportRepository {

    private var db: Firestore { Firestore.firestore() }
    private let encoder = Firestore.Encoder()
    private let decoder = Firestore.Decoder()

    // MARK: - Paths

    private func dogDoc(_ dogId: String) -> DocumentReference {
        db.collection("dogs").document(dogId)
    }

    // MARK: - UserRepository

    func fetchUser(uid: String) async throws -> UserProfile? {
        let snapshot = try await db.collection("users").document(uid).getDocument()
        guard let data = snapshot.data() else { return nil }
        return try decoder.decode(UserProfile.self, from: data)
    }

    func saveUser(_ user: UserProfile) async throws {
        try await db.collection("users").document(user.id).setData(encoder.encode(user))
    }

    func deleteUser(uid: String) async throws {
        try await db.collection("users").document(uid).delete()
    }

    // MARK: - DogRepository

    func createDog(_ dog: Dog, ownerMembership: Membership, invite: Invite) async throws {
        let batch = db.batch()
        try batch.setData(encoder.encode(dog), forDocument: dogDoc(dog.id))
        try batch.setData(encoder.encode(invite), forDocument: db.collection("invites").document(invite.code))
        try batch.setData(
            encoder.encode(ownerMembership),
            forDocument: dogDoc(dog.id).collection("members").document(ownerMembership.id)
        )
        try await batch.commit()
    }

    func fetchDog(id: String) async throws -> Dog? {
        let snapshot = try await dogDoc(id).getDocument()
        guard let data = snapshot.data() else { return nil }
        return try decoder.decode(Dog.self, from: data)
    }

    func updateDog(_ dog: Dog) async throws {
        try await dogDoc(dog.id).setData(encoder.encode(dog))
    }

    func deleteDogCascade(dogId: String, inviteCode: String) async throws {
        let subcollections = ["members", "carePeriods", "offers"]
        let batch = db.batch()
        for name in subcollections {
            let docs = try await dogDoc(dogId).collection(name).getDocuments().documents
            for doc in docs {
                batch.deleteDocument(doc.reference)
            }
        }
        batch.deleteDocument(db.collection("invites").document(inviteCode))
        batch.deleteDocument(dogDoc(dogId))
        try await batch.commit()
    }

    func memberships(forUser uid: String) async throws -> [MembershipRef] {
        let snapshot = try await db.collectionGroup("members")
            .whereField("uid", isEqualTo: uid)
            .getDocuments()
        return try snapshot.documents.compactMap { doc in
            guard let dogId = doc.reference.parent.parent?.documentID else { return nil }
            let membership = try decoder.decode(Membership.self, from: doc.data())
            return MembershipRef(dogId: dogId, membership: membership)
        }
    }

    func fetchInvite(code: String) async throws -> Invite? {
        let snapshot = try await db.collection("invites").document(code).getDocument()
        guard let data = snapshot.data() else { return nil }
        return try decoder.decode(Invite.self, from: data)
    }

    // MARK: - MembershipRepository

    func members(dogId: String) async throws -> [Membership] {
        let snapshot = try await dogDoc(dogId).collection("members").getDocuments()
        return try snapshot.documents.map { try decoder.decode(Membership.self, from: $0.data()) }
    }

    func membership(dogId: String, uid: String) async throws -> Membership? {
        let snapshot = try await dogDoc(dogId).collection("members").document(uid).getDocument()
        guard let data = snapshot.data() else { return nil }
        return try decoder.decode(Membership.self, from: data)
    }

    func join(dogId: String, membership: Membership) async throws {
        try await dogDoc(dogId).collection("members").document(membership.id)
            .setData(encoder.encode(membership))
    }

    func updateStatus(dogId: String, memberUid: String, status: MemberStatus) async throws {
        try await dogDoc(dogId).collection("members").document(memberUid)
            .updateData(["status": status.rawValue])
    }

    func removeMember(dogId: String, memberUid: String) async throws {
        try await dogDoc(dogId).collection("members").document(memberUid).delete()
    }

    // MARK: - CarePeriodRepository

    func periods(dogId: String) async throws -> [CarePeriod] {
        let snapshot = try await dogDoc(dogId).collection("carePeriods").getDocuments()
        return try snapshot.documents
            .map { try decoder.decode(CarePeriod.self, from: $0.data()) }
            .sorted { $0.startDate < $1.startDate }
    }

    func savePeriod(dogId: String, period: CarePeriod) async throws {
        try await dogDoc(dogId).collection("carePeriods").document(period.id)
            .setData(encoder.encode(period))
    }

    func deletePeriod(dogId: String, periodId: String) async throws {
        try await dogDoc(dogId).collection("carePeriods").document(periodId).delete()
    }

    // MARK: - OfferRepository

    func offers(dogId: String) async throws -> [CareOffer] {
        let snapshot = try await dogDoc(dogId).collection("offers").getDocuments()
        return try snapshot.documents
            .map { try decoder.decode(CareOffer.self, from: $0.data()) }
            .sorted { $0.startDate < $1.startDate }
    }

    func saveOffer(dogId: String, offer: CareOffer) async throws {
        try await dogDoc(dogId).collection("offers").document(offer.id)
            .setData(encoder.encode(offer))
    }

    func updateOfferStatus(dogId: String, offerId: String, status: OfferStatus) async throws {
        try await dogDoc(dogId).collection("offers").document(offerId)
            .updateData(["status": status.rawValue])
    }

    func deleteOffer(dogId: String, offerId: String) async throws {
        try await dogDoc(dogId).collection("offers").document(offerId).delete()
    }

    // MARK: - ReportRepository

    func submitReport(_ report: Report) async throws {
        try await db.collection("reports").document(report.id).setData(encoder.encode(report))
    }
}
