import SwiftUI

/// Create or edit a dog: name, photo, breed, care notes.
struct DogEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: DogEditorViewModel
    private let onSaved: (Dog) -> Void

    init(env: AppEnvironment, owner: UserProfile, existing: Dog?, onSaved: @escaping (Dog) -> Void) {
        _viewModel = State(initialValue: DogEditorViewModel(env: env, owner: owner, existing: existing))
        self.onSaved = onSaved
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    PhotoPickerField(
                        label: "Choose a photo of your dog",
                        photoData: $viewModel.photoData,
                        existingURL: viewModel.existingPhotoURL,
                        shape: .rounded,
                        size: 160
                    )
                    .padding(.top, 16)

                    VStack(spacing: 12) {
                        TextField("Dog's name", text: $viewModel.name)
                            .font(.body)
                        Divider()
                        TextField("Breed (optional)", text: $viewModel.breed)
                            .font(.body)
                    }
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .pawCard()

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Care notes")
                            .font(.headline)
                            .fontDesign(.rounded)
                        Text("Feeding, walks, medication, vet contact — everything a helper needs to know.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        TextField("e.g. Two meals a day, morning walk, vet is Dr Lee…",
                                  text: $viewModel.careNotes, axis: .vertical)
                            .lineLimit(4...10)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .pawCard()

                    if let error = viewModel.errorMessage {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(PawTheme.uncovered)
                            .multilineTextAlignment(.center)
                    }

                    Button {
                        Task {
                            if let dog = await viewModel.save() {
                                onSaved(dog)
                                dismiss()
                            }
                        }
                    } label: {
                        if viewModel.isSaving {
                            ProgressView().tint(.white)
                        } else {
                            Text(viewModel.isEditing ? "Save changes" : "Add \(viewModel.name.isEmpty ? "dog" : viewModel.name)")
                        }
                    }
                    .buttonStyle(PawPrimaryButtonStyle())
                    .disabled(!viewModel.canSave)
                }
                .padding(.horizontal, PawTheme.spacing)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(PawTheme.background)
            .navigationTitle(viewModel.isEditing ? "Edit dog" : "Add a dog")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    DogEditorView(env: .mock(), owner: MockServices.sampleOwner, existing: nil) { _ in }
}
