import Foundation

struct GeneratedExercise: Identifiable, Hashable {
    let exerciseId: Int64
    let exerciseName: String
    let sets: Int
    let reps: Int
    let restSec: Int
    let weightKg: Double?
    var measurement: ExerciseMeasurement = .reps
    var durationSec: Int?

    var id: Int64 { exerciseId }

    var isDurationBased: Bool {
        measurement == .duration
    }
}

struct GeneratedDay: Identifiable, Hashable {
    let dayIndex: Int
    let name: String
    let exercises: [GeneratedExercise]

    var id: Int { dayIndex }
}

struct GeneratedPlan: Identifiable, Hashable {
    let id: UUID
    let focus: SpecializationFocus
    let days: [GeneratedDay]

    var isEmpty: Bool { days.isEmpty }

    var hasEmptyDay: Bool {
        days.contains { $0.exercises.isEmpty }
    }

    var hasWorkingWeight: Bool {
        days.contains { day in day.exercises.contains { $0.weightKg != nil } }
    }
}
