import Foundation

struct Exercise: Identifiable, Hashable {
    let id: Int64
    let name: String
    let exerciseDescription: String
    let primaryMuscle: MuscleGroup
    let secondaryMuscles: [MuscleGroup]
    let structure: ExerciseStructure
    let kind: ExerciseKind
    let measurement: ExerciseMeasurement
    let purposeType: PurposeType
    let movementPattern: MovementPattern
    let requiredEquipment: Equipment
    let optionalEquipment: Equipment
    let difficulty: Int
    let met: Double
    let estimatedSetDurationSec: Int
    let instructions: String
    let videoUrl: String
    let isPowerliftingLift: Bool
    let hasAxialLoading: Bool
    let hasSpinalFlexion: Bool
    let hasOverheadMotion: Bool
    let hasDeepKneeFlexion: Bool
    let isUnilateral: Bool
    let regressionId: Int64?
    let progressionId: Int64?
    let selectionPriority: Int

    var isDurationBased: Bool {
        measurement == .duration
    }

    var supportsOneRepMax: Bool {
        measurement == .reps
    }
}

struct ExerciseFilter: Equatable {
    var nameContains: String = ""
    var primaryMuscle: MuscleGroup?
    var equipment: Equipment?
    var kind: ExerciseKind?
    var structure: ExerciseStructure?
    var maxDifficulty: Int?

    var isActive: Bool {
        !nameContains.isEmpty || primaryMuscle != nil || equipment != nil ||
            kind != nil || structure != nil || maxDifficulty != nil
    }

    func matches(_ exercise: Exercise) -> Bool {
        if !nameContains.isEmpty &&
            !ExerciseCatalog.matches(canonicalName: exercise.name, query: nameContains) {
            return false
        }
        if let primaryMuscle, exercise.primaryMuscle != primaryMuscle {
            return false
        }
        if let equipment {
            if equipment.isEmpty {
                if !exercise.requiredEquipment.isEmpty {
                    return false
                }
            } else if !exercise.requiredEquipment.isSuperset(of: equipment) {
                return false
            }
        }
        if let kind, exercise.kind != kind {
            return false
        }
        if let structure, exercise.structure != structure {
            return false
        }
        if let maxDifficulty, exercise.difficulty > maxDifficulty {
            return false
        }
        return true
    }
}
