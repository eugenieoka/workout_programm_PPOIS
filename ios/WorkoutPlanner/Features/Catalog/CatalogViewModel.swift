import Foundation
import Observation

@MainActor
@Observable
final class CatalogViewModel {
    private let client: WorkoutClientProtocol

    private(set) var exercises: [Exercise] = []
    private(set) var isLoading = false
    private(set) var hasLoaded = false
    var errorMessage: String?

    var searchText = ""
    var primaryMuscle: MuscleGroup?
    var equipment: Equipment?
    var kind: ExerciseKind?
    var structure: ExerciseStructure?
    var maxDifficulty: Int?

    var filteredExercises: [Exercise] {
        let filter = activeFilter
        return exercises.filter { filter.matches($0) }
    }

    var hasActiveFilters: Bool {
        primaryMuscle != nil || equipment != nil || kind != nil ||
            structure != nil || maxDifficulty != nil
    }

    var hasQueryOrFilters: Bool {
        hasActiveFilters || !trimmedSearchText.isEmpty
    }

    private var trimmedSearchText: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var activeFilter: ExerciseFilter {
        ExerciseFilter(
            nameContains: trimmedSearchText,
            primaryMuscle: primaryMuscle,
            equipment: equipment,
            kind: kind,
            structure: structure,
            maxDifficulty: maxDifficulty
        )
    }

    init(client: WorkoutClientProtocol) {
        self.client = client
    }

    func loadIfNeeded() async {
        guard !hasLoaded else {
            return
        }
        await load()
    }

    func load() async {
        guard !isLoading else {
            return
        }
        isLoading = true
        defer {
            isLoading = false
            hasLoaded = true
        }
        do {
            exercises = try await client.listExercises(filter: nil)
            errorMessage = nil
        } catch {
            errorMessage = WorkoutError.message(for: error)
        }
    }

    func resetFilters() {
        primaryMuscle = nil
        equipment = nil
        kind = nil
        structure = nil
        maxDifficulty = nil
    }

    func resetSearchAndFilters() {
        searchText = ""
        resetFilters()
    }
}
