import SwiftUI

/// Everything about one dog: hero photo, care notes, the rota, offers, circle.
struct DogDetailView: View {
    @Environment(\.dismiss) private var dismiss
    private let env: AppEnvironment
    @State private var viewModel: DogDetailViewModel

    @State private var showInvite = false
    @State private var showPeriods = false
    @State private var showEditor = false
    @State private var showOfferDates = false
    @State private var reportTarget: Membership?

    init(env: AppEnvironment, user: UserProfile, dog: Dog) {
        self.env = env
        _viewModel = State(initialValue: DogDetailViewModel(env: env, currentUser: user, dog: dog))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: PawTheme.spacing) {
                hero

                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(PawTheme.uncovered)
                        .frame(maxWidth: .infinity)
                        .pawCard()
                }

                actionRow
                careNotes

                sectionHeader("Schedule")
                ScheduleView(periods: viewModel.periods, offers: viewModel.visibleOffers.filter { $0.status != .declined })

                OffersSection(viewModel: viewModel)

                sectionHeader("Circle")
                CircleSection(viewModel: viewModel, reportTarget: $reportTarget)
            }
            .padding(.horizontal, PawTheme.spacing)
            .padding(.bottom, 32)
        }
        .background(PawTheme.background)
        .navigationTitle(viewModel.dog.name)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
        .sheet(isPresented: $showInvite) {
            InviteShareView(dog: viewModel.dog)
        }
        .sheet(isPresented: $showPeriods) {
            CarePeriodsView(viewModel: viewModel)
        }
        .sheet(isPresented: $showEditor) {
            DogEditorView(env: env, owner: viewModel.currentUser, existing: viewModel.dog) { updated in
                viewModel.updateDog(updated)
            }
        }
        .sheet(isPresented: $showOfferDates) {
            OfferDatesView(viewModel: viewModel)
        }
        .sheet(item: $reportTarget) { member in
            ReportSheet(viewModel: viewModel, member: member)
        }
    }

    private var hero: some View {
        VStack(spacing: 10) {
            DogPhotoView(dog: viewModel.dog, height: 240)
            if let breed = viewModel.dog.breed, !breed.isEmpty {
                Text(breed)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.top, 4)
    }

    @ViewBuilder
    private var actionRow: some View {
        if viewModel.isOwner {
            HStack(spacing: 10) {
                actionButton("Invite", icon: "envelope.fill") { showInvite = true }
                actionButton("Care periods", icon: "calendar.badge.plus") { showPeriods = true }
                actionButton("Edit", icon: "pencil") { showEditor = true }
            }
        } else if viewModel.myMembership != nil {
            Button {
                showOfferDates = true
            } label: {
                Label("Offer to help with dates", systemImage: "hand.raised.fill")
            }
            .buttonStyle(PawPrimaryButtonStyle())
        }
    }

    private func actionButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.body.weight(.semibold))
                Text(title)
                    .font(.caption.weight(.medium))
                    .fontDesign(.rounded)
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(PawTheme.card, in: RoundedRectangle(cornerRadius: PawTheme.smallCorner, style: .continuous))
            .foregroundStyle(PawTheme.accent)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var careNotes: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Care notes", systemImage: "heart.text.square.fill")
                .font(.headline)
                .fontDesign(.rounded)
            if let notes = viewModel.dog.careNotes, !notes.isEmpty {
                Text(notes)
                    .font(.subheadline)
                    .foregroundStyle(.primary.opacity(0.85))
            } else {
                Text(viewModel.isOwner
                     ? "Add feeding, walks, medication and vet details so helpers know what \(viewModel.dog.name) needs."
                     : "The owner hasn't added care notes yet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .pawCard()
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.system(.title3, design: .rounded, weight: .bold))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 6)
    }
}

#Preview {
    NavigationStack {
        DogDetailView(env: .mock(), user: MockServices.sampleOwner, dog: MockServices.sampleDog)
    }
}
