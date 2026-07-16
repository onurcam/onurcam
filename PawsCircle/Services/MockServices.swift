import Foundation

/// In-memory implementation of every service protocol, seeded with sample
/// data. Drives SwiftUI previews and lets the full app run without Firebase.
final class MockServices: AuthServicing, UserRepository, DogRepository, MembershipRepository,
                          CarePeriodRepository, OfferRepository, ReportRepository,
                          PhotoStoring, PushRegistering {

    // MARK: - Seed data

    static let ownerUid = "mock-owner"
    static let helperUid = "mock-helper"
    static let pendingHelperUid = "mock-pending-helper"

    static var sampleOwner: UserProfile {
        UserProfile(id: ownerUid, name: "Onur", surname: "Cam", photoURL: nil, blockedUids: [], createdAt: .now)
    }

    static var sampleDog: Dog {
        Dog(
            id: "dog-biscuit",
            ownerUid: ownerUid,
            name: "Biscuit",
            photoURL: nil,
            breed: "Golden Retriever",
            careNotes: "Two meals a day (7am / 6pm), 30-min walk each morning. Allergic to chicken. Vet: Dr Lee, (02) 5550 1234.",
            inviteCode: "K7MRPQ",
            createdAt: .now
        )
    }

    private var users: [String: UserProfile]
    private var dogs: [String: Dog]
    private var invites: [String: Invite]
    private var membersStore: [String: [Membership]]      // dogId → members
    private var periodsStore: [String: [CarePeriod]] // dogId → periods
    private var offersStore: [String: [CareOffer]]   // dogId → offers
    private var reports: [Report] = []
    private var signedInUid: String?
    private var authContinuations: [AsyncStream<String?>.Continuation] = []

    init(signedInAs uid: String? = MockServices.ownerUid) {
        let dog = Self.sampleDog
        let calendar = Calendar.current
        let day: (Int) -> Date = { offset in
            calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: .now))!
        }

        signedInUid = uid
        users = [
            Self.ownerUid: Self.sampleOwner,
            Self.helperUid: UserProfile(id: Self.helperUid, name: "Ayla", surname: "Deniz", photoURL: nil, blockedUids: [], createdAt: .now),
            Self.pendingHelperUid: UserProfile(id: Self.pendingHelperUid, name: "Marco", surname: "Rossi", photoURL: nil, blockedUids: [], createdAt: .now),
        ]
        dogs = [dog.id: dog]
        invites = [dog.inviteCode: Invite(code: dog.inviteCode, dogId: dog.id, dogName: dog.name, createdAt: .now)]
        membersStore = [dog.id: [
            Membership(id: Self.ownerUid, uid: Self.ownerUid, role: .owner, relationship: .owner,
                       relationshipNote: nil, status: .approved, displayName: "Onur Cam",
                       photoURL: nil, inviteCode: nil, joinedAt: .now),
            Membership(id: Self.helperUid, uid: Self.helperUid, role: .helper, relationship: .ownerFamily,
                       relationshipNote: nil, status: .approved, displayName: "Ayla Deniz",
                       photoURL: nil, inviteCode: dog.inviteCode, joinedAt: .now),
            Membership(id: Self.pendingHelperUid, uid: Self.pendingHelperUid, role: .helper, relationship: .ownerFriend,
                       relationshipNote: nil, status: .pending, displayName: "Marco Rossi",
                       photoURL: nil, inviteCode: dog.inviteCode, joinedAt: .now),
        ]]
        periodsStore = [dog.id: [
            CarePeriod(id: "period-trip", title: "Overseas trip", startDate: day(7), endDate: day(28), createdAt: .now),
        ]]
        offersStore = [dog.id: [
            CareOffer(id: "offer-1", helperUid: Self.helperUid, periodId: "period-trip",
                      startDate: day(7), endDate: day(14), status: .confirmed, createdAt: .now),
            CareOffer(id: "offer-2", helperUid: Self.pendingHelperUid, periodId: "period-trip",
                      startDate: day(15), endDate: day(20), status: .offered, createdAt: .now),
        ]]
    }

    // MARK: - AuthServicing

    var currentUserId: String? { signedInUid }

    func authStateStream() -> AsyncStream<String?> {
        AsyncStream { continuation in
            continuation.yield(signedInUid)
            authContinuations.append(continuation)
        }
    }

    func signIn(appleIDToken: String, rawNonce: String) async throws -> String {
        let uid = Self.ownerUid
        signedInUid = uid
        authContinuations.forEach { $0.yield(uid) }
        return uid
    }

    func reauthenticate(appleIDToken: String, rawNonce: String) async throws {}

    func revokeAppleToken(authorizationCode: String) async throws {}

    func deleteCurrentUser() async throws {
        signedInUid = nil
        authContinuations.forEach { $0.yield(nil) }
    }

    func signOut() throws {
        signedInUid = nil
        authContinuations.forEach { $0.yield(nil) }
    }

    // MARK: - UserRepository

    func fetchUser(uid: String) async throws -> UserProfile? { users[uid] }
    func saveUser(_ user: UserProfile) async throws { users[user.id] = user }
    func deleteUser(uid: String) async throws { users[uid] = nil }

    // MARK: - DogRepository

    func createDog(_ dog: Dog, ownerMembership: Membership, invite: Invite) async throws {
        dogs[dog.id] = dog
        invites[invite.code] = invite
        membersStore[dog.id] = [ownerMembership]
        periodsStore[dog.id] = []
        offersStore[dog.id] = []
    }

    func fetchDog(id: String) async throws -> Dog? { dogs[id] }
    func updateDog(_ dog: Dog) async throws { dogs[dog.id] = dog }

    func deleteDogCascade(dogId: String, inviteCode: String) async throws {
        dogs[dogId] = nil
        invites[inviteCode] = nil
        membersStore[dogId] = nil
        periodsStore[dogId] = nil
        offersStore[dogId] = nil
    }

    func memberships(forUser uid: String) async throws -> [MembershipRef] {
        membersStore.flatMap { dogId, list in
            list.filter { $0.uid == uid }.map { MembershipRef(dogId: dogId, membership: $0) }
        }
    }

    func fetchInvite(code: String) async throws -> Invite? { invites[code] }

    // MARK: - MembershipRepository

    func members(dogId: String) async throws -> [Membership] { membersStore[dogId] ?? [] }

    func membership(dogId: String, uid: String) async throws -> Membership? {
        membersStore[dogId]?.first { $0.id == uid }
    }

    func join(dogId: String, membership: Membership) async throws {
        membersStore[dogId, default: []].removeAll { $0.id == membership.id }
        membersStore[dogId, default: []].append(membership)
    }

    func updateStatus(dogId: String, memberUid: String, status: MemberStatus) async throws {
        guard let index = membersStore[dogId]?.firstIndex(where: { $0.id == memberUid }) else { return }
        membersStore[dogId]?[index].status = status
    }

    func removeMember(dogId: String, memberUid: String) async throws {
        membersStore[dogId]?.removeAll { $0.id == memberUid }
    }

    // MARK: - CarePeriodRepository

    func periods(dogId: String) async throws -> [CarePeriod] {
        (periodsStore[dogId] ?? []).sorted { $0.startDate < $1.startDate }
    }

    func savePeriod(dogId: String, period: CarePeriod) async throws {
        periodsStore[dogId, default: []].removeAll { $0.id == period.id }
        periodsStore[dogId, default: []].append(period)
    }

    func deletePeriod(dogId: String, periodId: String) async throws {
        periodsStore[dogId]?.removeAll { $0.id == periodId }
    }

    // MARK: - OfferRepository

    func offers(dogId: String) async throws -> [CareOffer] {
        (offersStore[dogId] ?? []).sorted { $0.startDate < $1.startDate }
    }

    func saveOffer(dogId: String, offer: CareOffer) async throws {
        offersStore[dogId, default: []].removeAll { $0.id == offer.id }
        offersStore[dogId, default: []].append(offer)
    }

    func updateOfferStatus(dogId: String, offerId: String, status: OfferStatus) async throws {
        guard let index = offersStore[dogId]?.firstIndex(where: { $0.id == offerId }) else { return }
        offersStore[dogId]?[index].status = status
    }

    func deleteOffer(dogId: String, offerId: String) async throws {
        offersStore[dogId]?.removeAll { $0.id == offerId }
    }

    // MARK: - ReportRepository

    func submitReport(_ report: Report) async throws { reports.append(report) }

    // MARK: - PhotoStoring

    func uploadProfilePhoto(uid: String, jpegData: Data) async throws -> String {
        "https://example.com/mock/\(uid).jpg"
    }

    func uploadDogPhoto(ownerUid: String, dogId: String, jpegData: Data) async throws -> String {
        "https://example.com/mock/\(dogId).jpg"
    }

    // MARK: - PushRegistering

    func bootstrap() {}
}
