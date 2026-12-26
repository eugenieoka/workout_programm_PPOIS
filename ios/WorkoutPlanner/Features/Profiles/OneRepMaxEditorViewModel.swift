import Foundation
import Observation

@MainActor
@Observable
final class OneRepMaxEditorViewModel {
    private let client: WorkoutClientProtocol

    let profileId: Int64
    let existing: OneRepMax?
    let availableExercises: [Exercise]
    var selectedExerciseId: Int64?
    var weightKg: Double
    private(set) var isSaving = false
    var errorMessage: String?

    var exerciseName: String? {
        if let existing {
            return ExerciseCatalog.localizedName(for: existing.exerciseName)
        }
        guard let selectedExerciseId,
              let exercise = availableExercises.first(where: { $0.id == selectedExerciseId }) else {
            return nil
        }
        return ExerciseCatalog.localizedName(for: exercise.name)
    }

    var canSave: Bool {
        !isSaving && selectedExerciseId != nil && weightKg.isFinite && weightKg > 0
    }

    init(
        profileId: Int64,
        existing: OneRepMax?,
        exercises: [Exercise],
        usedExerciseIds: Set<Int64>,
        client: WorkoutClientProtocol
    ) {
        self.profileId = profileId
        self.existing = existing
        self.client = client
        if let existing {
            availableExercises = []
            selectedExerciseId = existing.exerciseId
            weightKg = existing.weightKg
        } else {
            let available = exercises
                .filter { $0.supportsOneRepMax && !usedExerciseIds.contains($0.id) }
                .sorted {
                    ExerciseCatalog.localizedName(for: $0.name)
                        .localizedStandardCompare(ExerciseCatalog.localizedName(for: $1.name))
                        == .orderedAscending
                }
            availableExercises = available
            selectedExerciseId = available.first?.id
            weightKg = 50
        }
    }

    func save() async -> Bool {
        guard !isSaving else {
            return false
        }
        guard let exerciseId = selectedExerciseId else {
            errorMessage = existing == nil && availableExercises.isEmpty
                ? WorkoutStrings.allExercisesHaveOneRepMax
                : WorkoutStrings.validationDefault
            return false
        }
        guard weightKg.isFinite, weightKg > 0 else {
            errorMessage = WorkoutStrings.oneRepMaxInvalidWeight
            return false
        }
        isSaving = true
        defer { isSaving = false }
        do {
            try await client.setOneRepMax(
                profileId: profileId,
                exerciseId: exerciseId,
                weightKg: weightKg
            )
            errorMessage = nil
            return true
        } catch {
            errorMessage = WorkoutError.message(for: error)
            return false
        }
    }
}
