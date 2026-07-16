import AuthenticationServices
import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    let env: AppEnvironment
    @Bindable var session: SessionViewModel

    @State private var viewModel: SettingsViewModel
    @State private var showProfileEditor = false
    @State private var showDeleteFlow = false
    @State private var deletionNonce = ""

    init(env: AppEnvironment, session: SessionViewModel, profile: UserProfile) {
        self.env = env
        self.session = session
        _viewModel = State(initialValue: SettingsViewModel(env: env, profile: profile))
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        showProfileEditor = true
                    } label: {
                        HStack(spacing: 12) {
                            AvatarView(name: viewModel.profile.fullName, photoURL: viewModel.profile.photoURL, size: 52)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(viewModel.profile.fullName)
                                    .font(.headline)
                                    .fontDesign(.rounded)
                                    .foregroundStyle(.primary)
                                Text("Edit profile")
                                    .font(.footnote)
                                    .foregroundStyle(PawTheme.accent)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .buttonStyle(.plain)
                }

                Section("Legal") {
                    Link(destination: AppConfig.eulaURL) {
                        Label("Terms of use (EULA)", systemImage: "doc.text")
                    }
                    Link(destination: AppConfig.privacyPolicyURL) {
                        Label("Privacy policy", systemImage: "hand.raised")
                    }
                }

                Section {
                    Button {
                        viewModel.signOut()
                        dismiss()
                    } label: {
                        Label("Sign out", systemImage: "rectangle.portrait.and.arrow.right")
                    }

                    Button(role: .destructive) {
                        showDeleteFlow = true
                    } label: {
                        Label("Delete account", systemImage: "trash")
                            .foregroundStyle(PawTheme.uncovered)
                    }
                } footer: {
                    Text("Deleting your account removes your profile, your dogs and their circles, and your memberships and offers. This can't be undone.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showProfileEditor) {
                NavigationStack {
                    ProfileSetupView(env: env, uid: viewModel.profile.id, existing: viewModel.profile) { updated in
                        viewModel.profile = updated
                        session.profileUpdated(updated)
                        showProfileEditor = false
                    }
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Cancel") { showProfileEditor = false }
                        }
                    }
                }
            }
            .sheet(isPresented: $showDeleteFlow) {
                deleteFlow
            }
        }
    }

    /// Deletion requires a fresh Apple credential: explain, re-auth, delete.
    private var deleteFlow: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(PawTheme.uncovered)
                    .padding(.top, 24)
                    .accessibilityHidden(true)

                Text("Delete your account?")
                    .font(.system(.title2, design: .rounded, weight: .bold))

                Text("This permanently deletes your profile, any dogs you own (including their circles and schedules), and your memberships and offers in other circles.\n\nTo confirm, sign in with Apple one more time.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                if let error = viewModel.deletionError {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(PawTheme.uncovered)
                        .multilineTextAlignment(.center)
                }

                if viewModel.isDeleting {
                    ProgressView("Deleting your account…")
                        .padding(.top, 8)
                } else {
                    SignInWithAppleButton(.continue) { request in
                        deletionNonce = AppleSignInHelper.randomNonce()
                        request.requestedScopes = []
                        request.nonce = AppleSignInHelper.sha256(deletionNonce)
                    } onCompletion: { result in
                        Task {
                            if await viewModel.deleteAccount(with: result, rawNonce: deletionNonce) {
                                showDeleteFlow = false
                                dismiss()
                                // The auth state stream routes to the sign-in screen.
                            }
                        }
                    }
                    .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
                    .frame(height: 52)
                    .clipShape(RoundedRectangle(cornerRadius: PawTheme.corner, style: .continuous))
                }

                Spacer()
            }
            .padding(.horizontal, 24)
            .background(PawTheme.background)
            .navigationTitle("Delete account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { showDeleteFlow = false }
                        .disabled(viewModel.isDeleting)
                }
            }
            .interactiveDismissDisabled(viewModel.isDeleting)
        }
    }
}

#Preview {
    SettingsView(env: .mock(), session: SessionViewModel(env: .mock()), profile: MockServices.sampleOwner)
}
