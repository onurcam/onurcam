import FirebaseStorage
import Foundation

/// The single Firebase Storage touchpoint. All photos live under the
/// uploading user's path (`users/{uid}/…`) so write rules reduce to a uid check.
final class StorageService: PhotoStoring {

    func uploadProfilePhoto(uid: String, jpegData: Data) async throws -> String {
        try await upload(jpegData, to: "users/\(uid)/profile.jpg")
    }

    func uploadDogPhoto(ownerUid: String, dogId: String, jpegData: Data) async throws -> String {
        try await upload(jpegData, to: "users/\(ownerUid)/dog-photos/\(dogId).jpg")
    }

    private func upload(_ data: Data, to path: String) async throws -> String {
        let ref = Storage.storage().reference(withPath: path)
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        _ = try await ref.putDataAsync(data, metadata: metadata)
        let url = try await ref.downloadURL()
        return url.absoluteString
    }
}
