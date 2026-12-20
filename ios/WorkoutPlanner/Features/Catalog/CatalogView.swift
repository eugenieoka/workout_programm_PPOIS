import SwiftUI

struct CatalogView: View {
    private let client: WorkoutClientProtocol
    private let session: SessionStore
    @State private var viewModel: CatalogViewModel
    @State private var isShowingFilters = false

    init(client: WorkoutClientProtocol, session: SessionStore) {
        self.client = client
        self.session = session
        _viewModel = State(initialValue: CatalogViewModel(client: client))
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        content
            .navigationTitle(WorkoutStrings.tabCatalog)
            .searchable(
                text: $viewModel.searchText,
                prompt: WorkoutStrings.catalogSearchPrompt
            )
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        isShowingFilters = true
                    } label: {
                        Label(
                            WorkoutStrings.filtersTitle,
                            systemImage: viewModel.hasActiveFilters
                                ? "line.3.horizontal.decrease.circle.fill"
                                : "line.3.horizontal.decrease.circle"
                        )
                    }
                }
            }
            .sheet(isPresented: $isShowingFilters) {
                CatalogFilterView(viewModel: viewModel)
            }
            .errorAlert($viewModel.errorMessage)
            .task { await viewModel.loadIfNeeded() }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.exercises.isEmpty {
            ProgressView()
        } else if viewModel.exercises.isEmpty {
            ContentUnavailableView {
                Label(WorkoutStrings.catalogEmptyTitle, systemImage: "dumbbell")
            } description: {
                Text(WorkoutStrings.catalogEmptyDescription)
            } actions: {
                Button(WorkoutStrings.retry) {
                    Task { await viewModel.load() }
                }
                .buttonStyle(.borderedProminent)
            }
        } else if viewModel.filteredExercises.isEmpty {
            ContentUnavailableView {
                Label(WorkoutStrings.catalogNoResultsTitle, systemImage: "magnifyingglass")
            } description: {
                Text(WorkoutStrings.catalogNoResultsDescription)
            } actions: {
                if viewModel.hasQueryOrFilters {
                    Button(WorkoutStrings.catalogResetSearchAndFilters) {
                        viewModel.resetSearchAndFilters()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        } else {
            catalogList
        }
    }

    private var catalogList: some View {
        List {
            if viewModel.hasActiveFilters {
                Section {
                    Button {
                        viewModel.resetFilters()
                    } label: {
                        Label(WorkoutStrings.catalogResetFilters, systemImage: "xmark.circle")
                    }
                }
            }
            Section {
                ForEach(viewModel.filteredExercises) { exercise in
                    NavigationLink {
                        ExerciseDetailView(
                            exercise: exercise,
                            profileId: session.selectedProfileId,
                            client: client
                        )
                    } label: {
                        exerciseRow(exercise)
                    }
                }
            }
        }
        .refreshable { await viewModel.load() }
    }

    private func exerciseRow(_ exercise: Exercise) -> some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text(ExerciseCatalog.localizedName(for: exercise.name))
                    .font(.headline)
                Text(
                    "\(WorkoutStrings.muscleGroupLabel(exercise.primaryMuscle)) · \(WorkoutStrings.equipmentListLabel(exercise.requiredEquipment)) · \(WorkoutStrings.kindLabel(exercise.kind))"
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            Spacer()
            Text(WorkoutFormat.difficulty(exercise.difficulty))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
