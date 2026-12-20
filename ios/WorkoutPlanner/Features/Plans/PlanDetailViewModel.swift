import Foundation
import Observation

@MainActor
@Observable
final class PlanDetailViewModel {
    private let client: WorkoutClientProtocol

    let planId: Int64
    private(set) var plan: PlanInfo?
    private(set) var isLoading = false
    private(set) var isActivating = false
    private(set) var isDeleting = false
    private(set) var hasLoaded = false
    var errorMessage: String?

    init(planId: Int64, client: WorkoutClientProtocol) {
        self.planId = planId
        self.client = client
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
            let loaded = try await client.getPlan(id: planId)
            plan = loaded
            errorMessage = loaded == nil ? WorkoutStrings.errorPlanNotFound : nil
        } catch {
            errorMessage = WorkoutError.message(for: error)
        }
    }

    func activate() async -> Bool {
        guard !isActivating, !isDeleting else {
            return false
        }
        guard plan != nil else {
            errorMessage = WorkoutStrings.errorPlanNotFound
            return false
        }
        isActivating = true
        defer { isActivating = false }
        do {
            let activated = try await client.activatePlan(id: planId)
            guard activated else {
                errorMessage = WorkoutStrings.errorPlanNotFound
                return false
            }
            let loaded = try await client.getPlan(id: planId)
            plan = loaded
            guard loaded != nil else {
                errorMessage = WorkoutStrings.errorPlanNotFound
                return false
            }
            errorMessage = nil
            return true
        } catch {
            errorMessage = WorkoutError.message(for: error)
            return false
        }
    }

    func delete() async -> Bool {
        guard !isDeleting, !isActivating else {
            return false
        }
        isDeleting = true
        defer { isDeleting = false }
        do {
            let deleted = try await client.deletePlan(id: planId)
            guard deleted else {
                errorMessage = WorkoutStrings.errorPlanNotFound
                return false
            }
            plan = nil
            errorMessage = nil
            return true
        } catch {
            errorMessage = WorkoutError.message(for: error)
            return false
        }
    }
}
