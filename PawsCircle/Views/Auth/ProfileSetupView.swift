import SwiftUI

/// First-run profile creation, also reused for editing from Settings.
struct ProfileSetupView: View {
    @State private var viewModel: ProfileSetupViewModel
    private let onSaved: (UserProfile) -> Void

    init(
        env: AppEnvironment,
        uid: String,
        existing: UserProfile? = nil,
        prefillName: String = "",
        prefillSurname: String = "",
        onSaved: @escaping (UserProfile) -> Void
    ) {
        _viewModel = State(initialValue: ProfileSetupViewModel(
            env: env,
            uid: uid,
            existing: existing,
            prefillName: prefillName,
            prefillSurname: prefillSurname
        ))
        self.onSaved = onSaved
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Text(viewModel.isEditing ? "Edit your profile" : "Nice to meet you")
                        .font(.system(.title, design: .rounded, weight: .bold))
                    Text(viewModel.isEditing
                         ? "Update how your circle sees you."
                         : "Tell your circle who you are — a photo helps everyone recognise you.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 32)

                PhotoPickerField(
                    label: "Choose a profile photo",
                    photoData: $viewModel.photoData,
                    existingURL: viewModel.existingPhotoURL,
                    shape: .circle
                )

                VStack(spacing: 12) {
                    TextField("First name", text: $viewModel.name)
                        .textContentType(.givenName)
                    TextField("Surname", text: $viewModel.surname)
                        .textContentType(.familyName)
                }
                .textFieldStyle(.plain)
                .font(.body)
                .padding(.horizontal, 4)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .pawCard()

                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(PawTheme.uncovered)
                        .multilineTextAlignment(.center)
                }

                Button {
                    Task {
                        if let profile = await viewModel.save() {
                            onSaved(profile)
                        }
                    }
                } label: {
                    if viewModel.isSaving {
                        ProgressView().tint(.white)
                    } else {
                        Text(viewModel.isEditing ? "Save" : "Continue")
                    }
                }
                .buttonStyle(PawPrimaryButtonStyle())
                .disabled(!viewModel.canSave)
            }
            .padding(.horizontal, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(PawTheme.background)
    }
}

#Preview {
    ProfileSetupView(env: .mock(), uid: "preview-uid") { _ in }
}
