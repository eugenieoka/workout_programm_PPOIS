import SwiftUI

struct OneRepMaxListView: View {
    private let client: WorkoutClientProtocol
    private let profile: UserProfile
    @State private var viewModel: OneRepMaxViewModel
    @State private var editorRoute: OneRepMaxEditorRoute?
    @State private var pendingDeletion: OneRepMax?

    init(profile: UserProfile, client: WorkoutClientProtocol) {
        self.profile = profile
        self.client = client
        _viewModel = State(
            initialValue: OneRepMaxViewModel(profileId: profile.id, client: client)
        )
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        Group {
            if viewModel.maxes.isEmpty {
                if viewModel.isLoading {
                    ProgressView()
                } else {
                    ContentUnavailableView {
                        Label(WorkoutStrings.noOneRepMaxesTitle, systemImage: "dumbbell")
                    } description: {
                        Text(WorkoutStrings.noOneRepMaxesDescription)
                    } actions: {
                        Button(WorkoutStrings.addOneRepMax) {
                            editorRoute = OneRepMaxEditorRoute(existing: nil)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
            } else {
                maxesList
            }
        }
        .navigationTitle(WorkoutStrings.oneRepMaxTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    editorRoute = OneRepMaxEditorRoute(existing: nil)
                } label: {
                    Label(WorkoutStrings.addOneRepMax, systemImage: "plus")
                }
            }
        }
        .sheet(item: $editorRoute) { route in
            OneRepMaxEditorView(
                profileId: viewModel.profileId,
                existing: route.existing,
                exercises: viewModel.exercises,
                usedExerciseIds: viewModel.usedExerciseIds,
                client: client
            ) {
                Task { await viewModel.load() }
            }
        }
        .confirmationDialog(
            WorkoutStrings.deleteOneRepMaxTitle,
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
        ) { entry in
            Button(WorkoutStrings.delete, role: .destructive) {
                Task { await viewModel.remove(exerciseId: entry.exerciseId) }
            }
            Button(WorkoutStrings.cancel, role: .cancel) {}
        }
        .errorAlert($viewModel.errorMessage)
        .task { await viewModel.load() }
    }

    private var maxesList: some View {
        List {
            Section {
                ForEach(viewModel.maxes) { entry in
                    Button {
                        editorRoute = OneRepMaxEditorRoute(existing: entry)
                    } label: {
                        LabeledContent(
                            ExerciseCatalog.localizedName(for: entry.exerciseName)
                        ) {
                            Text(WorkoutFormat.weightKg(entry.weightKg))
                        }
                    }
                    .buttonStyle(.plain)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            pendingDeletion = entry
                        } label: {
                            Label(WorkoutStrings.delete, systemImage: "trash")
                        }
                    }
                }
            } footer: {
                Text(WorkoutStrings.approximateWeightPreviewNote)
            }
        }
        .refreshable { await viewModel.load() }
    }
}

private struct OneRepMaxEditorRoute: Identifiable {
    let id = UUID()
    let existing: OneRepMax?
}
