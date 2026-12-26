import XCTest
@testable import WorkoutPlanner

@MainActor
final class PlanExerciseEditorViewModelTests: XCTestCase {
    func testSaveUpdatesExerciseWithAndWithoutWeight() async throws {
        let client = try makeClient()
        var form = ProfileFormData()
        form.name = "Редактор"
        let profileId = try await client.saveProfile(form)
        let generated = try await client.generatePlan(profileId: profileId, focus: .none)
        let planId = try await client.saveGeneratedPlan(
            generated,
            profileId: profileId,
            name: "План",
            isActive: false,
            notes: ""
        )
        let fetchedPlan = try await client.getPlan(id: planId)
        let plan = try XCTUnwrap(fetchedPlan)
        let day = try XCTUnwrap(plan.days.first)
        let exercise = try XCTUnwrap(day.exercises.first)
        XCTAssertNil(exercise.weightKg)

        let editor = PlanExerciseEditorViewModel(
            planId: planId,
            dayIndex: day.dayIndex,
            exercise: exercise,
            client: client
        )
        XCTAssertEqual(
            editor.exerciseName,
            ExerciseCatalog.localizedName(for: exercise.exerciseName)
        )
        XCTAssertEqual(editor.sets, exercise.sets)
        XCTAssertEqual(editor.reps, exercise.reps)
        XCTAssertEqual(editor.restSec, exercise.restSec)
        XCTAssertFalse(editor.usesWeight)
        XCTAssertEqual(editor.weightKg, 0)

        editor.sets = 5
        editor.reps = 8
        editor.restSec = 120
        editor.usesWeight = true
        editor.weightKg = 62.5
        let saved = await editor.save()
        XCTAssertTrue(saved)
        XCTAssertNil(editor.errorMessage)
        XCTAssertFalse(editor.isSaving)

        let fetchedReloaded = try await client.getPlan(id: planId)
        let reloaded = try XCTUnwrap(fetchedReloaded)
        let updated = try XCTUnwrap(
            reloaded.exercise(dayIndex: day.dayIndex, position: exercise.position)
        )
        XCTAssertEqual(updated.sets, 5)
        XCTAssertEqual(updated.reps, 8)
        XCTAssertEqual(updated.restSec, 120)
        XCTAssertEqual(updated.weightKg ?? 0, 62.5, accuracy: 0.001)

        let clearingEditor = PlanExerciseEditorViewModel(
            planId: planId,
            dayIndex: day.dayIndex,
            exercise: updated,
            client: client
        )
        XCTAssertTrue(clearingEditor.usesWeight)
        XCTAssertEqual(clearingEditor.weightKg, 62.5, accuracy: 0.001)

        clearingEditor.usesWeight = false
        clearingEditor.weightKg = -10
        clearingEditor.sets = 3
        clearingEditor.reps = 12
        clearingEditor.restSec = 60
        let cleared = await clearingEditor.save()
        XCTAssertTrue(cleared)
        XCTAssertNil(clearingEditor.errorMessage)

        let fetchedReloadedAgain = try await client.getPlan(id: planId)
        let reloadedAgain = try XCTUnwrap(fetchedReloadedAgain)
        let clearedExercise = try XCTUnwrap(
            reloadedAgain.exercise(dayIndex: day.dayIndex, position: exercise.position)
        )
        XCTAssertEqual(clearedExercise.sets, 3)
        XCTAssertEqual(clearedExercise.reps, 12)
        XCTAssertEqual(clearedExercise.restSec, 60)
        XCTAssertNil(clearedExercise.weightKg)
    }

    func testSaveUpdatesDurationExerciseAndValidatesDuration() async throws {
        let client = try makeClient()
        var form = ProfileFormData()
        form.name = "Длительность"
        form.goal = .strength
        form.frequency = .days4
        form.availableEquipment = [.barbell, .bench]
        let profileId = try await client.saveProfile(form)
        let generated = try await client.generatePlan(profileId: profileId, focus: .none)
        let planId = try await client.saveGeneratedPlan(
            generated,
            profileId: profileId,
            name: "План",
            isActive: false,
            notes: ""
        )
        let fetchedPlan = try await client.getPlan(id: planId)
        let plan = try XCTUnwrap(fetchedPlan)
        var dayIndex: Int?
        var target: PlanExerciseInfo?
        for day in plan.days {
            if let durationExercise = day.exercises.first(where: \.isDurationBased) {
                dayIndex = day.dayIndex
                target = durationExercise
                break
            }
        }
        let durationDayIndex = try XCTUnwrap(dayIndex)
        let exercise = try XCTUnwrap(target)
        XCTAssertEqual(exercise.measurement, .duration)
        XCTAssertEqual(exercise.reps, 0)
        XCTAssertNotNil(exercise.durationSec)
        XCTAssertNil(exercise.weightKg)

        let editor = PlanExerciseEditorViewModel(
            planId: planId,
            dayIndex: durationDayIndex,
            exercise: exercise,
            client: client
        )
        XCTAssertTrue(editor.isDurationBased)
        XCTAssertFalse(editor.usesWeight)
        XCTAssertEqual(editor.durationSec, exercise.durationSec)

        editor.durationSec = 0
        var saved = await editor.save()
        XCTAssertFalse(saved)
        XCTAssertEqual(editor.errorMessage, WorkoutStrings.validationPlanDuration)
        editor.durationSec = 3601
        saved = await editor.save()
        XCTAssertFalse(saved)
        XCTAssertEqual(editor.errorMessage, WorkoutStrings.validationPlanDuration)

        editor.durationSec = 50
        editor.sets = 3
        editor.restSec = 30
        saved = await editor.save()
        XCTAssertTrue(saved)
        XCTAssertNil(editor.errorMessage)

        let reloadedValue = try await client.getPlan(id: planId)
        let reloaded = try XCTUnwrap(reloadedValue)
        let updated = try XCTUnwrap(
            reloaded.exercise(dayIndex: durationDayIndex, position: exercise.position)
        )
        XCTAssertEqual(updated.measurement, .duration)
        XCTAssertEqual(updated.sets, 3)
        XCTAssertEqual(updated.reps, 0)
        XCTAssertEqual(updated.durationSec, 50)
        XCTAssertEqual(updated.restSec, 30)
        XCTAssertNil(updated.weightKg)
    }

    func testValidationMessages() async {
        let exercise = PlanExerciseInfo(
            position: 0,
            exerciseId: 1,
            exerciseName: "Bench Press",
            sets: 3,
            reps: 10,
            restSec: 60,
            weightKg: 50,
            notes: ""
        )
        let mock = MockWorkoutClient()
        let editor = PlanExerciseEditorViewModel(
            planId: 7,
            dayIndex: 0,
            exercise: exercise,
            client: mock
        )
        XCTAssertEqual(editor.exerciseName, "Жим лёжа")
        XCTAssertTrue(editor.usesWeight)

        editor.sets = 0
        var saved = await editor.save()
        XCTAssertFalse(saved)
        XCTAssertEqual(editor.errorMessage, WorkoutStrings.validationPlanSets)
        editor.sets = 21
        saved = await editor.save()
        XCTAssertFalse(saved)
        XCTAssertEqual(editor.errorMessage, WorkoutStrings.validationPlanSets)
        editor.sets = 3

        editor.reps = 0
        saved = await editor.save()
        XCTAssertFalse(saved)
        XCTAssertEqual(editor.errorMessage, WorkoutStrings.validationPlanReps)
        editor.reps = 101
        saved = await editor.save()
        XCTAssertFalse(saved)
        XCTAssertEqual(editor.errorMessage, WorkoutStrings.validationPlanReps)
        editor.reps = 10

        editor.restSec = -1
        saved = await editor.save()
        XCTAssertFalse(saved)
        XCTAssertEqual(editor.errorMessage, WorkoutStrings.validationPlanRest)
        editor.restSec = 3601
        saved = await editor.save()
        XCTAssertFalse(saved)
        XCTAssertEqual(editor.errorMessage, WorkoutStrings.validationPlanRest)
        editor.restSec = 60

        for invalidWeight in [-0.1, 1000.1, Double.nan, Double.infinity] {
            editor.weightKg = invalidWeight
            saved = await editor.save()
            XCTAssertFalse(saved)
            XCTAssertEqual(editor.errorMessage, WorkoutStrings.validationPlanWeight)
        }

        let durationExercise = PlanExerciseInfo(
            position: 1,
            exerciseId: 20,
            exerciseName: "Plank",
            sets: 3,
            reps: 0,
            restSec: 60,
            weightKg: nil,
            notes: "",
            measurement: .duration,
            durationSec: 45
        )
        let durationEditor = PlanExerciseEditorViewModel(
            planId: 7,
            dayIndex: 0,
            exercise: durationExercise,
            client: MockWorkoutClient()
        )
        XCTAssertTrue(durationEditor.isDurationBased)
        XCTAssertFalse(durationEditor.usesWeight)
        durationEditor.durationSec = 0
        saved = await durationEditor.save()
        XCTAssertFalse(saved)
        XCTAssertEqual(durationEditor.errorMessage, WorkoutStrings.validationPlanDuration)
        durationEditor.durationSec = 3601
        saved = await durationEditor.save()
        XCTAssertFalse(saved)
        XCTAssertEqual(durationEditor.errorMessage, WorkoutStrings.validationPlanDuration)
        XCTAssertFalse(editor.isSaving)
        XCTAssertFalse(durationEditor.isSaving)
    }

    func testUpdateFailuresAndErrors() async throws {
        let plan = makeSamplePlan()
        let mock = MockWorkoutClient(plans: [plan])
        let validExercise = try XCTUnwrap(plan.exercise(dayIndex: 0, position: 0))
        let missingExercise = PlanExerciseInfo(
            position: 99,
            exerciseId: validExercise.exerciseId,
            exerciseName: validExercise.exerciseName,
            sets: validExercise.sets,
            reps: validExercise.reps,
            restSec: validExercise.restSec,
            weightKg: validExercise.weightKg,
            notes: validExercise.notes
        )

        let missingEditor = PlanExerciseEditorViewModel(
            planId: plan.id,
            dayIndex: 0,
            exercise: missingExercise,
            client: mock
        )
        let failedUpdate = await missingEditor.save()
        XCTAssertFalse(failedUpdate)
        XCTAssertEqual(missingEditor.errorMessage, WorkoutStrings.planExerciseUpdateFailed)
        XCTAssertFalse(missingEditor.isSaving)

        let errorEditor = PlanExerciseEditorViewModel(
            planId: plan.id,
            dayIndex: 0,
            exercise: validExercise,
            client: mock
        )
        mock.errorToThrow = .database
        let erroredUpdate = await errorEditor.save()
        XCTAssertFalse(erroredUpdate)
        XCTAssertEqual(errorEditor.errorMessage, WorkoutStrings.errorDatabase)
        XCTAssertFalse(errorEditor.isSaving)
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
