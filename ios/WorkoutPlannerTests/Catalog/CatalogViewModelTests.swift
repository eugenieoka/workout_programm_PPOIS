import XCTest
@testable import WorkoutPlanner

@MainActor
final class CatalogViewModelTests: XCTestCase {
    func testCatalogLoadsExercisesAndFiltersBySearch() async throws {
        let client = try makeClient()
        let viewModel = CatalogViewModel(client: client)

        await viewModel.loadIfNeeded()
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertEqual(viewModel.exercises.count, 58)
        XCTAssertEqual(viewModel.filteredExercises.count, 58)
        XCTAssertFalse(viewModel.hasActiveFilters)
        XCTAssertFalse(viewModel.hasQueryOrFilters)

        viewModel.searchText = "жим лёжа"
        XCTAssertEqual(
            Set(viewModel.filteredExercises.map(\.name)),
            ["Bench Press", "Close-Grip Bench Press", "Decline Bench Press", "Skull Crusher"]
        )
        XCTAssertTrue(viewModel.hasQueryOrFilters)

        viewModel.searchText = "ЖИМ ЛЕЖА"
        XCTAssertEqual(
            Set(viewModel.filteredExercises.map(\.name)),
            ["Bench Press", "Close-Grip Bench Press", "Decline Bench Press", "Skull Crusher"]
        )

        viewModel.searchText = "BENCH"
        XCTAssertEqual(
            Set(viewModel.filteredExercises.map(\.name)),
            [
                "Bench Press",
                "Dumbbell Bench Press",
                "Incline Barbell Bench Press",
                "Decline Bench Press",
                "Close-Grip Bench Press",
            ]
        )

        viewModel.searchText = "присед"
        XCTAssertEqual(
            Set(viewModel.filteredExercises.map(\.name)),
            ["Barbell Back Squat", "Front Squat", "Goblet Squat", "Hack Squat"]
        )

        viewModel.searchText = "   "
        XCTAssertEqual(viewModel.filteredExercises.count, 58)
        XCTAssertFalse(viewModel.hasQueryOrFilters)

        viewModel.searchText = "несуществующее упражнение"
        XCTAssertTrue(viewModel.filteredExercises.isEmpty)
        XCTAssertTrue(viewModel.hasQueryOrFilters)

        viewModel.resetSearchAndFilters()
        XCTAssertEqual(viewModel.searchText, "")
        XCTAssertEqual(viewModel.filteredExercises.count, 58)
    }

    func testCatalogStructuredFiltersAndReset() async throws {
        let client = try makeClient()
        let viewModel = CatalogViewModel(client: client)
        await viewModel.loadIfNeeded()

        viewModel.primaryMuscle = .chestUpper
        XCTAssertTrue(viewModel.hasActiveFilters)
        XCTAssertEqual(viewModel.filteredExercises.count, 6)
        XCTAssertTrue(viewModel.filteredExercises.allSatisfy { $0.primaryMuscle == .chestUpper })

        viewModel.equipment = .barbell
        XCTAssertEqual(Set(viewModel.filteredExercises.map(\.id)), [3, 36])

        viewModel.kind = .resistance
        XCTAssertEqual(Set(viewModel.filteredExercises.map(\.id)), [3, 36])

        viewModel.kind = .cardio
        XCTAssertTrue(viewModel.filteredExercises.isEmpty)
        XCTAssertTrue(viewModel.hasQueryOrFilters)

        viewModel.resetFilters()
        XCTAssertFalse(viewModel.hasActiveFilters)
        XCTAssertEqual(viewModel.filteredExercises.count, 58)

        viewModel.structure = .isolation
        XCTAssertEqual(
            Set(viewModel.filteredExercises.map(\.id)),
            [11, 12, 13, 20, 22, 23, 24, 25, 32, 39, 42, 43, 44, 46, 47, 50, 51, 54]
        )
        viewModel.resetFilters()

        viewModel.maxDifficulty = 2
        XCTAssertFalse(viewModel.filteredExercises.isEmpty)
        XCTAssertTrue(viewModel.filteredExercises.allSatisfy { $0.difficulty <= 2 })
        XCTAssertTrue(viewModel.filteredExercises.contains { $0.name == "Goblet Squat" })
        XCTAssertFalse(viewModel.filteredExercises.contains { $0.name == "Barbell Back Squat" })
        viewModel.resetFilters()

        viewModel.equipment = Equipment(rawValue: 0)
        XCTAssertEqual(
            Set(viewModel.filteredExercises.map(\.name)),
            [
                "Push-up",
                "Plank",
                "Step Ups",
                "Side Plank",
                "90/90 Hold",
                "Cat-Cow",
                "World's Greatest Stretch",
            ]
        )
        XCTAssertTrue(viewModel.filteredExercises.allSatisfy { $0.requiredEquipment.isEmpty })

        viewModel.searchText = "жим"
        viewModel.resetFilters()
        XCTAssertEqual(viewModel.searchText, "жим")
        XCTAssertFalse(viewModel.hasActiveFilters)
        XCTAssertFalse(viewModel.filteredExercises.isEmpty)

        viewModel.resetSearchAndFilters()
        XCTAssertEqual(viewModel.searchText, "")
        XCTAssertEqual(viewModel.filteredExercises.count, 58)
    }

    func testCatalogErrorAndRetry() async throws {
        let client = try makeClient()
        let exercises = try await client.listExercises(filter: nil)
        let mock = MockWorkoutClient(exercises: exercises)
        mock.errorToThrow = .database
        let viewModel = CatalogViewModel(client: mock)

        await viewModel.loadIfNeeded()
        XCTAssertEqual(viewModel.errorMessage, WorkoutStrings.errorDatabase)
        XCTAssertTrue(viewModel.exercises.isEmpty)

        mock.errorToThrow = nil
        await viewModel.load()
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertEqual(viewModel.exercises.count, 58)
        XCTAssertEqual(viewModel.exercises.filter(\.isDurationBased).count, 8)
        XCTAssertEqual(viewModel.exercises.filter(\.supportsOneRepMax).count, 50)
        XCTAssertEqual(viewModel.filteredExercises.count, 58)
    }

    func testExerciseDetailLoadsOneRepMaxForSelectedProfile() async throws {
        let client = try makeClient()
        let exercises = try await client.listExercises(filter: nil)
        let bench = try XCTUnwrap(exercises.first { $0.name == "Bench Press" })
        let dips = try XCTUnwrap(exercises.first { $0.name == "Dips" })

        var form = ProfileFormData()
        form.name = "Атлет"
        let profileId = try await client.saveProfile(form)
        try await client.setOneRepMax(profileId: profileId, exerciseId: bench.id, weightKg: 80)

        let withoutProfile = ExerciseDetailViewModel(
            exercise: bench,
            profileId: nil,
            client: client
        )
        await withoutProfile.load()
        XCTAssertNil(withoutProfile.errorMessage)
        XCTAssertFalse(withoutProfile.hasProfile)
        XCTAssertEqual(withoutProfile.exercise.name, "Bench Press")
        XCTAssertNil(withoutProfile.oneRepMaxKg)
        XCTAssertEqual(withoutProfile.oneRepMaxLabel, WorkoutStrings.oneRepMaxNotSet)

        let withProfile = ExerciseDetailViewModel(
            exercise: bench,
            profileId: profileId,
            client: client
        )
        await withProfile.load()
        XCTAssertNil(withProfile.errorMessage)
        XCTAssertTrue(withProfile.hasProfile)
        XCTAssertEqual(withProfile.oneRepMaxKg ?? 0, 80, accuracy: 0.001)
        XCTAssertEqual(withProfile.oneRepMaxLabel, WorkoutFormat.weightKg(80))

        let withoutMax = ExerciseDetailViewModel(
            exercise: dips,
            profileId: profileId,
            client: client
        )
        await withoutMax.load()
        XCTAssertNil(withoutMax.errorMessage)
        XCTAssertNil(withoutMax.oneRepMaxKg)
        XCTAssertEqual(withoutMax.oneRepMaxLabel, WorkoutStrings.oneRepMaxNotSet)

        let missingProfile = ExerciseDetailViewModel(
            exercise: bench,
            profileId: 999_999,
            client: client
        )
        await missingProfile.load()
        XCTAssertEqual(missingProfile.errorMessage, WorkoutStrings.errorProfileNotFound)
        XCTAssertEqual(missingProfile.exercise.name, "Bench Press")

        let missingExercise = ExerciseDetailViewModel(
            exercise: makeMissingExercise(),
            profileId: nil,
            client: client
        )
        await missingExercise.load()
        XCTAssertEqual(missingExercise.errorMessage, WorkoutStrings.errorExerciseNotFound)

        let plank = try XCTUnwrap(exercises.first { $0.name == "Plank" })
        XCTAssertTrue(plank.isDurationBased)
        XCTAssertFalse(plank.supportsOneRepMax)
        XCTAssertEqual(plank.measurement, .duration)
        let durationDetail = ExerciseDetailViewModel(
            exercise: plank,
            profileId: profileId,
            client: client
        )
        await durationDetail.load()
        XCTAssertNil(durationDetail.errorMessage)
        XCTAssertNil(durationDetail.oneRepMaxKg)
        XCTAssertEqual(durationDetail.oneRepMaxLabel, WorkoutStrings.oneRepMaxNotSet)
    }

    func testWorkoutFormatCatalogHelpers() {
        XCTAssertEqual(WorkoutFormat.seconds(90), "90 сек")
        XCTAssertEqual(WorkoutFormat.difficulty(4), "4/5")
        XCTAssertEqual(
            WorkoutFormat.prescription(sets: 3, durationSec: 45, restSec: 60),
            "3 × 45 сек · отдых 60 сек"
        )
    }

    private func makeClient() throws -> WorkoutClient {
        let resourceURL = try XCTUnwrap(Bundle.main.resourceURL)
        let dataDir = resourceURL.appendingPathComponent("data", isDirectory: true).path
        return try WorkoutClient(databasePath: ":memory:", dataDir: dataDir)
    }

    private func makeMissingExercise() -> Exercise {
        Exercise(
            id: 999_999,
            name: "Unknown Exercise",
            exerciseDescription: "",
            primaryMuscle: .chestUpper,
            secondaryMuscles: [],
            structure: .compound,
            kind: .resistance,
            measurement: .reps,
            purposeType: .main,
            movementPattern: .pushHorizontal,
            requiredEquipment: .barbell,
            optionalEquipment: [],
            difficulty: 3,
            met: 5.0,
            estimatedSetDurationSec: 60,
            instructions: "",
            videoUrl: "",
            isPowerliftingLift: false,
            hasAxialLoading: false,
            hasSpinalFlexion: false,
            hasOverheadMotion: false,
            hasDeepKneeFlexion: false,
            isUnilateral: false,
            regressionId: nil,
            progressionId: nil,
            selectionPriority: 0
        )
    }
}
