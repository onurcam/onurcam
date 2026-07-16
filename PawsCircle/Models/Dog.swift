import Foundation

/// A dog with one owner and a care circle. Document: `dogs/{dogId}`.
struct Dog: Codable, Identifiable, Equatable, Hashable {
    var id: String
    var ownerUid: String
    var name: String
    var photoURL: String?
    var breed: String?
    /// Feeding, walks, medication, vet contact — free text written by the owner.
    var careNotes: String?
    /// Short human-shareable code; mirrored in `invites/{code}` for join resolution.
    var inviteCode: String
    var createdAt: Date
}

/// Resolves an invite code to a dog without exposing the dog document itself.
/// Document: `invites/{code}` — readable via direct `get` by any signed-in user.
struct Invite: Codable, Equatable {
    var code: String
    var dogId: String
    /// Denormalised so the join screen can ask "How do you know {dogName}?"
    /// before the joiner becomes a member.
    var dogName: String
    var createdAt: Date
}
