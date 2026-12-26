import XCTest
@testable import WorkoutPlanner

@MainActor
final class ProfilesViewModelTests: XCTestCase {
    func testProfilesViewModelLoadSelectAndDelete() async throws {
        let defaults = try makeDefaults()
        let mock = MockWorkoutClient()
        var firstForm = ProfileFormData()
        firstForm.name = "Первый"
        let firstId = try await mock.saveProfile(firstForm)
        var secondForm = ProfileFormData()
        secondForm.name = "Второй"
        let secondId = try await mock.saveProfile(secondForm)

        let session = SessionStore(client: mock, defaults: defaults)
        let viewModel = ProfilesViewModel(client: mock, session: session)

        await viewModel.loadIfNeeded()
        XCTAssertEqual(viewModel.profiles.map(\.id), [firstId, secondId])
        XCTAssertNil(viewModel.selectedProfileId)
        XCTAssertNil(viewModel.errorMessage)

        viewModel.select(viewModel.profiles[0])
        XCTAssertEqual(viewModel.selectedProfileId, firstId)
        XCTAssertEqual(
            defaults.integer(forKey: "WorkoutPlanner.selectedProfileId"),
            Int(firstId)
        )

        mock.errorToThrow = .database
        let failedDelete = await viewModel.delete(viewModel.profiles[1])
        XCTAssertFalse(failedDelete)
        XCTAssertEqual(viewModel.errorMessage, WorkoutStrings.errorDatabase)
        XCTAssertEqual(viewModel.profiles.count, 2)
        mock.errorToThrow = nil

        let secondProfile = try XCTUnwrap(viewModel.profiles.first { $0.id == secondId })
        let deletedSecond = await viewModel.delete(secondProfile)
        XCTAssertTrue(deletedSecond)
        XCTAssertEqual(viewModel.profiles.map(\.id), [firstId])
        XCTAssertNil(viewModel.errorMessage)

        let firstProfile = try XCTUnwrap(viewModel.profiles.first)
        let deletedSelected = await viewModel.delete(firstProfile)
        XCTAssertTrue(deletedSelected)
        XCTAssertTrue(viewModel.profiles.isEmpty)
        XCTAssertNil(viewModel.selectedProfileId)
        XCTAssertNil(defaults.object(forKey: "WorkoutPlanner.selectedProfileId"))

        mock.errorToThrow = .database
        await viewModel.loadProfiles()
        XCTAssertEqual(viewModel.errorMessage, WorkoutStrings.errorDatabase)
    }

    func testProfilesViewModelReloadsWhenDeleteMisses() async throws {
        let defaults = try makeDefaults()
        let mock = MockWorkoutClient()
        var form = ProfileFormData()
        form.name = "Пропавший"
        let profileId = try await mock.saveProfile(form)
        let session = SessionStore(client: mock, defaults: defaults)
        let viewModel = ProfilesViewModel(client: mock, session: session)
        await viewModel.loadIfNeeded()
        let staleProfile = try XCTUnwrap(viewModel.profiles.first)

        let removed = try await mock.deleteProfile(id: profileId)
        XCTAssertTrue(removed)
        let deletedByViewModel = await viewModel.delete(staleProfile)
        XCTAssertFalse(deletedByViewModel)
        XCTAssertTrue(viewModel.profiles.isEmpty)
    }

    func testProfileEditorViewModelCreatesUpdatesAndValidates() async throws {
        let defaults = try makeDefaults()
        let mock = MockWorkoutClient()
        let session = SessionStore(client: mock, defaults: defaults)
        let viewModel = ProfileEditorViewModel(profile: nil, client: mock, session: session)
        XCTAssertFalse(viewModel.isEditing)
        XCTAssertNil(viewModel.profileId)

        viewModel.form.name = "   "
        let invalidCreate = await viewModel.save()
        XCTAssertFalse(invalidCreate)
        XCTAssertEqual(viewModel.errorMessage, WorkoutStrings.validationInvalidName)
        XCTAssertNil(viewModel.profileId)
        XCTAssertTrue(session.profiles.isEmpty)

        viewModel.form.name = "Иван"
        viewModel.form.gender = .female
        viewModel.form.goal = .strength
        viewModel.form.frequency = .days4
        viewModel.form.heightCm = 168
        viewModel.form.weightKg = 62
        viewModel.form.bodyFatPct = 22
        viewModel.form.maxSessionMinutes = 75
        viewModel.form.availableEquipment = [.barbell, .dumbbells]
        viewModel.form.healthConstraints = [.kneePain]
        viewModel.form.avoidDeepKneeFlexion = true
        viewModel.form.customNotes = "Заметка"
        let created = await viewModel.save()
        XCTAssertTrue(created)
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertTrue(viewModel.isEditing)
        let createdId = try XCTUnwrap(viewModel.profileId)
        XCTAssertEqual(viewModel.form.id, createdId)
        XCTAssertEqual(session.profiles.map(\.id), [createdId])
        XCTAssertEqual(session.selectedProfileId, createdId)
        let createdProfile = try XCTUnwrap(session.profiles.first)
        XCTAssertEqual(createdProfile.name, "Иван")
        XCTAssertEqual(createdProfile.gender, .female)
        XCTAssertEqual(createdProfile.goal, .strength)
        XCTAssertEqual(createdProfile.frequency, .days4)
        XCTAssertEqual(createdProfile.maxSessionMinutes, 75)
        XCTAssertEqual(createdProfile.availableEquipment, [.barbell, .dumbbells])
        XCTAssertEqual(createdProfile.healthConstraints, [.kneePain])
        XCTAssertTrue(createdProfile.avoidDeepKneeFlexion)
        XCTAssertEqual(createdProfile.customNotes, "Заметка")

        let editing = ProfileEditorViewModel(
            profile: createdProfile,
            client: mock,
            session: session
        )
        XCTAssertTrue(editing.isEditing)
        XCTAssertEqual(editing.profileId, createdId)
        XCTAssertEqual(editing.form.name, "Иван")

        editing.form.name = ""
        let invalidUpdate = await editing.save()
        XCTAssertFalse(invalidUpdate)
        XCTAssertEqual(editing.errorMessage, WorkoutStrings.validationInvalidName)

        editing.form.name = "Иван Обновлённый"
        editing.form.ageYears = 40
        editing.form.bodyFatPct = -1
        editing.form.maxSessionMinutes = nil
        let updated = await editing.save()
        XCTAssertTrue(updated)
        XCTAssertNil(editing.errorMessage)
        let updatedProfile = try XCTUnwrap(session.profiles.first)
        XCTAssertEqual(updatedProfile.id, createdId)
        XCTAssertEqual(updatedProfile.name, "Иван Обновлённый")
        XCTAssertEqual(updatedProfile.ageYears, 40)
        XCTAssertFalse(updatedProfile.hasKnownBodyFat)
        XCTAssertNil(updatedProfile.maxSessionMinutes)

        mock.errorToThrow = .database
        editing.form.name = "Ошибка"
        let failed = await editing.save()
        XCTAssertFalse(failed)
        XCTAssertEqual(editing.errorMessage, WorkoutStrings.errorDatabase)
    }

    func testProfileDetailViewModelRefreshSelectAndDelete() async throws {
        let defaults = try makeDefaults()
        let mock = MockWorkoutClient()
        var firstForm = ProfileFormData()
        firstForm.name = "Первый"
        let firstId = try await mock.saveProfile(firstForm)
        var secondForm = ProfileFormData()
        secondForm.name = "Второй"
        let secondId = try await mock.saveProfile(secondForm)
        let session = SessionStore(client: mock, defaults: defaults)
        await session.loadProfiles()
        session.selectProfile(secondId)

        let viewModel = ProfileDetailViewModel(
            profileId: firstId,
            client: mock,
            session: session
        )
        XCTAssertEqual(viewModel.profile?.id, firstId)
        await viewModel.refresh()
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertEqual(viewModel.profile?.name, "Первый")
        XCTAssertEqual(viewModel.selectedProfileId, secondId)

        viewModel.selectCurrent()
        XCTAssertEqual(session.selectedProfileId, firstId)
        XCTAssertEqual(viewModel.selectedProfileId, firstId)

        let deleted = await viewModel.delete()
        XCTAssertTrue(deleted)
        XCTAssertNil(viewModel.profile)
        XCTAssertEqual(session.profiles.map(\.id), [secondId])
        XCTAssertNil(session.selectedProfileId)

        let deletedAgain = await viewModel.delete()
        XCTAssertFalse(deletedAgain)
        XCTAssertEqual(viewModel.errorMessage, WorkoutStrings.errorProfileNotFound)

        mock.errorToThrow = .database
        let other = ProfileDetailViewModel(
            profileId: secondId,
            client: mock,
            session: session
        )
        await other.refresh()
        XCTAssertEqual(other.errorMessage, WorkoutStrings.errorDatabase)
    }

    func testOneRepMaxViewModelsWithRealClient() async throws {
        let resourceURL = try XCTUnwrap(Bundle.main.resourceURL)
        let dataDir = resourceURL.appendingPathComponent("data", isDirectory: true).path
        let client = try WorkoutClient(databasePath: ":memory:", dataDir: dataDir)
        var form = ProfileFormData()
        form.name = "Атлет"
        let profileId = try await client.saveProfile(form)

        let listViewModel = OneRepMaxViewModel(profileId: profileId, client: client)
        await listViewModel.load()
        XCTAssertNil(listViewModel.errorMessage)
        XCTAssertTrue(listViewModel.maxes.isEmpty)
        XCTAssertEqual(listViewModel.exercises.count, 58)
        XCTAssertEqual(listViewModel.exercises.filter(\.isDurationBased).count, 8)
        XCTAssertTrue(listViewModel.usedExerciseIds.isEmpty)

        let newEditor = OneRepMaxEditorViewModel(
            profileId: profileId,
            existing: nil,
            exercises: listViewModel.exercises,
            usedExerciseIds: listViewModel.usedExerciseIds,
            client: client
        )
        XCTAssertEqual(newEditor.availableExercises.count, 50)
        XCTAssertTrue(newEditor.availableExercises.allSatisfy(\.supportsOneRepMax))
        XCTAssertFalse(newEditor.availableExercises.contains { $0.isDurationBased })
        XCTAssertEqual(newEditor.weightKg, 50)
        XCTAssertTrue(newEditor.canSave)
        let selectedExerciseId = try XCTUnwrap(newEditor.selectedExerciseId)
        let selectedExercise = try XCTUnwrap(
            listViewModel.exercises.first { $0.id == selectedExerciseId }
        )
        XCTAssertEqual(
            newEditor.exerciseName,
            ExerciseCatalog.localizedName(for: selectedExercise.name)
        )

        newEditor.weightKg = 0
        XCTAssertFalse(newEditor.canSave)
        let zeroSaved = await newEditor.save()
        XCTAssertFalse(zeroSaved)
        XCTAssertEqual(newEditor.errorMessage, WorkoutStrings.oneRepMaxInvalidWeight)

        newEditor.weightKg = -5
        let negativeSaved = await newEditor.save()
        XCTAssertFalse(negativeSaved)
        XCTAssertEqual(newEditor.errorMessage, WorkoutStrings.oneRepMaxInvalidWeight)

        newEditor.weightKg = .nan
        let nanSaved = await newEditor.save()
        XCTAssertFalse(nanSaved)
        XCTAssertEqual(newEditor.errorMessage, WorkoutStrings.oneRepMaxInvalidWeight)

        newEditor.weightKg = 60
        let saved = await newEditor.save()
        XCTAssertTrue(saved)
        XCTAssertNil(newEditor.errorMessage)
        await listViewModel.load()
        XCTAssertEqual(listViewModel.maxes.map(\.exerciseId), [selectedExerciseId])
        XCTAssertEqual(listViewModel.maxes.first?.weightKg ?? 0, 60, accuracy: 0.001)
        XCTAssertEqual(listViewModel.maxes.first?.exerciseName, selectedExercise.name)
        XCTAssertEqual(listViewModel.usedExerciseIds, [selectedExerciseId])

        let secondEditor = OneRepMaxEditorViewModel(
            profileId: profileId,
            existing: nil,
            exercises: listViewModel.exercises,
            usedExerciseIds: listViewModel.usedExerciseIds,
            client: client
        )
        XCTAssertEqual(secondEditor.availableExercises.count, 49)
        XCTAssertFalse(
            secondEditor.availableExercises.contains { $0.id == selectedExerciseId }
        )
        secondEditor.weightKg = 70
        let secondSaved = await secondEditor.save()
        XCTAssertTrue(secondSaved)
        await listViewModel.load()
        XCTAssertEqual(listViewModel.maxes.count, 2)

        let existingEntry = try XCTUnwrap(
            listViewModel.maxes.first { $0.exerciseId == selectedExerciseId }
        )
        let editEditor = OneRepMaxEditorViewModel(
            profileId: profileId,
            existing: existingEntry,
            exercises: listViewModel.exercises,
            usedExerciseIds: listViewModel.usedExerciseIds,
            client: client
        )
        XCTAssertTrue(editEditor.availableExercises.isEmpty)
        XCTAssertEqual(editEditor.selectedExerciseId, selectedExerciseId)
        XCTAssertEqual(editEditor.weightKg, 60)
        XCTAssertEqual(
            editEditor.exerciseName,
            ExerciseCatalog.localizedName(for: existingEntry.exerciseName)
        )
        editEditor.weightKg = 80
        let edited = await editEditor.save()
        XCTAssertTrue(edited)
        await listViewModel.load()
        let editedEntry = try XCTUnwrap(
            listViewModel.maxes.first { $0.exerciseId == selectedExerciseId }
        )
        XCTAssertEqual(editedEntry.weightKg, 80, accuracy: 0.001)

        await listViewModel.remove(exerciseId: selectedExerciseId)
        XCTAssertNil(listViewModel.errorMessage)
        XCTAssertEqual(listViewModel.maxes.count, 1)
        XCTAssertFalse(
            listViewModel.maxes.contains { $0.exerciseId == selectedExerciseId }
        )

        let noExercisesLeftEditor = OneRepMaxEditorViewModel(
            profileId: profileId,
            existing: nil,
            exercises: listViewModel.exercises,
            usedExerciseIds: Set(listViewModel.exercises.map(\.id)),
            client: client
        )
        XCTAssertTrue(noExercisesLeftEditor.availableExercises.isEmpty)
        XCTAssertNil(noExercisesLeftEditor.selectedExerciseId)
        XCTAssertNil(noExercisesLeftEditor.exerciseName)
        XCTAssertFalse(noExercisesLeftEditor.canSave)
        let noExercisesSaved = await noExercisesLeftEditor.save()
        XCTAssertFalse(noExercisesSaved)
        XCTAssertEqual(
            noExercisesLeftEditor.errorMessage,
            WorkoutStrings.allExercisesHaveOneRepMax
        )

        await listViewModel.remove(exerciseId: 999_999)
        XCTAssertEqual(listViewModel.errorMessage, WorkoutStrings.errorExerciseNotFound)

        let missingProfileViewModel = OneRepMaxViewModel(
            profileId: 999_999,
            client: client
        )
        await missingProfileViewModel.load()
        XCTAssertEqual(
            missingProfileViewModel.errorMessage,
            WorkoutStrings.errorProfileNotFound
        )
        XCTAssertTrue(missingProfileViewModel.maxes.isEmpty)
    }

    func testOneRepMaxEditorValidationThroughBridge() async throws {
        let resourceURL = try XCTUnwrap(Bundle.main.resourceURL)
        let dataDir = resourceURL.appendingPathComponent("data", isDirectory: true).path
        let client = try WorkoutClient(databasePath: ":memory:", dataDir: dataDir)
        var form = ProfileFormData()
        form.name = "Бридж"
        let profileId = try await client.saveProfile(form)
        let exercises = try await client.listExercises(filter: nil)
        let exerciseId = try XCTUnwrap(exercises.first?.id)

        let editor = OneRepMaxEditorViewModel(
            profileId: profileId,
            existing: nil,
            exercises: exercises,
            usedExerciseIds: [],
            client: client
        )
        editor.selectedExerciseId = exerciseId
        editor.weightKg = 55
        let saved = await editor.save()
        XCTAssertTrue(saved)
        XCTAssertNil(editor.errorMessage)

        let maxes = try await client.listOneRepMaxes(profileId: profileId)
        XCTAssertEqual(maxes.count, 1)
        XCTAssertEqual(maxes.first?.exerciseId, exerciseId)
        XCTAssertEqual(maxes.first?.weightKg ?? 0, 55, accuracy: 0.001)

        let plank = try XCTUnwrap(exercises.first { $0.name == "Plank" })
        do {
            try await client.setOneRepMax(
                profileId: profileId,
                exerciseId: plank.id,
                weightKg: 50
            )
            XCTFail("Expected unsupported measurement error")
        } catch let error as WorkoutError {
            XCTAssertEqual(error, .unsupportedMeasurement)
            XCTAssertEqual(error.message, WorkoutStrings.errorUnsupportedMeasurement)
        }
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
