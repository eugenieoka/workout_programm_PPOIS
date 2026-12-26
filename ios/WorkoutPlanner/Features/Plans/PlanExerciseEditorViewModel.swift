import Foundation
import Observation

@MainActor
@Observable
final class PlanExerciseEditorViewModel {
    private let client: WorkoutClientProtocol

    let planId: Int64
    let dayIndex: Int
    let position: Int
    let exerciseName: String
    let measurement: ExerciseMeasurement

    var sets: Int
    var reps: Int
    var durationSec: Int
    var restSec: Int
    var usesWeight: Bool
    var weightKg: Double
    private(set) var isSaving = false
    var errorMessage: String?

    var isDurationBased: Bool {
        measurement == .duration
    }

    init(
        planId: Int64,
        dayIndex: Int,
        exercise: PlanExerciseInfo,
        client: WorkoutClientProtocol
    ) {
        self.planId = planId
        self.dayIndex = dayIndex
        self.client = client
        position = exercise.position
        exerciseName = ExerciseCatalog.localizedName(for: exercise.exerciseName)
        measurement = exercise.measurement
        sets = exercise.sets
        reps = exercise.reps
        durationSec = exercise.durationSec ?? 30
        restSec = exercise.restSec
        if measurement == .reps, let existingWeight = exercise.weightKg {
            usesWeight = true
            weightKg = existingWeight
        } else {
            usesWeight = false
            weightKg = 0
        }
    }

    func save() async -> Bool {
        guard !isSaving else {
            return false
        }
        guard (1...20).contains(sets) else {
            errorMessage = WorkoutStrings.validationPlanSets
            return false
        }
        guard (0...3600).contains(restSec) else {
            errorMessage = WorkoutStrings.validationPlanRest
            return false
        }

        let repsValue: Int?
        let durationValue: Int?
        let weight: Double?
        if isDurationBased {
            guard (1...3600).contains(durationSec) else {
                errorMessage = WorkoutStrings.validationPlanDuration
                return false
            }
            repsValue = nil
            durationValue = durationSec
            weight = nil
        } else {
            guard (1...100).contains(reps) else {
                errorMessage = WorkoutStrings.validationPlanReps
                return false
            }
            if usesWeight {
                guard weightKg.isFinite, (0...1000).contains(weightKg) else {
                    errorMessage = WorkoutStrings.validationPlanWeight
                    return false
                }
                weight = weightKg
            } else {
                weight = nil
            }
            repsValue = reps
            durationValue = nil
        }

        isSaving = true
        defer { isSaving = false }
        do {
            let updated = try await client.updatePlanExercise(
                planId: planId,
                dayIndex: dayIndex,
                position: position,
                sets: sets,
                reps: repsValue,
                durationSec: durationValue,
                restSec: restSec,
                weightKg: weight
            )
            guard updated else {
                errorMessage = WorkoutStrings.planExerciseUpdateFailed
                return false
            }
            errorMessage = nil
            return true
        } catch {
            errorMessage = WorkoutError.message(for: error)
            return false
        }
    }
}
