import AuthenticationServices
import CryptoKit
import Foundation
import Security

/// Nonce handling and credential extraction for Sign in with Apple.
/// Pure Apple frameworks — no Firebase.
enum AppleSignInHelper {

    struct Credential {
        var idToken: String
        /// Needed for Apple token revocation on account deletion.
        var authorizationCode: String?
        var fullName: PersonNameComponents?
    }

    static func randomNonce(length: Int = 32) -> String {
        let charset = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        for _ in 0..<length {
            var random: UInt8 = 0
            _ = SecRandomCopyBytes(kSecRandomDefault, 1, &random)
            result.append(charset[Int(random) % charset.count])
        }
        return result
    }

    static func sha256(_ input: String) -> String {
        let hash = SHA256.hash(data: Data(input.utf8))
        return hash.map { String(format: "%02x", $0) }.joined()
    }

    static func credential(from authorization: ASAuthorization) throws -> Credential {
        guard
            let appleCredential = authorization.credential as? ASAuthorizationAppleIDCredential,
            let tokenData = appleCredential.identityToken,
            let idToken = String(data: tokenData, encoding: .utf8)
        else {
            throw AppleSignInError.missingIdentityToken
        }
        let code = appleCredential.authorizationCode.flatMap { String(data: $0, encoding: .utf8) }
        return Credential(idToken: idToken, authorizationCode: code, fullName: appleCredential.fullName)
    }
}

enum AppleSignInError: LocalizedError {
    case missingIdentityToken

    var errorDescription: String? {
        "Apple didn't return a valid sign-in token. Please try again."
    }
}
