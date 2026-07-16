import Foundation

enum MemberRole: String, Codable {
    case owner
    case helper
}

enum MemberStatus: String, Codable {
    case pending
    case approved
    case blocked
}

/// The app's core trust signal: how a helper knows the dog.
enum Relationship: String, Codable, CaseIterable, Identifiable {
    case owner
    case ownerFriend = "owner_friend"
    case ownerFamily = "owner_family"
    case partnerFriend = "partner_friend"
    case metBefore = "met_before"
    case professional
    case other

    var id: String { rawValue }

    /// Options a joining helper can pick from (`owner` is auto-assigned).
    static var helperChoices: [Relationship] {
        [.ownerFriend, .ownerFamily, .partnerFriend, .metBefore, .professional, .other]
    }

    /// Label shown while choosing, phrased for the picker.
    var pickerLabel: String {
        switch self {
        case .owner: return "I'm the owner"
        case .ownerFriend: return "Owner's friend"
        case .ownerFamily: return "Owner's family or household"
        case .partnerFriend: return "Owner's partner's friend"
        case .metBefore: return "I've met this dog before"
        case .professional: return "Professional sitter"
        case .other: return "Other"
        }
    }

    /// Short label shown on a member's card in the circle.
    var badgeLabel: String {
        switch self {
        case .owner: return "Owner"
        case .ownerFriend: return "Friend"
        case .ownerFamily: return "Family"
        case .partnerFriend: return "Partner's friend"
        case .metBefore: return "Has met the dog"
        case .professional: return "Pro sitter"
        case .other: return "Other"
        }
    }
}

/// A person's place in a dog's circle. Document: `dogs/{dogId}/members/{uid}`.
struct Membership: Codable, Identifiable, Equatable {
    /// The member's uid, also the document ID.
    var id: String
    /// Duplicated uid field — required for the collection-group query that
    /// finds all dogs a user belongs to.
    var uid: String
    var role: MemberRole
    var relationship: Relationship
    /// Free text, only when `relationship == .other`.
    var relationshipNote: String?
    var status: MemberStatus
    /// Denormalised from the user profile so circle cards can render names —
    /// `users/{uid}` docs are private to their owner under security rules.
    var displayName: String
    var photoURL: String?
    /// The code used to join; security rules validate it against `invites/{code}`.
    var inviteCode: String?
    var joinedAt: Date

    /// What the member's card shows for trust, e.g. "Friend — walks Biscuit weekly".
    var relationshipDisplay: String {
        if relationship == .other, let note = relationshipNote, !note.isEmpty {
            return note
        }
        return relationship.badgeLabel
    }
}
