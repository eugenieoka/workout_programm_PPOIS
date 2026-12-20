import XCTest
@testable import WorkoutPlanner

@MainActor
final class SessionStoreTests: XCTestCase {
    func testSessionStoreLoadsProfilesAndPersistsSelection() async throws {
        let suiteName = "WorkoutPlannerTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let mock = MockWorkoutClient()
        var first = ProfileFormData()
        first.name = "Первый"
        let firstId = try await mock.saveProfile(first)
        var second = ProfileFormData()
        second.name = "Второй"
        let secondId = try await mock.saveProfile(second)

        let store = SessionStore(client: mock, defaults: defaults)
        await store.loadProfiles()
        XCTAssertEqual(store.profiles.map(\.id), [firstId, secondId])
        XCTAssertNil(store.selectedProfileId)
        XCTAssertNil(store.selectedProfile)
        XCTAssertNil(store.errorMessage)

        store.selectProfile(secondId)
        XCTAssertEqual(store.selectedProfile?.name, "Второй")
        XCTAssertEqual(
            defaults.integer(forKey: "WorkoutPlanner.selectedProfileId"),
            Int(secondId)
        )

        let reloaded = SessionStore(client: mock, defaults: defaults)
        XCTAssertEqual(reloaded.selectedProfileId, secondId)
        await reloaded.loadProfiles()
        XCTAssertEqual(reloaded.selectedProfile?.id, secondId)

        reloaded.profileDidDelete(id: secondId)
        XCTAssertNil(reloaded.selectedProfileId)
        XCTAssertEqual(reloaded.profiles.map(\.id), [firstId])
        XCTAssertNil(defaults.object(forKey: "WorkoutPlanner.selectedProfileId"))

        var updated = first
        updated.id = firstId
        updated.name = "Обновлённый"
        let savedId = try await mock.saveProfile(updated)
        XCTAssertEqual(savedId, firstId)
        let updatedProfileValue = try await mock.getProfile(id: firstId)
        let updatedProfile = try XCTUnwrap(updatedProfileValue)
        reloaded.profileDidChange(updatedProfile)
        XCTAssertEqual(reloaded.selectedProfileId, firstId)
        XCTAssertEqual(reloaded.profiles.map(\.name), ["Обновлённый"])

        mock.errorToThrow = .database
        let failingStore = SessionStore(client: mock, defaults: defaults)
        await failingStore.loadProfiles()
        XCTAssertEqual(failingStore.errorMessage, WorkoutStrings.errorDatabase)
    }

    func testSessionStoreClearsMissingSelectedProfile() async throws {
        let suiteName = "WorkoutPlannerTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set(999, forKey: "WorkoutPlanner.selectedProfileId")

        let store = SessionStore(client: MockWorkoutClient(), defaults: defaults)
        XCTAssertEqual(store.selectedProfileId, 999)
        await store.loadProfiles()
        XCTAssertNil(store.selectedProfileId)
        XCTAssertNil(defaults.object(forKey: "WorkoutPlanner.selectedProfileId"))
    }
}
