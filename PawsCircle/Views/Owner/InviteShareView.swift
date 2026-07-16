import SwiftUI
import UIKit

/// Owner's invite screen: short code, Universal Link, native share sheet.
struct InviteShareView: View {
    @Environment(\.dismiss) private var dismiss
    let dog: Dog

    private var inviteURL: URL {
        AppConfig.inviteURL(code: dog.inviteCode)
    }

    private var shareMessage: String {
        "Help look after \(dog.name)! Join \(dog.name)'s care circle on Paws Circle: \(inviteURL.absoluteString) — or open the app and enter code \(dog.inviteCode)."
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 28) {
                VStack(spacing: 8) {
                    Image(systemName: "envelope.open.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(PawTheme.accent)
                        .accessibilityHidden(true)
                    Text("Invite people you trust")
                        .font(.system(.title2, design: .rounded, weight: .bold))
                    Text("Anyone with this link or code can ask to join \(dog.name)'s circle. You approve every helper before they're in.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 24)

                VStack(spacing: 6) {
                    Text("Invite code")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                    Text(dog.inviteCode)
                        .font(.system(size: 40, weight: .bold, design: .monospaced))
                        .kerning(6)
                        .accessibilityLabel("Invite code \(dog.inviteCode.map(String.init).joined(separator: " "))")
                }
                .frame(maxWidth: .infinity)
                .pawCard()

                VStack(spacing: 10) {
                    ShareLink(item: inviteURL, message: Text(shareMessage)) {
                        Label("Share invite", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(PawPrimaryButtonStyle())

                    Button {
                        UIPasteboard.general.string = shareMessage
                    } label: {
                        Label("Copy invite message", systemImage: "doc.on.doc")
                    }
                    .buttonStyle(PawSecondaryButtonStyle())
                }

                Spacer()
            }
            .padding(.horizontal, PawTheme.spacing)
            .background(PawTheme.background)
            .navigationTitle("Invite")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    InviteShareView(dog: MockServices.sampleDog)
}
