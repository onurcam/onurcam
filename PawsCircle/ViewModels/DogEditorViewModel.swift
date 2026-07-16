import Foundation
import Observation

/// Creates a dog (with its invite mirror and the owner's membership, atomically)
/// or edits an existing one.
@MainActor
@Observable
final class DogEditorViewModel {

    private let env: AppEnvironment
    private let owner: UserProfile
    private let existing: Dog?

    var name: String
    var breed: String
    var careNotes: String
    var photoData: Data?
    var isSaving = false
    var errorMessage: String?

    init(env: AppEnvironment, owner: UserProfile, existing: Dog? = nil) {
        self.env = env
        self.owner = owner
        self.existing = existing
        self.name = existing?.name ?? ""
        self.breed = existing?.breed ?? ""
        self.careNotes = existing?.careNotes ?? ""
    }

    var isEditing: Bool { existing != nil }
    var existingPhotoURL: String? { existing?.photoURL }

    var canSave: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && !isSaving
    }

    func save() async -> Dog? {
        guard canSave else { return nil }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            let dogId = existing?.id ?? UUID().uuidString
            var photoURL = existing?.photoURL
            if let photoData {
                photoURL = try await env.photos.uploadDogPhoto(ownerUid: owner.id, dogId: dogId, jpegData: photoData)
            }
            let trimmedName = name.trimmingCharacters(in: .whitespaces)
            let trimmedBreed = breed.trimmingCharacters(in: .whitespaces)
            let trimmedNotes = careNotes.trimmingCharacters(in: .whitespacesAndNewlines)

            if let existing {
                var updated = existing
                updated.name = trimmedName
                updated.breed = trimmedBreed.isEmpty ? nil : trimmedBreed
                updated.careNotes = trimmedNotes.isEmpty ? nil : trimmedNotes
                updated.photoURL = photoURL
                try await env.dogs.updateDog(updated)
                return updated
            }

            let code = InviteCode.generate()
            let dog = Dog(
                id: dogId,
                ownerUid: owner.id,
                name: trimmedName,
                photoURL: photoURL,
                breed: trimmedBreed.isEmpty ? nil : trimmedBreed,
                careNotes: trimmedNotes.isEmpty ? nil : trimmedNotes,
                inviteCode: code,
                createdAt: .now
            )
            let ownerMembership = Membership(
                id: owner.id,
                uid: owner.id,
                role: .owner,
                relationship: .owner,
                relationshipNote: nil,
                status: .approved,
                displayName: owner.fullName,
                photoURL: owner.photoURL,
                inviteCode: nil,
                joinedAt: .now
            )
            let invite = Invite(code: code, dogId: dogId, dogName: trimmedName, createdAt: .now)
            try await env.dogs.createDog(dog, ownerMembership: ownerMembership, invite: invite)
            return dog
        } catch {
            errorMessage = "Couldn't save \(name.isEmpty ? "the dog" : name). \(error.localizedDescription)"
            return nil
        }
    }
}
