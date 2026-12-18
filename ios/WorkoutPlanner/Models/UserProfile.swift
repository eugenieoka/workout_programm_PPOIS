import Foundation

struct UserProfile: Identifiable, Hashable {
    let id: Int64
    var name: String
    var ageYears: Int
    var gender: Gender
    var heightCm: Double
    var weightKg: Double
    var bodyFatPct: Double
    var trainingAgeMonths: Int
    var level: ExperienceLevel
    var goal: TrainingGoal
    var frequency: TrainingFrequency
    var availableEquipment: Equipment
    var healthConstraints: HealthConstraint
    var avoidAxialLoading: Bool
    var avoidSpinalFlexion: Bool
    var avoidOverheadMotion: Bool
    var avoidDeepKneeFlexion: Bool
    var preferUnilateral: Bool
    var maxSessionMinutes: Int?
    var customNotes: String
    var bmi: Double
    var bmrKcal: Double
    var tdeeKcal: Double
    var ffmi: Double
    var targetCalories: Double
    var createdAt: Date
    var updatedAt: Date

    var hasKnownBodyFat: Bool { bodyFatPct >= 0 }
}

struct ProfileFormData: Equatable {
    var id: Int64?
    var name: String
    var ageYears: Int
    var gender: Gender
    var heightCm: Double
    var weightKg: Double
    var bodyFatPct: Double
    var trainingAgeMonths: Int
    var level: ExperienceLevel
    var goal: TrainingGoal
    var frequency: TrainingFrequency
    var availableEquipment: Equipment
    var healthConstraints: HealthConstraint
    var avoidAxialLoading: Bool
    var avoidSpinalFlexion: Bool
    var avoidOverheadMotion: Bool
    var avoidDeepKneeFlexion: Bool
    var preferUnilateral: Bool
    var maxSessionMinutes: Int?
    var customNotes: String

    init() {
        id = nil
        name = ""
        ageYears = 30
        gender = .male
        heightCm = 175
        weightKg = 75
        bodyFatPct = -1
        trainingAgeMonths = 0
        level = .novice
        goal = .hypertrophy
        frequency = .days3
        availableEquipment = .all
        healthConstraints = []
        avoidAxialLoading = false
        avoidSpinalFlexion = false
        avoidOverheadMotion = false
        avoidDeepKneeFlexion = false
        preferUnilateral = false
        maxSessionMinutes = nil
        customNotes = ""
    }

    init(profile: UserProfile) {
        id = profile.id
        name = profile.name
        ageYears = profile.ageYears
        gender = profile.gender
        heightCm = profile.heightCm
        weightKg = profile.weightKg
        bodyFatPct = profile.bodyFatPct
        trainingAgeMonths = profile.trainingAgeMonths
        level = profile.level
        goal = profile.goal
        frequency = profile.frequency
        availableEquipment = profile.availableEquipment
        healthConstraints = profile.healthConstraints
        avoidAxialLoading = profile.avoidAxialLoading
        avoidSpinalFlexion = profile.avoidSpinalFlexion
        avoidOverheadMotion = profile.avoidOverheadMotion
        avoidDeepKneeFlexion = profile.avoidDeepKneeFlexion
        preferUnilateral = profile.preferUnilateral
        maxSessionMinutes = profile.maxSessionMinutes
        customNotes = profile.customNotes
    }
}

struct OneRepMax: Identifiable, Hashable {
    let exerciseId: Int64
    let exerciseName: String
    let weightKg: Double

    var id: Int64 { exerciseId }
}
