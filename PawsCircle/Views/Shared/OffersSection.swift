import SwiftUI

/// Date offers under the schedule: owners confirm or decline, helpers can
/// withdraw their own.
struct OffersSection: View {
    @Bindable var viewModel: DogDetailViewModel

    private var offers: [CareOffer] { viewModel.visibleOffers }

    var body: some View {
        if !offers.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Offers")
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .padding(.top, 6)

                ForEach(offers) { offer in
                    OfferRow(viewModel: viewModel, offer: offer)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct OfferRow: View {
    @Bindable var viewModel: DogDetailViewModel
    let offer: CareOffer

    private var isMine: Bool { offer.helperUid == viewModel.currentUser.id }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                AvatarView(
                    name: viewModel.helperName(for: offer),
                    photoURL: viewModel.member(uid: offer.helperUid)?.photoURL,
                    size: 38
                )
                VStack(alignment: .leading, spacing: 2) {
                    Text(isMine ? "You" : viewModel.helperName(for: offer))
                        .font(.subheadline.weight(.semibold))
                    Text(PawFormat.range(offer.startDate, offer.endDate))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                statusBadge
            }

            if viewModel.isOwner && offer.status == .offered {
                HStack(spacing: 10) {
                    Button {
                        Task { await viewModel.confirm(offer) }
                    } label: {
                        Label("Confirm", systemImage: "checkmark")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 38)
                    }
                    .background(PawTheme.covered.opacity(0.15), in: Capsule())
                    .foregroundStyle(PawTheme.covered)

                    Button {
                        Task { await viewModel.decline(offer) }
                    } label: {
                        Label("Decline", systemImage: "xmark")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 38)
                    }
                    .background(PawTheme.uncovered.opacity(0.12), in: Capsule())
                    .foregroundStyle(PawTheme.uncovered)
                }
                .buttonStyle(.plain)
            } else if isMine && offer.status != .declined {
                Button("Withdraw offer", role: .destructive) {
                    Task { await viewModel.withdrawOffer(offer) }
                }
                .font(.footnote.weight(.medium))
            }
        }
        .pawCard()
    }

    private var statusBadge: StatusBadge {
        switch offer.status {
        case .offered: StatusBadge(text: "Offered", color: PawTheme.tentative)
        case .confirmed: StatusBadge(text: "Confirmed", color: PawTheme.covered)
        case .declined: StatusBadge(text: "Declined", color: .secondary)
        }
    }
}
