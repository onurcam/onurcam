import SwiftUI

/// Report a member — creates a write-only report the operator reviews.
struct ReportSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: DogDetailViewModel
    let member: Membership

    @State private var reason = ""
    @State private var isSubmitting = false
    @State private var submitted = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if submitted {
                    EmptyStateView(
                        icon: "checkmark.seal.fill",
                        title: "Report sent",
                        message: "Thanks — we'll take a look. You can also hide \(member.displayName) from your view via their card."
                    )
                    Button("Done") { dismiss() }
                        .buttonStyle(PawPrimaryButtonStyle())
                } else {
                    Text("Tell us what's wrong with \(member.displayName)'s behaviour in this circle.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    TextField("What happened?", text: $reason, axis: .vertical)
                        .lineLimit(4...8)
                        .pawCard()

                    Button {
                        isSubmitting = true
                        Task {
                            if await viewModel.report(member, reason: reason.trimmingCharacters(in: .whitespacesAndNewlines)) {
                                submitted = true
                            }
                            isSubmitting = false
                        }
                    } label: {
                        if isSubmitting {
                            ProgressView().tint(.white)
                        } else {
                            Text("Send report")
                        }
                    }
                    .buttonStyle(PawPrimaryButtonStyle())
                    .disabled(reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSubmitting)
                }
                Spacer()
            }
            .padding(PawTheme.spacing)
            .background(PawTheme.background)
            .navigationTitle("Report")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
