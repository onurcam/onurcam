import SwiftUI

/// The care circle: owner, approved helpers, and (for the owner) pending
/// requests with approve/block. Every card leads with the trust signal.
struct CircleSection: View {
    @Bindable var viewModel: DogDetailViewModel
    @Binding var reportTarget: Membership?

    var body: some View {
        VStack(spacing: 10) {
            if let owner = viewModel.ownerMember {
                MemberCard(viewModel: viewModel, member: owner, reportTarget: $reportTarget)
            }

            if !viewModel.pendingHelpers.isEmpty {
                subheader(viewModel.isOwner ? "Waiting for your approval" : "Pending")
                ForEach(viewModel.pendingHelpers) { member in
                    MemberCard(viewModel: viewModel, member: member, reportTarget: $reportTarget)
                }
            }

            if !viewModel.approvedHelpers.isEmpty {
                subheader("Helpers")
                ForEach(viewModel.approvedHelpers) { member in
                    MemberCard(viewModel: viewModel, member: member, reportTarget: $reportTarget)
                }
            }

            if viewModel.isOwner && !viewModel.blockedHelpers.isEmpty {
                subheader("Blocked")
                ForEach(viewModel.blockedHelpers) { member in
                    MemberCard(viewModel: viewModel, member: member, reportTarget: $reportTarget)
                }
            }

            if viewModel.approvedHelpers.isEmpty && viewModel.pendingHelpers.isEmpty {
                EmptyStateView(
                    icon: "person.2.fill",
                    title: "No helpers yet",
                    message: viewModel.isOwner
                        ? "Share the invite so friends and family can join \(viewModel.dog.name)'s circle."
                        : "You're the first one here."
                )
            }
        }
    }

    private func subheader(_ text: String) -> some View {
        Text(text)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 4)
    }
}

private struct MemberCard: View {
    @Bindable var viewModel: DogDetailViewModel
    let member: Membership
    @Binding var reportTarget: Membership?

    private var isSelf: Bool { member.id == viewModel.currentUser.id }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                AvatarView(name: member.displayName, photoURL: member.photoURL, size: 46)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(member.displayName)
                            .font(.subheadline.weight(.semibold))
                        if isSelf {
                            Text("(you)")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    RelationshipBadge(membership: member)
                }
                Spacer()
                trailing
            }

            if viewModel.isOwner && member.status == .pending {
                HStack(spacing: 10) {
                    Button {
                        Task { await viewModel.approve(member) }
                    } label: {
                        Label("Approve", systemImage: "checkmark")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 38)
                    }
                    .background(PawTheme.covered.opacity(0.15), in: Capsule())
                    .foregroundStyle(PawTheme.covered)

                    Button {
                        Task { await viewModel.block(member) }
                    } label: {
                        Label("Block", systemImage: "hand.raised")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 38)
                    }
                    .background(PawTheme.uncovered.opacity(0.12), in: Capsule())
                    .foregroundStyle(PawTheme.uncovered)
                }
                .buttonStyle(.plain)
            }
        }
        .pawCard()
        .contextMenu {
            if !isSelf {
                Button {
                    reportTarget = member
                } label: {
                    Label("Report \(member.displayName)", systemImage: "flag")
                }
                Button(role: .destructive) {
                    Task { await viewModel.hideLocally(member) }
                } label: {
                    Label("Hide \(member.displayName)", systemImage: "eye.slash")
                }
                if viewModel.isOwner && member.role == .helper && member.status != .blocked {
                    Button(role: .destructive) {
                        Task { await viewModel.block(member) }
                    } label: {
                        Label("Block \(member.displayName)", systemImage: "hand.raised")
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var trailing: some View {
        switch member.status {
        case .pending:
            StatusBadge(text: "Pending", color: PawTheme.tentative)
        case .blocked:
            StatusBadge(text: "Blocked", color: PawTheme.uncovered)
        case .approved:
            EmptyView()
        }
    }
}
