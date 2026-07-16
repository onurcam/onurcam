import Foundation

// Repository seams between ViewModels and the data layer. ViewModels depend on
// these protocols only; Firebase types never cross this boundary. Phase 2
// features (discovery, payments, push) extend these rather than rewiring views.

protocol AuthServicing: AnyObject {
    var currentUserId: String? { get }
    /// Emits the signed-in uid (or nil) on every auth state change, starting
    /// with the current state.
    func authStateStream() -> AsyncStream<String?>
    /// Signs in with an Apple identity token. Returns the Firebase uid.
    func signIn(appleIDToken: String, rawNonce: String) async throws -> String
    /// Re-authenticates the current user (required shortly before deletion).
    func reauthenticate(appleIDToken: String, rawNonce: String) async throws
    /// Revokes the Sign in with Apple token — Apple requires this on account deletion.
    func revokeAppleToken(authorizationCode: String) async throws
    func deleteCurrentUser() async throws
    func signOut() throws
}

protocol UserRepository {
    func fetchUser(uid: String) async throws -> UserProfile?
    func saveUser(_ user: UserProfile) async throws
    func deleteUser(uid: String) async throws
}

/// A membership together with the dog it belongs to.
struct MembershipRef: Equatable {
    var dogId: String
    var membership: Membership
}

protocol DogRepository {
    /// Creates the dog, its invite mirror, and the owner membership atomically.
    func createDog(_ dog: Dog, ownerMembership: Membership, invite: Invite) async throws
    func fetchDog(id: String) async throws -> Dog?
    func updateDog(_ dog: Dog) async throws
    /// Deletes the dog and everything under it (members, periods, offers, invite).
    func deleteDogCascade(dogId: String, inviteCode: String) async throws
    /// Every membership of this user across all dogs (collection-group query).
    func memberships(forUser uid: String) async throws -> [MembershipRef]
    /// Resolves a typed or deep-linked invite code.
    func fetchInvite(code: String) async throws -> Invite?
}

protocol MembershipRepository {
    func members(dogId: String) async throws -> [Membership]
    func membership(dogId: String, uid: String) async throws -> Membership?
    /// Creates the caller's own member document (helper joining as pending).
    func join(dogId: String, membership: Membership) async throws
    /// Owner-only: approve or block a member.
    func updateStatus(dogId: String, memberUid: String, status: MemberStatus) async throws
    /// Removes the member document (leaving, or account deletion cleanup).
    func removeMember(dogId: String, memberUid: String) async throws
}

protocol CarePeriodRepository {
    func periods(dogId: String) async throws -> [CarePeriod]
    func savePeriod(dogId: String, period: CarePeriod) async throws
    func deletePeriod(dogId: String, periodId: String) async throws
}

protocol OfferRepository {
    func offers(dogId: String) async throws -> [CareOffer]
    func saveOffer(dogId: String, offer: CareOffer) async throws
    /// Owner-only: confirm or decline.
    func updateOfferStatus(dogId: String, offerId: String, status: OfferStatus) async throws
    func deleteOffer(dogId: String, offerId: String) async throws
}

protocol ReportRepository {
    func submitReport(_ report: Report) async throws
}

protocol PhotoStoring {
    /// Uploads a JPEG and returns its download URL.
    func uploadProfilePhoto(uid: String, jpegData: Data) async throws -> String
    /// Dog photos live under the owner's storage path so write rules stay simple.
    func uploadDogPhoto(ownerUid: String, dogId: String, jpegData: Data) async throws -> String
}

/// Push notification scaffolding — inert in v1, wired up in v1.1.
protocol PushRegistering {
    func bootstrap()
}
