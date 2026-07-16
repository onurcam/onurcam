import SwiftUI

struct HomeView: View {
    let env: AppEnvironment
    @Bindable var session: SessionViewModel
    let profile: UserProfile

    @State private var viewModel: HomeViewModel
    @State private var showDogEditor = false
    @State private var showJoinFlow = false
    @State private var showSettings = false

    init(env: AppEnvironment, session: SessionViewModel, profile: UserProfile) {
        self.env = env
        self.session = session
        self.profile = profile
        _viewModel = State(initialValue: HomeViewModel(env: env))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: PawTheme.spacing) {
                    if let error = viewModel.errorMessage {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(PawTheme.uncovered)
                            .frame(maxWidth: .infinity)
                            .pawCard()
                    }

                    if viewModel.isLoading {
                        ProgressView()
                            .padding(.top, 80)
                    } else if viewModel.items.isEmpty && viewModel.hasLoaded {
                        EmptyStateView(
                            icon: "pawprint.fill",
                            title: "No dogs yet",
                            message: "Add your dog to build their care circle, or join a friend's circle with the code they shared."
                        )
                    } else {
                        ForEach(viewModel.items) { item in
                            NavigationLink(value: item.dog) {
                                DogCardView(item: item)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, PawTheme.spacing)
                .padding(.top, 8)
                .padding(.bottom, 140)
            }
            .background(PawTheme.background)
            .navigationTitle("Paws Circle")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Settings")
                }
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 10) {
                    Button {
                        showDogEditor = true
                    } label: {
                        Label("Add a dog", systemImage: "plus")
                    }
                    .buttonStyle(PawPrimaryButtonStyle())

                    Button {
                        showJoinFlow = true
                    } label: {
                        Label("Join with a code", systemImage: "person.badge.key")
                    }
                    .buttonStyle(PawSecondaryButtonStyle())
                }
                .padding(.horizontal, PawTheme.spacing)
                .padding(.bottom, 8)
                .background(.ultraThinMaterial)
            }
            .navigationDestination(for: Dog.self) { dog in
                DogDetailView(env: env, user: profile, dog: dog)
            }
            .task { await viewModel.load(uid: profile.id) }
            .refreshable { await viewModel.load(uid: profile.id) }
            .sheet(isPresented: $showDogEditor, onDismiss: reload) {
                DogEditorView(env: env, owner: profile, existing: nil) { _ in }
            }
            .sheet(isPresented: $showJoinFlow, onDismiss: reload) {
                JoinFlowView(env: env, user: profile, initialCode: nil)
            }
            .sheet(item: $session.pendingInvite, onDismiss: reload) { pending in
                JoinFlowView(env: env, user: profile, initialCode: pending.code)
            }
            .sheet(isPresented: $showSettings) {
                SettingsView(env: env, session: session, profile: profile)
            }
        }
    }

    private func reload() {
        Task { await viewModel.load(uid: profile.id) }
    }
}

#Preview {
    HomeView(env: .mock(), session: SessionViewModel(env: .mock()), profile: MockServices.sampleOwner)
}
