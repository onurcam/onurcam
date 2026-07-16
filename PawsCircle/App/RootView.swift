import SwiftUI

/// Routes between the top-level session states.
struct RootView: View {
    let env: AppEnvironment
    @Bindable var session: SessionViewModel

    var body: some View {
        switch session.state {
        case .loading:
            splash

        case .failed(let message):
            VStack(spacing: PawTheme.spacing) {
                EmptyStateView(
                    icon: "wifi.exclamationmark",
                    title: "Something went wrong",
                    message: message
                )
                Button("Try again") {
                    Task { await session.retry() }
                }
                .buttonStyle(PawPrimaryButtonStyle())
                .padding(.horizontal, 32)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(PawTheme.background)

        case .signedOut:
            SignInView(session: session)

        case .needsProfile(let uid):
            ProfileSetupView(
                env: env,
                uid: uid,
                prefillName: session.prefillGivenName,
                prefillSurname: session.prefillFamilyName
            ) { profile in
                session.profileUpdated(profile)
            }

        case .active(let profile):
            HomeView(env: env, session: session, profile: profile)
        }
    }

    private var splash: some View {
        VStack(spacing: 12) {
            Image(systemName: "pawprint.circle.fill")
                .font(.system(size: 72))
                .foregroundStyle(PawTheme.accent)
            ProgressView()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PawTheme.background)
    }
}
