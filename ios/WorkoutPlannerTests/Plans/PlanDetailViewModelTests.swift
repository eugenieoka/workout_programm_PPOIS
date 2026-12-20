import XCTest
@testable import WorkoutPlanner

@MainActor
final class PlanDetailViewModelTests: XCTestCase {
    func testLoadActivateAndDeletePlanFlow() async throws {
        let client = try makeClient()
        var form = ProfileFormData()
        form.name = "Силовой план"
        form.goal = .strength
        form.frequency = .days4
        form.maxSessionMinutes = 90
        let profileId = try await client.saveProfile(form)
        try await client.setOneRepMax(profileId: profileId, exerciseId: 1, weightKg: 100)

        let firstPlan = try await client.generatePlan(profileId: profileId, focus: .none)
        let firstId = try await client.saveGeneratedPlan(
            firstPlan,
            profileId: profileId,
            name: "Первый",
            isActive: true,
            notes: ""
        )
        let secondPlan = try await client.generatePlan(profileId: profileId, focus: .legs)
        let secondId = try await client.saveGeneratedPlan(
            secondPlan,
            profileId: profileId,
            name: "Второй",
            isActive: false,
            notes: "Специализация: ноги"
        )

        let viewModel = PlanDetailViewModel(planId: secondId, client: client)
        XCTAssertFalse(viewModel.hasLoaded)
        XCTAssertNil(viewModel.plan)

        await viewModel.load()
        XCTAssertTrue(viewModel.hasLoaded)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertNil(viewModel.errorMessage)
        let plan = try XCTUnwrap(viewModel.plan)
        XCTAssertEqual(plan.id, secondId)
        XCTAssertEqual(plan.name, "Второй")
        XCTAssertEqual(plan.goal, .strength)
        XCTAssertEqual(plan.daysPerWeek, 4)
        XCTAssertFalse(plan.isActive)
        XCTAssertEqual(plan.notes, "Специализация: ноги")
        XCTAssertTrue(plan.hasWorkingWeight)
        XCTAssertEqual(plan.days.map(\.dayIndex), [0, 1, 2, 3])
        XCTAssertTrue(plan.days.allSatisfy { !$0.name.isEmpty && !$0.exercises.isEmpty })
        let squat = try XCTUnwrap(
            plan.days.flatMap(\.exercises).first { $0.exerciseId == 1 }
        )
        XCTAssertNotNil(squat.weightKg)

        let activated = await viewModel.activate()
        XCTAssertTrue(activated)
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertFalse(viewModel.isActivating)
        XCTAssertEqual(viewModel.plan?.isActive, true)
        let firstReloaded = try await client.getPlan(id: firstId)
        XCTAssertEqual(firstReloaded?.isActive, false)
        let secondReloaded = try await client.getPlan(id: secondId)
        XCTAssertEqual(secondReloaded?.isActive, true)

        let deleted = await viewModel.delete()
        XCTAssertTrue(deleted)
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertFalse(viewModel.isDeleting)
        XCTAssertNil(viewModel.plan)
        let fetched = try await client.getPlan(id: secondId)
        XCTAssertNil(fetched)
        let remaining = try await client.listPlans(profileId: profileId)
        XCTAssertEqual(remaining.map(\.id), [firstId])
    }

    func testLoadMissingPlanAndLoadError() async throws {
        let client = try makeClient()
        let missingViewModel = PlanDetailViewModel(planId: 999, client: client)
        await missingViewModel.load()
        XCTAssertTrue(missingViewModel.hasLoaded)
        XCTAssertFalse(missingViewModel.isLoading)
        XCTAssertNil(missingViewModel.plan)
        XCTAssertEqual(missingViewModel.errorMessage, WorkoutStrings.errorPlanNotFound)

        let mock = MockWorkoutClient()
        mock.errorToThrow = .database
        let failingViewModel = PlanDetailViewModel(planId: 42, client: mock)
        await failingViewModel.load()
        XCTAssertTrue(failingViewModel.hasLoaded)
        XCTAssertFalse(failingViewModel.isLoading)
        XCTAssertNil(failingViewModel.plan)
        XCTAssertEqual(failingViewModel.errorMessage, WorkoutStrings.errorDatabase)
    }

    func testActivateAndDeleteFailuresAndErrors() async throws {
        let plan = makeSamplePlan()
        let mock = MockWorkoutClient(plans: [plan])
        let viewModel = PlanDetailViewModel(planId: plan.id, client: mock)
        await viewModel.load()
        XCTAssertNotNil(viewModel.plan)
        XCTAssertNil(viewModel.errorMessage)

        mock.errorToThrow = .database
        let failedActivate = await viewModel.activate()
        XCTAssertFalse(failedActivate)
        XCTAssertFalse(viewModel.isActivating)
        XCTAssertEqual(viewModel.errorMessage, WorkoutStrings.errorDatabase)

        mock.errorToThrow = nil
        _ = try await mock.deletePlan(id: plan.id)
        let missingActivate = await viewModel.activate()
        XCTAssertFalse(missingActivate)
        XCTAssertEqual(viewModel.errorMessage, WorkoutStrings.errorPlanNotFound)

        let missingDelete = await viewModel.delete()
        XCTAssertFalse(missingDelete)
        XCTAssertFalse(viewModel.isDeleting)
        XCTAssertEqual(viewModel.errorMessage, WorkoutStrings.errorPlanNotFound)
        XCTAssertNotNil(viewModel.plan)

        mock.errorToThrow = .database
        let failedDelete = await viewModel.delete()
        XCTAssertFalse(failedDelete)
        XCTAssertFalse(viewModel.isDeleting)
        XCTAssertEqual(viewModel.errorMessage, WorkoutStrings.errorDatabase)

        mock.errorToThrow = nil
        let unloadedViewModel = PlanDetailViewModel(planId: 999, client: mock)
        let unloadedActivate = await unloadedViewModel.activate()
        XCTAssertFalse(unloadedActivate)
        XCTAssertEqual(unloadedViewModel.errorMessage, WorkoutStrings.errorPlanNotFound)
    }

    private func makeClient() throws -> WorkoutClient {
        let resourceURL = try XCTUnwrap(Bundle.main.resourceURL)
        let dataDir = resourceURL.appendingPathComponent("data", isDirectory: true).path
        return try WorkoutClient(databasePath: ":memory:", dataDir: dataDir)
    }

    private func makeSamplePlan() -> PlanInfo {
        let exercise = PlanExerciseInfo(
            position: 0,
            exerciseId: 1,
            exerciseName: "Bench Press",
            sets: 3,
            reps: 10,
            restSec: 60,
            weightKg: nil,
            notes: ""
        )
        return PlanInfo(
            id: 7,
            userId: 1,
            name: "Тестовый план",
            goal: .strength,
            daysPerWeek: 3,
            isActive: false,
            notes: "",
            createdAt: Date(),
            updatedAt: Date(),
            days: [
                PlanDayInfo(dayIndex: 0, name: "Full Body", exercises: [exercise])
            ]
        )
    }
}
