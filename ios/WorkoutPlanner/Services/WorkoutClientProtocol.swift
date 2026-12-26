import Foundation

protocol WorkoutClientProtocol {
    func listProfiles() async throws -> [UserProfile]
    func getProfile(id: Int64) async throws -> UserProfile?
    func saveProfile(_ form: ProfileFormData) async throws -> Int64
    func deleteProfile(id: Int64) async throws -> Bool

    func listOneRepMaxes(profileId: Int64) async throws -> [OneRepMax]
    func setOneRepMax(profileId: Int64, exerciseId: Int64, weightKg: Double) async throws
    func removeOneRepMax(profileId: Int64, exerciseId: Int64) async throws

    func listExercises(filter: ExerciseFilter?) async throws -> [Exercise]
    func getExercise(id: Int64) async throws -> Exercise?

    func generatePlan(profileId: Int64, focus: SpecializationFocus) async throws -> GeneratedPlan
    func saveGeneratedPlan(
        _ plan: GeneratedPlan,
        profileId: Int64,
        name: String,
        isActive: Bool,
        notes: String
    ) async throws -> Int64

    func listPlans(profileId: Int64) async throws -> [PlanInfo]
    func getPlan(id: Int64) async throws -> PlanInfo?
    func updatePlanExercise(
        planId: Int64,
        dayIndex: Int,
        position: Int,
        sets: Int,
        reps: Int?,
        durationSec: Int?,
        restSec: Int,
        weightKg: Double?
    ) async throws -> Bool
    func activatePlan(id: Int64) async throws -> Bool
    func deletePlan(id: Int64) async throws -> Bool
}
