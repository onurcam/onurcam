import Foundation

/// A person's profile. Document: `users/{uid}`.
struct UserProfile: Codable, Identifiable, Equatable {
    /// Firebase Auth uid, also the document ID.
    var id: String
    var name: String
    var surname: String
    var photoURL: String?
    /// Members this user has chosen to hide locally (client-side block).
    var blockedUids: [String]
    var createdAt: Date

    var fullName: String {
        [name, surname].filter { !$0.isEmpty }.joined(separator: " ")
    }

    var initials: String {
        let first = name.first.map(String.init) ?? ""
        let second = surname.first.map(String.init) ?? ""
        let combined = first + second
        return combined.isEmpty ? "?" : combined.uppercased()
    }
}
