import Foundation

struct PlanExerciseInfo: Identifiable, Hashable {
    let position: Int
    let exerciseId: Int64
    let exerciseName: String
    var sets: Int
    var reps: Int
    var restSec: Int
    var weightKg: Double?
    var notes: String
    var measurement: ExerciseMeasurement = .reps
    var durationSec: Int?

    var id: Int { position }

    var isDurationBased: Bool {
        measurement == .duration
    }
}

struct PlanDayInfo: Identifiable, Hashable {
    let dayIndex: Int
    let name: String
    let exercises: [PlanExerciseInfo]

    var id: Int { dayIndex }
}

struct PlanInfo: Identifiable, Hashable {
    let id: Int64
    let userId: Int64
    let name: String
    let goal: TrainingGoal
    let daysPerWeek: Int
    let isActive: Bool
    let notes: String
    let createdAt: Date
    let updatedAt: Date
    let days: [PlanDayInfo]

    var hasWorkingWeight: Bool {
        days.contains { day in day.exercises.contains { $0.weightKg != nil } }
    }

    func exercise(dayIndex: Int, position: Int) -> PlanExerciseInfo? {
        days.first { $0.dayIndex == dayIndex }?
            .exercises.first { $0.position == position }
    }
}
