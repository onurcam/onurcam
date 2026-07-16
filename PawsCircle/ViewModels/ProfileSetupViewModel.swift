import Foundation
import Observation

/// Creates or edits the user's profile (name, surname, optional photo).
@MainActor
@Observable
final class ProfileSetupViewModel {

    private let env: AppEnvironment
    private let uid: String
    private let existing: UserProfile?

    var name: String
    var surname: String
    /// Newly picked photo, pending upload.
    var photoData: Data?
    var isSaving = false
    var errorMessage: String?

    init(env: AppEnvironment, uid: String, existing: UserProfile? = nil, prefillName: String = "", prefillSurname: String = "") {
        self.env = env
        self.uid = uid
        self.existing = existing
        self.name = existing?.name ?? prefillName
        self.surname = existing?.surname ?? prefillSurname
    }

    var isEditing: Bool { existing != nil }
    var existingPhotoURL: String? { existing?.photoURL }

    var canSave: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
            && !surname.trimmingCharacters(in: .whitespaces).isEmpty
            && !isSaving
    }

    func save() async -> UserProfile? {
        guard canSave else { return nil }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            var photoURL = existing?.photoURL
            if let photoData {
                photoURL = try await env.photos.uploadProfilePhoto(uid: uid, jpegData: photoData)
            }
            let profile = UserProfile(
                id: uid,
                name: name.trimmingCharacters(in: .whitespaces),
                surname: surname.trimmingCharacters(in: .whitespaces),
                photoURL: photoURL,
                blockedUids: existing?.blockedUids ?? [],
                createdAt: existing?.createdAt ?? .now
            )
            try await env.users.saveUser(profile)
            return profile
        } catch {
            errorMessage = "Couldn't save your profile. \(error.localizedDescription)"
            return nil
        }
    }
}
