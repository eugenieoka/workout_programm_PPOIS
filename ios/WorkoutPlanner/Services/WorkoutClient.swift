import Foundation

final class WorkoutClient: WorkoutClientProtocol {
    private let bridge: WorkoutBridge
    private let generatedPlansLock = NSLock()
    private var generatedPlans: [UUID: WPGeneratedPlan] = [:]

    init(bridge: WorkoutBridge) {
        self.bridge = bridge
    }

    convenience init(databasePath: String, dataDir: String) throws {
        self.init(bridge: try WorkoutBridge(databasePath: databasePath, dataDir: dataDir))
    }

    func listProfiles() async throws -> [UserProfile] {
        let profiles: [WPProfile] = try await perform { completion in
            bridge.listProfiles(completion: completion)
        }
        return profiles.map(BridgeMapping.userProfile)
    }

    func getProfile(id: Int64) async throws -> UserProfile? {
        let profile: WPProfile? = try await performOptional { completion in
            bridge.getProfile(id: id, completion: completion)
        }
        return profile.map(BridgeMapping.userProfile)
    }

    func saveProfile(_ form: ProfileFormData) async throws -> Int64 {
        let bridgeForm = BridgeMapping.profileForm(form)
        let number: NSNumber = try await perform { completion in
            bridge.saveProfile(bridgeForm, completion: completion)
        }
        return number.int64Value
    }

    func deleteProfile(id: Int64) async throws -> Bool {
        let deleted: Bool = try await perform { completion in
            bridge.deleteProfile(id: id) { value, error in
                completion(value, error)
            }
        }
        return deleted
    }

    func listOneRepMaxes(profileId: Int64) async throws -> [OneRepMax] {
        let maxes: [WPOneRepMax] = try await perform { completion in
            bridge.listOneRepMaxes(profileId: profileId, completion: completion)
        }
        return maxes.map(BridgeMapping.oneRepMax)
    }

    func setOneRepMax(profileId: Int64, exerciseId: Int64, weightKg: Double) async throws {
        try await performVoid { completion in
            bridge.setOneRepMax(
                profileId: profileId,
                exerciseId: exerciseId,
                weightKg: weightKg,
                completion: completion
            )
        }
    }

    func removeOneRepMax(profileId: Int64, exerciseId: Int64) async throws {
        try await performVoid { completion in
            bridge.removeOneRepMax(
                profileId: profileId,
                exerciseId: exerciseId,
                completion: completion
            )
        }
    }

    func listExercises(filter: ExerciseFilter?) async throws -> [Exercise] {
        let bridgeFilter = BridgeMapping.exerciseFilter(filter)
        let exercises: [WPExercise] = try await perform { completion in
            bridge.listExercises(filter: bridgeFilter, completion: completion)
        }
        let mapped = exercises.map(BridgeMapping.exercise)
        guard let filter else { return mapped }
        return mapped.filter(filter.matches)
    }

    func getExercise(id: Int64) async throws -> Exercise? {
        let exercise: WPExercise? = try await performOptional { completion in
            bridge.getExercise(id: id, completion: completion)
        }
        return exercise.map(BridgeMapping.exercise)
    }

    func generatePlan(profileId: Int64, focus: SpecializationFocus) async throws -> GeneratedPlan {
        let wpPlan: WPGeneratedPlan = try await perform { completion in
            bridge.generatePlan(
                profileId: profileId,
                focus: BridgeMapping.focus(focus),
                completion: completion
            )
        }
        let plan = BridgeMapping.generatedPlan(wpPlan)
        generatedPlansLock.lock()
        generatedPlans[plan.id] = wpPlan
        generatedPlansLock.unlock()
        return plan
    }

    func saveGeneratedPlan(
        _ plan: GeneratedPlan,
        profileId: Int64,
        name: String,
        isActive: Bool,
        notes: String
    ) async throws -> Int64 {
        let wpPlan = try generatedPlan(for: plan.id)
        let number: NSNumber = try await perform { completion in
            bridge.saveGeneratedPlan(
                wpPlan,
                profileId: profileId,
                name: name,
                isActive: isActive,
                notes: notes,
                completion: completion
            )
        }
        return number.int64Value
    }

    func listPlans(profileId: Int64) async throws -> [PlanInfo] {
        let plans: [WPPlanInfo] = try await perform { completion in
            bridge.listPlans(profileId: profileId, completion: completion)
        }
        return plans.map(BridgeMapping.plan)
    }

    func getPlan(id: Int64) async throws -> PlanInfo? {
        let plan: WPPlanInfo? = try await performOptional { completion in
            bridge.getPlan(id: id, completion: completion)
        }
        return plan.map(BridgeMapping.plan)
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
        let updated: Bool = try await perform { completion in
            bridge.updatePlanExercise(
                planId: planId,
                dayIndex: dayIndex,
                position: position,
                sets: sets,
                reps: reps.map { NSNumber(value: $0) },
                durationSec: durationSec.map { NSNumber(value: $0) },
                restSec: restSec,
                weightKg: weightKg.map { NSNumber(value: $0) }
            ) { value, error in
                completion(value, error)
            }
        }
        return updated
    }

    func activatePlan(id: Int64) async throws -> Bool {
        let activated: Bool = try await perform { completion in
            bridge.activatePlan(id: id) { value, error in
                completion(value, error)
            }
        }
        return activated
    }

    func deletePlan(id: Int64) async throws -> Bool {
        let deleted: Bool = try await perform { completion in
            bridge.deletePlan(id: id) { value, error in
                completion(value, error)
            }
        }
        return deleted
    }

    private func perform<T>(
        _ operation: (@escaping @Sendable (T?, Error?) -> Void) -> Void
    ) async throws -> T {
        try await withCheckedThrowingContinuation { continuation in
            operation { value, error in
                if let error {
                    continuation.resume(throwing: WorkoutError(error: error))
                } else if let value {
                    continuation.resume(returning: value)
                } else {
                    continuation.resume(throwing: WorkoutError.unknown)
                }
            }
        }
    }

    private func performOptional<T>(
        _ operation: (@escaping @Sendable (T?, Error?) -> Void) -> Void
    ) async throws -> T? {
        try await withCheckedThrowingContinuation { continuation in
            operation { value, error in
                if let error {
                    continuation.resume(throwing: WorkoutError(error: error))
                } else {
                    continuation.resume(returning: value)
                }
            }
        }
    }

    private func performVoid(
        _ operation: (@escaping @Sendable (Error?) -> Void) -> Void
    ) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            operation { error in
                if let error {
                    continuation.resume(throwing: WorkoutError(error: error))
                } else {
                    continuation.resume()
                }
            }
        }
    }

    private func generatedPlan(for id: UUID) throws -> WPGeneratedPlan {
        generatedPlansLock.lock()
        defer { generatedPlansLock.unlock() }
        guard let plan = generatedPlans[id] else {
            throw WorkoutError.invalidArgument
        }
        return plan
    }
}
