import Foundation

final class MockWorkoutClient: WorkoutClientProtocol {
    var errorToThrow: WorkoutError?
    var generatedPlanProvider: ((Int64, SpecializationFocus) throws -> GeneratedPlan)?

    private var profilesByID: [Int64: UserProfile]
    private var maxesByProfile: [Int64: [OneRepMax]]
    private var exercises: [Exercise]
    private var plansByID: [Int64: PlanInfo]
    private var nextProfileID: Int64
    private var nextPlanID: Int64

    init(
        profiles: [UserProfile] = [],
        exercises: [Exercise] = [],
        plans: [PlanInfo] = [],
        oneRepMaxes: [Int64: [OneRepMax]] = [:]
    ) {
        profilesByID = Dictionary(uniqueKeysWithValues: profiles.map { ($0.id, $0) })
        self.exercises = exercises
        plansByID = Dictionary(uniqueKeysWithValues: plans.map { ($0.id, $0) })
        maxesByProfile = oneRepMaxes
        nextProfileID = (profiles.map(\.id).max() ?? 0) + 1
        nextPlanID = (plans.map(\.id).max() ?? 0) + 1
    }

    func listProfiles() async throws -> [UserProfile] {
        try checkError()
        return profilesByID.values.sorted { $0.id < $1.id }
    }

    func getProfile(id: Int64) async throws -> UserProfile? {
        try checkError()
        return profilesByID[id]
    }

    func saveProfile(_ form: ProfileFormData) async throws -> Int64 {
        try checkError()
        let name = form.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            throw WorkoutError.validation(code: "INVALID_NAME")
        }

        let now = Date()
        let id: Int64
        let createdAt: Date
        if let requestedID = form.id, requestedID != 0 {
            guard let existing = profilesByID[requestedID] else {
                throw WorkoutError.profileNotFound
            }
            id = requestedID
            createdAt = existing.createdAt
        } else {
            id = nextProfileID
            nextProfileID += 1
            createdAt = now
        }

        let profile = makeProfile(form: form, name: name, id: id, createdAt: createdAt, updatedAt: now)
        profilesByID[id] = profile
        return id
    }

    func deleteProfile(id: Int64) async throws -> Bool {
        try checkError()
        guard profilesByID.removeValue(forKey: id) != nil else {
            return false
        }
        maxesByProfile[id] = nil
        for planID in plansByID.filter({ $0.value.userId == id }).map(\.key) {
            plansByID[planID] = nil
        }
        return true
    }

    func listOneRepMaxes(profileId: Int64) async throws -> [OneRepMax] {
        try checkError()
        guard profilesByID[profileId] != nil else {
            throw WorkoutError.profileNotFound
        }
        return (maxesByProfile[profileId] ?? []).sorted { $0.exerciseId < $1.exerciseId }
    }

    func setOneRepMax(profileId: Int64, exerciseId: Int64, weightKg: Double) async throws {
        try checkError()
        guard profilesByID[profileId] != nil else {
            throw WorkoutError.profileNotFound
        }
        guard let exercise = exercises.first(where: { $0.id == exerciseId }) else {
            throw WorkoutError.exerciseNotFound
        }
        guard exercise.supportsOneRepMax else {
            throw WorkoutError.unsupportedMeasurement
        }
        guard weightKg.isFinite, weightKg > 0 else {
            throw WorkoutError.validation(code: nil)
        }

        var maxes = maxesByProfile[profileId] ?? []
        let entry = OneRepMax(exerciseId: exerciseId, exerciseName: exercise.name, weightKg: weightKg)
        if let index = maxes.firstIndex(where: { $0.exerciseId == exerciseId }) {
            maxes[index] = entry
        } else {
            maxes.append(entry)
        }
        maxesByProfile[profileId] = maxes.sorted { $0.exerciseId < $1.exerciseId }
    }

    func removeOneRepMax(profileId: Int64, exerciseId: Int64) async throws {
        try checkError()
        guard profilesByID[profileId] != nil else {
            throw WorkoutError.profileNotFound
        }
        guard exercises.contains(where: { $0.id == exerciseId }) else {
            throw WorkoutError.exerciseNotFound
        }
        var maxes = maxesByProfile[profileId] ?? []
        maxes.removeAll { $0.exerciseId == exerciseId }
        maxesByProfile[profileId] = maxes
    }

    func listExercises(filter: ExerciseFilter?) async throws -> [Exercise] {
        try checkError()
        let sorted = exercises.sorted { $0.id < $1.id }
        guard let filter else { return sorted }
        return sorted.filter(filter.matches)
    }

    func getExercise(id: Int64) async throws -> Exercise? {
        try checkError()
        return exercises.first { $0.id == id }
    }

    func generatePlan(profileId: Int64, focus: SpecializationFocus) async throws -> GeneratedPlan {
        try checkError()
        guard let profile = profilesByID[profileId] else {
            throw WorkoutError.profileNotFound
        }
        if let provider = generatedPlanProvider {
            return try provider(profileId, focus)
        }

        let available = exercises.sorted { $0.id < $1.id }
        guard !available.isEmpty else {
            return GeneratedPlan(id: UUID(), focus: focus, days: [])
        }

        let maxes = Dictionary(
            uniqueKeysWithValues: (maxesByProfile[profileId] ?? []).map { ($0.exerciseId, $0.weightKg) }
        )
        let prescriptions = prescription(for: profile.goal)
        let weightFactor = profile.goal == .strength ? 0.85 : 0.75
        let days = (0..<profile.frequency.days).map { dayIndex in
            let dayExercises = available.prefix(4).map { exercise in
                if exercise.isDurationBased {
                    return GeneratedExercise(
                        exerciseId: exercise.id,
                        exerciseName: exercise.name,
                        sets: prescriptions.sets,
                        reps: 0,
                        restSec: prescriptions.restSec,
                        weightKg: nil,
                        measurement: .duration,
                        durationSec: exercise.estimatedSetDurationSec
                    )
                }
                return GeneratedExercise(
                    exerciseId: exercise.id,
                    exerciseName: exercise.name,
                    sets: prescriptions.sets,
                    reps: prescriptions.reps,
                    restSec: prescriptions.restSec,
                    weightKg: maxes[exercise.id].map { roundToPlate($0 * weightFactor) },
                    measurement: .reps,
                    durationSec: nil
                )
            }
            return GeneratedDay(
                dayIndex: dayIndex,
                name: "День \(dayIndex + 1)",
                exercises: Array(dayExercises)
            )
        }
        return GeneratedPlan(id: UUID(), focus: focus, days: days)
    }

    func saveGeneratedPlan(
        _ plan: GeneratedPlan,
        profileId: Int64,
        name: String,
        isActive: Bool,
        notes: String
    ) async throws -> Int64 {
        try checkError()
        guard let profile = profilesByID[profileId] else {
            throw WorkoutError.profileNotFound
        }
        guard !plan.days.isEmpty, !plan.hasEmptyDay else {
            throw WorkoutError.emptyPlan
        }
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            throw WorkoutError.invalidArgument
        }

        if isActive {
            deactivatePlans(for: profileId)
        }

        let now = Date()
        let planID = nextPlanID
        nextPlanID += 1
        let days = plan.days.map { day in
            PlanDayInfo(
                dayIndex: day.dayIndex,
                name: day.name,
                exercises: day.exercises.enumerated().map { position, exercise in
                    PlanExerciseInfo(
                        position: position,
                        exerciseId: exercise.exerciseId,
                        exerciseName: exercise.exerciseName,
                        sets: exercise.sets,
                        reps: exercise.reps,
                        restSec: exercise.restSec,
                        weightKg: exercise.weightKg,
                        notes: "",
                        measurement: exercise.measurement,
                        durationSec: exercise.durationSec
                    )
                }
            )
        }
        plansByID[planID] = PlanInfo(
            id: planID,
            userId: profileId,
            name: trimmedName,
            goal: profile.goal,
            daysPerWeek: plan.days.count,
            isActive: isActive,
            notes: notes,
            createdAt: now,
            updatedAt: now,
            days: days
        )
        return planID
    }

    func listPlans(profileId: Int64) async throws -> [PlanInfo] {
        try checkError()
        return plansByID.values
            .filter { $0.userId == profileId }
            .sorted { $0.id < $1.id }
    }

    func getPlan(id: Int64) async throws -> PlanInfo? {
        try checkError()
        return plansByID[id]
    }

    func updatePlanExercise(
        planId: Int64,
        dayIndex: Int,
        position: Int,
        sets: Int,
        reps: Int?,
        durationSec: Int?,
        restSec: Int,
        weightKg: Double?
    ) async throws -> Bool {
        try checkError()
        guard (1...20).contains(sets), (0...3600).contains(restSec) else {
            throw WorkoutError.validation(code: nil)
        }
        guard let plan = plansByID[planId],
              let daySlot = plan.days.firstIndex(where: { $0.dayIndex == dayIndex }) else {
            return false
        }
        let day = plan.days[daySlot]
        guard let exerciseSlot = day.exercises.firstIndex(where: { $0.position == position }) else {
            return false
        }

        var exercises = day.exercises
        let target = exercises[exerciseSlot]
        let catalogExercise = self.exercises.first(where: { $0.id == target.exerciseId })
        let measurement = catalogExercise?.measurement ?? target.measurement

        let updatedExercise: PlanExerciseInfo
        if measurement == .duration {
            guard let durationSec, (1...3600).contains(durationSec) else {
                throw WorkoutError.validation(code: nil)
            }
            guard reps == nil, weightKg == nil else {
                throw WorkoutError.validation(code: nil)
            }
            updatedExercise = PlanExerciseInfo(
                position: target.position,
                exerciseId: target.exerciseId,
                exerciseName: target.exerciseName,
                sets: sets,
                reps: 0,
                restSec: restSec,
                weightKg: nil,
                notes: target.notes,
                measurement: .duration,
                durationSec: durationSec
            )
        } else {
            guard let reps, (1...100).contains(reps), durationSec == nil else {
                throw WorkoutError.validation(code: nil)
            }
            if let weightKg {
                guard weightKg.isFinite, weightKg >= 0 else {
                    throw WorkoutError.validation(code: nil)
                }
            }
            updatedExercise = PlanExerciseInfo(
                position: target.position,
                exerciseId: target.exerciseId,
                exerciseName: target.exerciseName,
                sets: sets,
                reps: reps,
                restSec: restSec,
                weightKg: weightKg,
                notes: target.notes,
                measurement: .reps,
                durationSec: nil
            )
        }
        exercises[exerciseSlot] = updatedExercise
        var days = plan.days
        days[daySlot] = PlanDayInfo(dayIndex: day.dayIndex, name: day.name, exercises: exercises)
        plansByID[planId] = PlanInfo(
            id: plan.id,
            userId: plan.userId,
            name: plan.name,
            goal: plan.goal,
            daysPerWeek: plan.daysPerWeek,
            isActive: plan.isActive,
            notes: plan.notes,
            createdAt: plan.createdAt,
            updatedAt: Date(),
            days: days
        )
        return true
    }

    func activatePlan(id: Int64) async throws -> Bool {
        try checkError()
        guard let plan = plansByID[id] else {
            return false
        }
        deactivatePlans(for: plan.userId)
        plansByID[id] = replacingActive(plan, isActive: true, updatedAt: Date())
        return true
    }

    func deletePlan(id: Int64) async throws -> Bool {
        try checkError()
        return plansByID.removeValue(forKey: id) != nil
    }

    private func checkError() throws {
        if let errorToThrow {
            throw errorToThrow
        }
    }

    private func makeProfile(
        form: ProfileFormData,
        name: String,
        id: Int64,
        createdAt: Date,
        updatedAt: Date
    ) -> UserProfile {
        let heightMeters = form.heightCm / 100
        let bmi = heightMeters > 0 ? form.weightKg / (heightMeters * heightMeters) : 0
        let genderOffset: Double
        switch form.gender {
        case .male: genderOffset = 5
        case .female: genderOffset = -161
        case .other: genderOffset = -78
        }
        let bmr = 10 * form.weightKg + 6.25 * form.heightCm - 5 * Double(form.ageYears) + genderOffset
        let tdee = bmr * (1.2 + 0.075 * Double(form.frequency.days))
        let ffmi = form.bodyFatPct >= 0 && heightMeters > 0
            ? form.weightKg * (1 - form.bodyFatPct / 100) / (heightMeters * heightMeters)
            : 0
        let targetCalories: Double
        switch form.goal {
        case .weightLoss: targetCalories = max(1200, tdee - 500)
        case .hypertrophy: targetCalories = tdee + 300
        case .strength, .maintenance: targetCalories = tdee
        }
        return UserProfile(
            id: id,
            name: name,
            ageYears: form.ageYears,
            gender: form.gender,
            heightCm: form.heightCm,
            weightKg: form.weightKg,
            bodyFatPct: form.bodyFatPct,
            trainingAgeMonths: form.trainingAgeMonths,
            level: form.level,
            goal: form.goal,
            frequency: form.frequency,
            availableEquipment: form.availableEquipment,
            healthConstraints: form.healthConstraints,
            avoidAxialLoading: form.avoidAxialLoading,
            avoidSpinalFlexion: form.avoidSpinalFlexion,
            avoidOverheadMotion: form.avoidOverheadMotion,
            avoidDeepKneeFlexion: form.avoidDeepKneeFlexion,
            preferUnilateral: form.preferUnilateral,
            maxSessionMinutes: form.maxSessionMinutes,
            customNotes: form.customNotes,
            bmi: bmi,
            bmrKcal: bmr,
            tdeeKcal: tdee,
            ffmi: ffmi,
            targetCalories: targetCalories,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }

    private func prescription(for goal: TrainingGoal) -> (sets: Int, reps: Int, restSec: Int) {
        switch goal {
        case .strength: return (4, 5, 270)
        case .hypertrophy: return (4, 10, 135)
        case .weightLoss, .maintenance: return (3, 12, 60)
        }
    }

    private func roundToPlate(_ weight: Double) -> Double {
        max(2.5, (weight / 2.5).rounded() * 2.5)
    }

    private func deactivatePlans(for userId: Int64) {
        for (planID, plan) in plansByID where plan.userId == userId && plan.isActive {
            plansByID[planID] = replacingActive(plan, isActive: false, updatedAt: plan.updatedAt)
        }
    }

    private func replacingActive(_ plan: PlanInfo, isActive: Bool, updatedAt: Date) -> PlanInfo {
        PlanInfo(
            id: plan.id,
            userId: plan.userId,
            name: plan.name,
            goal: plan.goal,
            daysPerWeek: plan.daysPerWeek,
            isActive: isActive,
            notes: plan.notes,
            createdAt: plan.createdAt,
            updatedAt: updatedAt,
            days: plan.days
        )
    }
}
