import AuthenticationServices
import SwiftUI

struct SignInView: View {
    @Bindable var session: SessionViewModel
    @Environment(\.colorScheme) private var colorScheme
    @State private var rawNonce = ""

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: 20) {
                Image(systemName: "pawprint.circle.fill")
                    .font(.system(size: 88))
                    .foregroundStyle(PawTheme.accent)
                    .accessibilityHidden(true)

                Text("Paws Circle")
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))

                Text("Coordinate care for your dog with the people you trust — while you're away, they've got it covered.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Spacer()

            VStack(spacing: 14) {
                if let error = session.signInError {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(PawTheme.uncovered)
                        .multilineTextAlignment(.center)
                }

                SignInWithAppleButton(.signIn) { request in
                    rawNonce = AppleSignInHelper.randomNonce()
                    request.requestedScopes = [.fullName]
                    request.nonce = AppleSignInHelper.sha256(rawNonce)
                } onCompletion: { result in
                    Task { await session.signIn(with: result, rawNonce: rawNonce) }
                }
                .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
                .frame(height: 52)
                .clipShape(RoundedRectangle(cornerRadius: PawTheme.corner, style: .continuous))

                HStack(spacing: 4) {
                    Text("By continuing you agree to the")
                    Link("EULA", destination: AppConfig.eulaURL)
                    Text("and")
                    Link("Privacy Policy", destination: AppConfig.privacyPolicyURL)
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 28)
        }
        .background(PawTheme.background)
    }
}

#Preview {
    SignInView(session: SessionViewModel(env: .mock()))
}
