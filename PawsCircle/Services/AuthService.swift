import FirebaseAuth
import Foundation

final class AuthService: AuthServicing {

    var currentUserId: String? {
        Auth.auth().currentUser?.uid
    }

    func authStateStream() -> AsyncStream<String?> {
        AsyncStream { continuation in
            let handle = Auth.auth().addStateDidChangeListener { _, user in
                continuation.yield(user?.uid)
            }
            continuation.onTermination = { _ in
                Auth.auth().removeStateDidChangeListener(handle)
            }
        }
    }

    func signIn(appleIDToken: String, rawNonce: String) async throws -> String {
        let credential = OAuthProvider.appleCredential(
            withIDToken: appleIDToken,
            rawNonce: rawNonce,
            fullName: nil
        )
        let result = try await Auth.auth().signIn(with: credential)
        return result.user.uid
    }

    func reauthenticate(appleIDToken: String, rawNonce: String) async throws {
        guard let user = Auth.auth().currentUser else { throw AuthError.notSignedIn }
        let credential = OAuthProvider.appleCredential(
            withIDToken: appleIDToken,
            rawNonce: rawNonce,
            fullName: nil
        )
        try await user.reauthenticate(with: credential)
    }

    func revokeAppleToken(authorizationCode: String) async throws {
        try await Auth.auth().revokeToken(withAuthorizationCode: authorizationCode)
    }

    func deleteCurrentUser() async throws {
        guard let user = Auth.auth().currentUser else { throw AuthError.notSignedIn }
        try await user.delete()
    }

    func signOut() throws {
        try Auth.auth().signOut()
    }
}

enum AuthError: LocalizedError {
    case notSignedIn

    var errorDescription: String? {
        "You're not signed in."
    }
}
