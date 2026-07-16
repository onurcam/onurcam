import AuthenticationServices
import Foundation
import Observation

/// Profile editing, sign-out, and the full account-deletion flow
/// (App Store Guideline 5.1.1(v)).
@MainActor
@Observable
final class SettingsViewModel {

    private let env: AppEnvironment

    var profile: UserProfile
    var isDeleting = false
    var deletionError: String?

    init(env: AppEnvironment, profile: UserProfile) {
        self.env = env
        self.profile = profile
    }

    func signOut() {
        try? env.auth.signOut()
    }

    /// Deletes the account end to end:
    /// 1. Re-authenticate with a fresh Apple credential (Firebase requires a
    ///    recent login before `delete()`).
    /// 2. Revoke the Sign in with Apple token (Apple requirement on deletion).
    /// 3. Delete owned dogs and everything under them; remove own memberships
    ///    and offers on other people's dogs.
    /// 4. Delete `users/{uid}` and finally the Firebase Auth user.
    func deleteAccount(with result: Result<ASAuthorization, Error>, rawNonce: String) async -> Bool {
        deletionError = nil
        let authorization: ASAuthorization
        switch result {
        case .failure(let error):
            if (error as? ASAuthorizationError)?.code != .canceled {
                deletionError = error.localizedDescription
            }
            return false
        case .success(let value):
            authorization = value
        }

        isDeleting = true
        defer { isDeleting = false }
        do {
            let credential = try AppleSignInHelper.credential(from: authorization)
            try await env.auth.reauthenticate(appleIDToken: credential.idToken, rawNonce: rawNonce)
            if let code = credential.authorizationCode {
                try await env.auth.revokeAppleToken(authorizationCode: code)
            }

            let refs = try await env.dogs.memberships(forUser: profile.id)
            for ref in refs {
                if ref.membership.role == .owner {
                    if let dog = try await env.dogs.fetchDog(id: ref.dogId) {
                        try await env.dogs.deleteDogCascade(dogId: dog.id, inviteCode: dog.inviteCode)
                    }
                } else {
                    // Blocked members can't read offers, but can still remove
                    // their own membership document.
                    if ref.membership.status != .blocked {
                        let mine = try await env.offers.offers(dogId: ref.dogId)
                            .filter { $0.helperUid == profile.id }
                        for offer in mine {
                            try await env.offers.deleteOffer(dogId: ref.dogId, offerId: offer.id)
                        }
                    }
                    try await env.members.removeMember(dogId: ref.dogId, memberUid: profile.id)
                }
            }

            try await env.users.deleteUser(uid: profile.id)
            try await env.auth.deleteCurrentUser()
            return true
        } catch {
            deletionError = "Account deletion didn't complete. \(error.localizedDescription)"
            return false
        }
    }
}
