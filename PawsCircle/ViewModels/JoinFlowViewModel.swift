import Foundation
import Observation

/// Join-a-circle state machine: code entry → resolve → relationship → pending member.
/// Reached from a Universal Link or "Join with a code" — both paths land here.
@MainActor
@Observable
final class JoinFlowViewModel {

    enum Step: Equatable {
        case enterCode
        case resolving
        case relationship(Invite)
        case joining(Invite)
        case joined(Invite)
        case alreadyMember(Invite)
    }

    private let env: AppEnvironment
    private let user: UserProfile

    var step: Step = .enterCode
    var codeInput: String
    var selectedRelationship: Relationship?
    var relationshipNote = ""
    var errorMessage: String?

    /// When arriving via deep link the code is known — resolve immediately.
    let autoResolve: Bool

    init(env: AppEnvironment, user: UserProfile, initialCode: String? = nil) {
        self.env = env
        self.user = user
        self.codeInput = initialCode ?? ""
        self.autoResolve = initialCode != nil
    }

    var canJoin: Bool {
        guard let relationship = selectedRelationship else { return false }
        if relationship == .other {
            return !relationshipNote.trimmingCharacters(in: .whitespaces).isEmpty
        }
        return true
    }

    func resolve() async {
        let code = InviteCode.normalise(codeInput)
        guard !code.isEmpty else {
            errorMessage = "Enter the invite code you were given."
            return
        }
        step = .resolving
        errorMessage = nil
        do {
            guard let invite = try await env.dogs.fetchInvite(code: code) else {
                errorMessage = "That code didn't match any dog. Double-check it with the owner."
                step = .enterCode
                return
            }
            if try await env.members.membership(dogId: invite.dogId, uid: user.id) != nil {
                step = .alreadyMember(invite)
                return
            }
            step = .relationship(invite)
        } catch {
            errorMessage = "Couldn't check that code. \(error.localizedDescription)"
            step = .enterCode
        }
    }

    func join() async -> Bool {
        guard case .relationship(let invite) = step,
              let relationship = selectedRelationship
        else { return false }

        step = .joining(invite)
        errorMessage = nil
        let note = relationshipNote.trimmingCharacters(in: .whitespaces)
        let membership = Membership(
            id: user.id,
            uid: user.id,
            role: .helper,
            relationship: relationship,
            relationshipNote: relationship == .other && !note.isEmpty ? note : nil,
            status: .pending,
            displayName: user.fullName,
            photoURL: user.photoURL,
            inviteCode: invite.code,
            joinedAt: .now
        )
        do {
            try await env.members.join(dogId: invite.dogId, membership: membership)
            step = .joined(invite)
            return true
        } catch {
            errorMessage = "Couldn't join \(invite.dogName)'s circle. \(error.localizedDescription)"
            step = .relationship(invite)
            return false
        }
    }
}
