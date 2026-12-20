import XCTest
@testable import WorkoutPlanner

@MainActor
final class PlanGeneratorViewModelTests: XCTestCase {
    func testPrepareGenerateWithOneRepMaxAndSaveSpecializationNote() async throws {
        let client = try makeClient()
        let defaults = try makeDefaults()
        let session = SessionStore(client: client, defaults: defaults)

        var form = ProfileFormData()
        form.name = "Сила"
        form.goal = .strength
        form.frequency = .days4
        form.maxSessionMinutes = 90
        let profileId = try await client.saveProfile(form)
        try await client.setOneRepMax(profileId: profileId, exerciseId: 1, weightKg: 100)

        let viewModel = PlanGeneratorViewModel(client: client, session: session)
        XCTAssertNil(viewModel.selectedProfileId)
        XCTAssertFalse(viewModel.canGenerate)
        XCTAssertFalse(viewModel.canSave)

        await viewModel.prepare()
        XCTAssertTrue(viewModel.hasPrepared)
        XCTAssertEqual(session.profiles.map(\.id), [profileId])
        XCTAssertEqual(viewModel.selectedProfileId, profileId)
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertTrue(viewModel.canGenerate)
        XCTAssertNil(viewModel.generatedPlan)
        XCTAssertFalse(viewModel.canSave)

        viewModel.focus = .legs
        await viewModel.generate()
        XCTAssertNil(viewModel.errorMessage)
        let plan = try XCTUnwrap(viewModel.generatedPlan)
        XCTAssertEqual(viewModel.generatedProfileId, profileId)
        XCTAssertEqual(plan.focus, .legs)
        XCTAssertEqual(plan.days.map(\.dayIndex), [0, 1, 2, 3])
        XCTAssertTrue(plan.hasWorkingWeight)
        let squat = try XCTUnwrap(
            plan.days.flatMap(\.exercises).first { $0.exerciseId == 1 }
        )
        XCTAssertEqual(squat.weightKg ?? 0, 85, accuracy: 0.001)
        XCTAssertTrue(viewModel.canSave)

        viewModel.planName = "   "
        let blankSaved = await viewModel.save()
        XCTAssertFalse(blankSaved)
        XCTAssertEqual(viewModel.errorMessage, WorkoutStrings.validationPlanName)
        XCTAssertNil(viewModel.savedPlanId)
        let plansAfterBlank = try await client.listPlans(profileId: profileId)
        XCTAssertTrue(plansAfterBlank.isEmpty)

        viewModel.planName = "  Силовой план  "
        viewModel.makeActive = true
        let saved = await viewModel.save()
        XCTAssertTrue(saved)
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertEqual(viewModel.successMessage, WorkoutStrings.planSavedMessage)
        XCTAssertEqual(viewModel.planName, "Силовой план")

        let planId = try XCTUnwrap(viewModel.savedPlanId)
        let storedPlans = try await client.listPlans(profileId: profileId)
        let stored = try XCTUnwrap(storedPlans.first { $0.id == planId })
        XCTAssertEqual(stored.name, "Силовой план")
        XCTAssertEqual(stored.goal, .strength)
        XCTAssertEqual(stored.daysPerWeek, 4)
        XCTAssertTrue(stored.isActive)
        XCTAssertEqual(stored.notes, "Специализация: ноги")
        XCTAssertEqual(stored.days.count, plan.days.count)
        XCTAssertTrue(stored.hasWorkingWeight)

        viewModel.focus = .none
        XCTAssertNil(viewModel.generatedPlan)
        XCTAssertNil(viewModel.generatedProfileId)
        XCTAssertNil(viewModel.savedPlanId)
        XCTAssertNil(viewModel.successMessage)

        await viewModel.generate()
        XCTAssertNil(viewModel.errorMessage)
        let secondPlan = try XCTUnwrap(viewModel.generatedPlan)
        XCTAssertEqual(secondPlan.focus, .none)
        XCTAssertTrue(secondPlan.hasWorkingWeight)

        viewModel.planName = "Второй план"
        viewModel.makeActive = false
        let secondSaved = await viewModel.save()
        XCTAssertTrue(secondSaved)
        XCTAssertEqual(viewModel.successMessage, WorkoutStrings.planSavedMessage)
        let secondId = try XCTUnwrap(viewModel.savedPlanId)
        XCTAssertNotEqual(secondId, planId)

        let allPlans = try await client.listPlans(profileId: profileId)
        XCTAssertEqual(allPlans.map(\.id), [planId, secondId])
        XCTAssertEqual(allPlans.map(\.name), ["Силовой план", "Второй план"])
        XCTAssertEqual(allPlans.map(\.isActive), [true, false])
        XCTAssertEqual(allPlans.map(\.notes), ["Специализация: ноги", ""])
    }

    func testGeneratorEmptyPlanAndClientErrors() async throws {
        let client = try makeClient()
        let defaults = try makeDefaults()
        let session = SessionStore(client: client, defaults: defaults)

        var form = ProfileFormData()
        form.name = "Короткая сессия"
        form.goal = .strength
        form.maxSessionMinutes = 10
        let profileId = try await client.saveProfile(form)

        let emptyViewModel = PlanGeneratorViewModel(client: client, session: session)
        await emptyViewModel.prepare()
        XCTAssertEqual(emptyViewModel.selectedProfileId, profileId)
        await emptyViewModel.generate()
        XCTAssertNil(emptyViewModel.generatedPlan)
        XCTAssertEqual(emptyViewModel.errorMessage, WorkoutStrings.errorEmptyPlan)

        let saveWithoutPlan = await emptyViewModel.save()
        XCTAssertFalse(saveWithoutPlan)
        XCTAssertEqual(emptyViewModel.errorMessage, WorkoutStrings.errorEmptyPlan)

        let exercises = try await client.listExercises(filter: nil)
        let mock = MockWorkoutClient(exercises: exercises)
        var mockForm = ProfileFormData()
        mockForm.name = "Мок"
        let mockProfileId = try await mock.saveProfile(mockForm)
        let mockSession = SessionStore(
            client: mock,
            defaults: try makeDefaults()
        )
        let viewModel = PlanGeneratorViewModel(client: mock, session: mockSession)
        await viewModel.prepare()
        XCTAssertEqual(viewModel.selectedProfileId, mockProfileId)

        mock.errorToThrow = .database
        await viewModel.generate()
        XCTAssertNil(viewModel.generatedPlan)
        XCTAssertEqual(viewModel.errorMessage, WorkoutStrings.errorDatabase)

        mock.errorToThrow = nil
        await viewModel.generate()
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertNotNil(viewModel.generatedPlan)

        viewModel.planName = "План из мока"
        mock.errorToThrow = .database
        let failedSave = await viewModel.save()
        XCTAssertFalse(failedSave)
        XCTAssertEqual(viewModel.errorMessage, WorkoutStrings.errorDatabase)
        XCTAssertNil(viewModel.savedPlanId)
        XCTAssertNil(viewModel.successMessage)

        mock.errorToThrow = nil
        let saved = await viewModel.save()
        XCTAssertTrue(saved)
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertNotNil(viewModel.savedPlanId)
        XCTAssertEqual(viewModel.successMessage, WorkoutStrings.planSavedMessage)
    }

    func testGeneratorWithoutProfilesRequiresSelection() async throws {
        let mock = MockWorkoutClient()
        let session = SessionStore(client: mock, defaults: try makeDefaults())
        let viewModel = PlanGeneratorViewModel(client: mock, session: session)
        await viewModel.prepare()

        XCTAssertTrue(viewModel.hasPrepared)
        XCTAssertTrue(session.profiles.isEmpty)
        XCTAssertNil(viewModel.selectedProfileId)
        XCTAssertFalse(viewModel.canGenerate)

        await viewModel.generate()
        XCTAssertNil(viewModel.generatedPlan)
        XCTAssertEqual(viewModel.errorMessage, WorkoutStrings.errorNoSelectedProfile)
    }

    func testGeneratorLoadProfilesError() async throws {
        let mock = MockWorkoutClient()
        mock.errorToThrow = .database
        let session = SessionStore(client: mock, defaults: try makeDefaults())
        let viewModel = PlanGeneratorViewModel(client: mock, session: session)
        await viewModel.prepare()

        XCTAssertTrue(viewModel.hasPrepared)
        XCTAssertEqual(viewModel.errorMessage, WorkoutStrings.errorDatabase)
        XCTAssertTrue(viewModel.canGenerate == false)
    }

    private func makeClient() throws -> WorkoutClient {
        let resourceURL = try XCTUnwrap(Bundle.main.resourceURL)
        let dataDir = resourceURL.appendingPathComponent("data", isDirectory: true).path
        return try WorkoutClient(databasePath: ":memory:", dataDir: dataDir)
    }

    private func makeDefaults() throws -> UserDefaults {
        let suiteName = "WorkoutPlannerTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }
}
