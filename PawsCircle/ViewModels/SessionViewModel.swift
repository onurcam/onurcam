import AuthenticationServices
import Foundation
import Observation

/// An invite code awaiting the join flow, shaped for `sheet(item:)`.
struct PendingInvite: Identifiable, Equatable {
    let code: String
    var id: String { code }
}

/// Owns the top-level session state machine and deep-link routing.
@MainActor
@Observable
final class SessionViewModel {

    enum State {
        case loading
        case signedOut
        case needsProfile(uid: String)
        case active(UserProfile)
        case failed(String)
    }

    private let env: AppEnvironment

    var state: State = .loading
    /// Apple provides the name only on the very first authorization — carried
    /// into profile setup as a prefill.
    var prefillGivenName = ""
    var prefillFamilyName = ""
    /// Invite code arriving via Universal Link, presented once signed in.
    var pendingInvite: PendingInvite?
    var signInError: String?

    init(env: AppEnvironment) {
        self.env = env
    }

    var activeProfile: UserProfile? {
        if case .active(let profile) = state { return profile }
        return nil
    }

    /// Runs for the app's lifetime, re-routing on every auth change.
    func start() async {
        for await uid in env.auth.authStateStream() {
            await route(uid: uid)
        }
    }

    func retry() async {
        state = .loading
        await route(uid: env.auth.currentUserId)
    }

    private func route(uid: String?) async {
        guard let uid else {
            state = .signedOut
            return
        }
        do {
            if let profile = try await env.users.fetchUser(uid: uid) {
                state = .active(profile)
            } else {
                state = .needsProfile(uid: uid)
            }
        } catch {
            state = .failed("Couldn't load your profile. Check your connection and try again.")
        }
    }

    func signIn(with result: Result<ASAuthorization, Error>, rawNonce: String) async {
        signInError = nil
        switch result {
        case .failure(let error):
            // User-cancelled sign-in isn't an error worth surfacing.
            if (error as? ASAuthorizationError)?.code != .canceled {
                signInError = error.localizedDescription
            }
        case .success(let authorization):
            do {
                let credential = try AppleSignInHelper.credential(from: authorization)
                if let name = credential.fullName {
                    prefillGivenName = name.givenName ?? ""
                    prefillFamilyName = name.familyName ?? ""
                }
                _ = try await env.auth.signIn(appleIDToken: credential.idToken, rawNonce: rawNonce)
                // authStateStream routes to needsProfile/active from here.
            } catch {
                signInError = error.localizedDescription
            }
        }
    }

    /// Called by profile setup / settings after a successful save.
    func profileUpdated(_ profile: UserProfile) {
        state = .active(profile)
    }

    func handle(url: URL) {
        if let code = DeepLink.inviteCode(from: url) {
            pendingInvite = PendingInvite(code: code)
        }
    }

    func signOut() {
        try? env.auth.signOut()
    }
}
