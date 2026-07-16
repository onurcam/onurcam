import SwiftUI

/// Join a dog's circle: enter/resolve a code, answer "How do you know {dog}?",
/// then join as a pending helper. Reached from a Universal Link or manually.
struct JoinFlowView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: JoinFlowViewModel

    init(env: AppEnvironment, user: UserProfile, initialCode: String?) {
        _viewModel = State(initialValue: JoinFlowViewModel(env: env, user: user, initialCode: initialCode))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    switch viewModel.step {
                    case .enterCode:
                        codeEntry
                    case .resolving:
                        ProgressView("Finding the dog…")
                            .padding(.top, 80)
                    case .relationship(let invite):
                        RelationshipPickerView(viewModel: viewModel, invite: invite)
                    case .joining(let invite):
                        ProgressView("Joining \(invite.dogName)'s circle…")
                            .padding(.top, 80)
                    case .joined(let invite):
                        joined(invite)
                    case .alreadyMember(let invite):
                        alreadyMember(invite)
                    }
                }
                .padding(.horizontal, PawTheme.spacing)
                .padding(.vertical, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(PawTheme.background)
            .navigationTitle("Join a circle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
            .task {
                if viewModel.autoResolve {
                    await viewModel.resolve()
                }
            }
        }
    }

    private var codeEntry: some View {
        VStack(spacing: 20) {
            Image(systemName: "person.badge.key.fill")
                .font(.system(size: 44))
                .foregroundStyle(PawTheme.accent)
                .accessibilityHidden(true)

            Text("Enter the invite code")
                .font(.system(.title2, design: .rounded, weight: .bold))
            Text("The dog's owner shared a short code or link with you.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            TextField("e.g. K7MRPQ", text: $viewModel.codeInput)
                .font(.system(size: 28, weight: .semibold, design: .monospaced))
                .multilineTextAlignment(.center)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .pawCard()
                .accessibilityLabel("Invite code")

            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(PawTheme.uncovered)
                    .multilineTextAlignment(.center)
            }

            Button("Continue") {
                Task { await viewModel.resolve() }
            }
            .buttonStyle(PawPrimaryButtonStyle())
            .disabled(viewModel.codeInput.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }

    private func joined(_ invite: Invite) -> some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(PawTheme.covered)
                .accessibilityHidden(true)
            Text("You're in — almost!")
                .font(.system(.title2, design: .rounded, weight: .bold))
            Text("You've asked to join \(invite.dogName)'s circle. Once the owner approves you, you can offer dates and see the full care schedule.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Done") { dismiss() }
                .buttonStyle(PawPrimaryButtonStyle())
        }
        .padding(.top, 40)
    }

    private func alreadyMember(_ invite: Invite) -> some View {
        VStack(spacing: 20) {
            Image(systemName: "pawprint.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(PawTheme.accent)
                .accessibilityHidden(true)
            Text("You're already in \(invite.dogName)'s circle")
                .font(.system(.title2, design: .rounded, weight: .bold))
                .multilineTextAlignment(.center)
            Text("Find \(invite.dogName) on your home screen.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("Done") { dismiss() }
                .buttonStyle(PawPrimaryButtonStyle())
        }
        .padding(.top, 40)
    }
}

/// "How do you know {dogName}?" — the app's core trust signal.
struct RelationshipPickerView: View {
    @Bindable var viewModel: JoinFlowViewModel
    let invite: Invite

    var body: some View {
        VStack(spacing: 20) {
            Text("How do you know \(invite.dogName)?")
                .font(.system(.title2, design: .rounded, weight: .bold))
                .multilineTextAlignment(.center)
            Text("This is shown to the owner so they know who's offering to help.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            VStack(spacing: 10) {
                ForEach(Relationship.helperChoices) { option in
                    Button {
                        viewModel.selectedRelationship = option
                    } label: {
                        HStack {
                            Text(option.pickerLabel)
                                .font(.body.weight(.medium))
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: viewModel.selectedRelationship == option
                                  ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(viewModel.selectedRelationship == option
                                                 ? PawTheme.accent : Color.secondary)
                        }
                        .padding(PawTheme.spacing)
                        .background(
                            RoundedRectangle(cornerRadius: PawTheme.smallCorner, style: .continuous)
                                .fill(PawTheme.card)
                                .strokeBorder(
                                    viewModel.selectedRelationship == option ? PawTheme.accent : .clear,
                                    lineWidth: 1.5
                                )
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(viewModel.selectedRelationship == option ? .isSelected : [])
                }
            }

            if viewModel.selectedRelationship == .other {
                TextField("Tell the owner how you know \(invite.dogName)", text: $viewModel.relationshipNote, axis: .vertical)
                    .lineLimit(2...4)
                    .pawCard()
            }

            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(PawTheme.uncovered)
                    .multilineTextAlignment(.center)
            }

            Button("Ask to join \(invite.dogName)'s circle") {
                Task { _ = await viewModel.join() }
            }
            .buttonStyle(PawPrimaryButtonStyle())
            .disabled(!viewModel.canJoin)
        }
    }
}

#Preview {
    JoinFlowView(env: .mock(), user: MockServices.sampleOwner, initialCode: nil)
}
