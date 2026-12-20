import XCTest
@testable import WorkoutPlanner

@MainActor
final class PlansViewModelTests: XCTestCase {
    func testPlansViewModelLoadsPlansAndSwitchesProfile() async throws {
        let client = try makeClient()
        let defaults = try makeDefaults()
        let session = SessionStore(client: client, defaults: defaults)

        var firstForm = ProfileFormData()
        firstForm.name = "Первый"
        let firstId = try await client.saveProfile(firstForm)

        var secondForm = ProfileFormData()
        secondForm.name = "Второй"
        secondForm.goal = .strength
        secondForm.frequency = .days4
        let secondId = try await client.saveProfile(secondForm)
        try await client.setOneRepMax(profileId: secondId, exerciseId: 1, weightKg: 100)

        let firstGenerated = try await client.generatePlan(profileId: firstId, focus: .none)
        let firstPlanId = try await client.saveGeneratedPlan(
            firstGenerated,
            profileId: firstId,
            name: "Первый план",
            isActive: false,
            notes: ""
        )
        let secondGenerated = try await client.generatePlan(profileId: secondId, focus: .back)
        let activePlanId = try await client.saveGeneratedPlan(
            secondGenerated,
            profileId: secondId,
            name: "Силовой",
            isActive: true,
            notes: "Специализация: спина"
        )
        let inactivePlanId = try await client.saveGeneratedPlan(
            secondGenerated,
            profileId: secondId,
            name: "Второй силовой",
            isActive: false,
            notes: ""
        )

        let viewModel = PlansViewModel(client: client, session: session)
        XCTAssertFalse(viewModel.hasPrepared)
        await viewModel.prepare()

        XCTAssertTrue(viewModel.hasPrepared)
        XCTAssertEqual(viewModel.selectedProfileId, firstId)
        XCTAssertEqual(viewModel.selectedProfileName, "Первый")
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertEqual(viewModel.plans.map(\.id), [firstPlanId])
        let firstPlan = try XCTUnwrap(viewModel.plans.first)
        XCTAssertEqual(firstPlan.goal, .hypertrophy)
        XCTAssertEqual(firstPlan.daysPerWeek, 3)
        XCTAssertFalse(firstPlan.isActive)
        XCTAssertFalse(viewModel.hasWorkingWeight)

        viewModel.selectProfile(secondId)
        XCTAssertEqual(viewModel.selectedProfileId, secondId)
        XCTAssertEqual(session.selectedProfileId, secondId)
        XCTAssertTrue(viewModel.plans.isEmpty)
        XCTAssertNil(viewModel.errorMessage)

        await viewModel.load()
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertEqual(viewModel.plans.map(\.id), [activePlanId, inactivePlanId])
        XCTAssertEqual(viewModel.plans.map(\.isActive), [true, false])
        XCTAssertEqual(viewModel.plans.map(\.name), ["Силовой", "Второй силовой"])
        XCTAssertEqual(viewModel.plans.map(\.notes), ["Специализация: спина", ""])
        XCTAssertEqual(viewModel.plans.first?.goal, .strength)
        XCTAssertEqual(viewModel.plans.first?.daysPerWeek, 4)
        XCTAssertEqual(viewModel.selectedProfileName, "Второй")
        XCTAssertTrue(viewModel.hasWorkingWeight)

        viewModel.selectProfile(secondId)
        XCTAssertEqual(viewModel.plans.count, 2)

        viewModel.selectProfile(nil)
        XCTAssertNil(viewModel.selectedProfileId)
        XCTAssertTrue(viewModel.plans.isEmpty)
        await viewModel.load()
        XCTAssertTrue(viewModel.plans.isEmpty)
        XCTAssertNil(viewModel.errorMessage)
    }

    func testPlansViewModelEmptyStateAndErrors() async throws {
        let mock = MockWorkoutClient()
        let defaults = try makeDefaults()
        let session = SessionStore(client: mock, defaults: defaults)
        let viewModel = PlansViewModel(client: mock, session: session)

        await viewModel.prepare()
        XCTAssertTrue(viewModel.hasPrepared)
        XCTAssertNil(viewModel.selectedProfileId)
        XCTAssertTrue(viewModel.plans.isEmpty)
        XCTAssertNil(viewModel.errorMessage)

        var form = ProfileFormData()
        form.name = "Новый"
        let profileId = try await mock.saveProfile(form)
        await session.loadProfiles()
        await viewModel.prepare()
        XCTAssertEqual(viewModel.selectedProfileId, profileId)
        XCTAssertEqual(viewModel.selectedProfileName, "Новый")
        XCTAssertTrue(viewModel.plans.isEmpty)
        XCTAssertNil(viewModel.errorMessage)

        mock.errorToThrow = .database
        await viewModel.load()
        XCTAssertEqual(viewModel.errorMessage, WorkoutStrings.errorDatabase)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertTrue(viewModel.plans.isEmpty)

        mock.errorToThrow = nil
        await viewModel.load()
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertTrue(viewModel.plans.isEmpty)

        let failingMock = MockWorkoutClient()
        failingMock.errorToThrow = .database
        let failingSession = SessionStore(
            client: failingMock,
            defaults: try makeDefaults()
        )
        let failingViewModel = PlansViewModel(client: failingMock, session: failingSession)
        await failingViewModel.prepare()
        XCTAssertTrue(failingViewModel.hasPrepared)
        XCTAssertEqual(failingViewModel.errorMessage, WorkoutStrings.errorDatabase)
        XCTAssertTrue(failingViewModel.plans.isEmpty)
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
