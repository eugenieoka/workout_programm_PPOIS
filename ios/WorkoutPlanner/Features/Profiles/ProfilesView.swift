import SwiftUI

struct ProfilesView: View {
    private let client: WorkoutClientProtocol
    private let session: SessionStore
    @State private var viewModel: ProfilesViewModel
    @State private var isCreating = false
    @State private var pendingDeletion: UserProfile?

    init(client: WorkoutClientProtocol, session: SessionStore) {
        self.client = client
        self.session = session
        _viewModel = State(initialValue: ProfilesViewModel(client: client, session: session))
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        Group {
            if viewModel.profiles.isEmpty {
                ContentUnavailableView {
                    Label(WorkoutStrings.noProfilesTitle, systemImage: "person.2")
                } description: {
                    Text(WorkoutStrings.noProfilesDescription)
                } actions: {
                    Button(WorkoutStrings.createProfile) {
                        isCreating = true
                    }
                    .buttonStyle(.borderedProminent)
                }
            } else {
                profilesList
            }
        }
        .navigationTitle(WorkoutStrings.tabProfiles)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    isCreating = true
                } label: {
                    Label(WorkoutStrings.createProfile, systemImage: "plus")
                }
            }
        }
        .navigationDestination(isPresented: $isCreating) {
            ProfileEditorView(profile: nil, client: client, session: session)
        }
        .confirmationDialog(
            WorkoutStrings.deleteProfileTitle,
            isPresented: Binding(
                get: { pendingDeletion != nil },
                set: { isPresented in
                    if !isPresented {
                        pendingDeletion = nil
                    }
                }
            ),
            titleVisibility: .visible,
            presenting: pendingDeletion
        ) { profile in
            Button(WorkoutStrings.delete, role: .destructive) {
                Task { _ = await viewModel.delete(profile) }
            }
            Button(WorkoutStrings.cancel, role: .cancel) {}
        } message: { _ in
            Text(WorkoutStrings.deleteProfileMessage)
        }
        .errorAlert($viewModel.errorMessage)
        .refreshable { await viewModel.loadProfiles() }
        .task { await viewModel.loadIfNeeded() }
    }

    private var profilesList: some View {
        List {
            ForEach(viewModel.profiles) { profile in
                NavigationLink {
                    ProfileDetailView(profileId: profile.id, client: client, session: session)
                } label: {
                    profileRow(profile)
                }
                .swipeActions(edge: .leading, allowsFullSwipe: false) {
                    if viewModel.selectedProfileId != profile.id {
                        Button {
                            viewModel.select(profile)
                        } label: {
                            Label(WorkoutStrings.currentProfile, systemImage: "checkmark.circle")
                        }
                        .tint(.accentColor)
                    }
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) {
                        pendingDeletion = profile
                    } label: {
                        Label(WorkoutStrings.delete, systemImage: "trash")
                    }
                }
            }
        }
    }

    private func profileRow(_ profile: UserProfile) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(profile.name)
                    .font(.headline)
                Text(
                    "\(WorkoutStrings.ageLabel(profile.ageYears)) · \(WorkoutStrings.goalLabel(profile.goal)) · \(WorkoutStrings.frequencyLabel(profile.frequency))"
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            Spacer()
            if viewModel.selectedProfileId == profile.id {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.tint)
                    .accessibilityLabel(WorkoutStrings.currentProfile)
            }
        }
    }
}
