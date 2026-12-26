import XCTest
@testable import WorkoutPlanner

final class WorkoutBridgeTests: XCTestCase {
    private var bridge: WorkoutBridge!
    private var dataDir: String!

    override func setUpWithError() throws {
        let resourceURL = try XCTUnwrap(Bundle.main.resourceURL)
        dataDir = resourceURL.appendingPathComponent("data", isDirectory: true).path
        XCTAssertTrue(FileManager.default.fileExists(atPath: dataDir + "/schema.sql"))
        bridge = try WorkoutBridge(databasePath: ":memory:", dataDir: dataDir)
    }

    override func tearDown() {
        bridge = nil
        dataDir = nil
        super.tearDown()
    }

    // MARK: - Init

    func testInitFailsWithMissingDataDirectory() {
        let missing = FileManager.default.temporaryDirectory
            .appendingPathComponent("missing-data-\(UUID().uuidString)", isDirectory: true)
            .path

        XCTAssertThrowsError(try WorkoutBridge(databasePath: ":memory:", dataDir: missing)) { error in
            let nsError = error as NSError
            XCTAssertEqual(nsError.domain, WorkoutBridgeErrorDomain)
            XCTAssertEqual(nsError.code, WPErrorCode.database.rawValue)
        }
    }

    // MARK: - Profiles

    func testSaveAndListProfiles() async throws {
        let form = makeForm()
        let id = try await bridge.saveProfileAsync(form)
        XCTAssertGreaterThan(id, 0)

        let profiles = try await bridge.listProfilesAsync()
        XCTAssertEqual(profiles.count, 1)

        let profile = try XCTUnwrap(profiles.first)
        XCTAssertEqual(profile.profileId, id)
        XCTAssertEqual(profile.name, "Test User")
        XCTAssertEqual(profile.ageYears, 30)
        XCTAssertEqual(profile.gender, .male)
        XCTAssertEqual(profile.heightCm, 175, accuracy: 0.001)
        XCTAssertEqual(profile.weightKg, 75, accuracy: 0.001)
        XCTAssertEqual(profile.bodyFatPct, -1, accuracy: 0.001)
        XCTAssertEqual(profile.trainingAgeMonths, 0)
        XCTAssertEqual(profile.level, .novice)
        XCTAssertEqual(profile.goal, .hypertrophy)
        XCTAssertEqual(profile.frequency, .days3)
        XCTAssertEqual(profile.availableEquipment.rawValue, 0x7FF)
        XCTAssertEqual(profile.constraintsMask.rawValue, 0)
        XCTAssertFalse(profile.avoidAxialLoading)
        XCTAssertFalse(profile.avoidSpinalFlexion)
        XCTAssertFalse(profile.avoidOverheadMotion)
        XCTAssertFalse(profile.avoidDeepKneeFlexion)
        XCTAssertFalse(profile.preferUnilateral)
        XCTAssertNil(profile.maxSessionMinutes)
        XCTAssertEqual(profile.customNotes, "")
        XCTAssertEqual(profile.bmi, 24.49, accuracy: 0.01)
        XCTAssertGreaterThan(profile.bmrKcal, 0)
        XCTAssertGreaterThan(profile.tdeeKcal, 0)
        XCTAssertEqual(profile.ffmi, 0, accuracy: 0.001)
        XCTAssertGreaterThan(profile.targetCalories, 0)
        XCTAssertNotNil(profile.createdAt)
        XCTAssertNotNil(profile.updatedAt)
        XCTAssertLessThanOrEqual(profile.createdAt, profile.updatedAt)

        let fetchedProfile = try await bridge.getProfileAsync(id: id)
        let fetched = try XCTUnwrap(fetchedProfile)
        XCTAssertEqual(fetched.profileId, id)
        XCTAssertEqual(fetched.name, "Test User")

        let other = try await bridge.saveProfileAsync(makeForm(name: "Second User"))
        XCTAssertGreaterThan(other, id)
        let all = try await bridge.listProfilesAsync()
        XCTAssertEqual(all.map(\.name), ["Test User", "Second User"])
    }

    func testProfileValidationErrors() async {
        let invalidName = makeForm(name: "   ")
        await assertValidationFailure(invalidName, expectedCode: "INVALID_NAME")

        let tooLongName = makeForm(name: String(repeating: "a", count: 101))
        await assertValidationFailure(tooLongName, expectedCode: "NAME_TOO_LONG")

        let young = makeForm()
        young.ageYears = 12
        await assertValidationFailure(young, expectedCode: "INVALID_AGE")

        let short = makeForm()
        short.heightCm = 50
        await assertValidationFailure(short, expectedCode: "HEIGHT_OUT_OF_RANGE")

        let light = makeForm()
        light.weightKg = 20
        await assertValidationFailure(light, expectedCode: "WEIGHT_OUT_OF_RANGE")

        let fat = makeForm()
        fat.bodyFatPct = 60
        await assertValidationFailure(fat, expectedCode: "INVALID_BODY_FAT")

        let trainingAge = makeForm()
        trainingAge.trainingAgeMonths = 361
        await assertValidationFailure(trainingAge, expectedCode: "INVALID_TRAINING_AGE")

        let session = makeForm()
        session.maxSessionMinutes = 5
        await assertValidationFailure(session, expectedCode: "INVALID_MAX_SESSION")

        let profiles = try? await bridge.listProfilesAsync()
        XCTAssertEqual(profiles?.isEmpty, true)
    }

    func testUpdateProfilePreservesIdentityAndOneRepMax() async throws {
        let id = try await bridge.saveProfileAsync(makeForm())
        let bench = try await exercise(named: "Bench Press")
        try await bridge.setOneRepMaxAsync(profileId: id, exerciseId: bench.exerciseId, weightKg: 100)

        let originalProfile = try await bridge.getProfileAsync(id: id)
        let original = try XCTUnwrap(originalProfile)

        let form = makeForm(name: "Updated User")
        form.profileId = id
        form.ageYears = 35
        form.weightKg = 80
        form.goal = .strength
        form.availableEquipment = WPEquipmentMask(rawValue: 1 << 0)
        form.maxSessionMinutes = 60
        form.customNotes = "Knee friendly"

        let updatedId = try await bridge.saveProfileAsync(form)
        XCTAssertEqual(updatedId, id)

        let updatedProfile = try await bridge.getProfileAsync(id: id)
        let updated = try XCTUnwrap(updatedProfile)
        XCTAssertEqual(updated.name, "Updated User")
        XCTAssertEqual(updated.ageYears, 35)
        XCTAssertEqual(updated.weightKg, 80, accuracy: 0.001)
        XCTAssertEqual(updated.goal, .strength)
        XCTAssertEqual(updated.availableEquipment.rawValue, 1 << 0)
        XCTAssertEqual(updated.maxSessionMinutes?.intValue, 60)
        XCTAssertEqual(updated.customNotes, "Knee friendly")
        XCTAssertEqual(updated.bmi, 26.12, accuracy: 0.01)
        XCTAssertEqual(
            updated.createdAt.timeIntervalSince1970,
            original.createdAt.timeIntervalSince1970,
            accuracy: 0.001
        )
        XCTAssertGreaterThanOrEqual(updated.updatedAt, original.updatedAt)

        let maxes = try await bridge.listOneRepMaxesAsync(profileId: id)
        XCTAssertEqual(maxes.count, 1)
        XCTAssertEqual(maxes.first?.exerciseId, bench.exerciseId)
        XCTAssertEqual(maxes.first?.weightKg ?? 0, 100, accuracy: 0.001)
        let all = try await bridge.listProfilesAsync()
        XCTAssertEqual(all.count, 1)
    }

    func testUpdateMissingProfileReturnsNotFound() async {
        let form = makeForm()
        form.profileId = 123_456
        await assertBridgeError(.profileNotFound) {
            _ = try await self.bridge.saveProfileAsync(form)
        }
    }

    func testDeleteProfileCascades() async throws {
        let profileId = try await bridge.saveProfileAsync(makeForm())
        let bench = try await exercise(named: "Bench Press")
        try await bridge.setOneRepMaxAsync(profileId: profileId, exerciseId: bench.exerciseId, weightKg: 100)

        let generated = try await bridge.generatePlanAsync(profileId: profileId, focus: .none)
        let planId = try await bridge.saveGeneratedPlanAsync(
            generated, profileId: profileId, name: "Plan", isActive: true, notes: ""
        )

        let deleted = try await bridge.deleteProfileAsync(profileId: profileId)
        XCTAssertTrue(deleted)
        let fetched = try await bridge.getProfileAsync(id: profileId)
        XCTAssertNil(fetched)
        let profilesAfterDelete = try await bridge.listProfilesAsync()
        XCTAssertTrue(profilesAfterDelete.isEmpty)
        let planAfterDelete = try await bridge.getPlanAsync(id: planId)
        XCTAssertNil(planAfterDelete)

        let deletedAgain = try await bridge.deleteProfileAsync(profileId: profileId)
        XCTAssertFalse(deletedAgain)

        await assertBridgeError(.profileNotFound) {
            _ = try await self.bridge.listOneRepMaxesAsync(profileId: profileId)
        }
        await assertBridgeError(.profileNotFound) {
            _ = try await self.bridge.saveGeneratedPlanAsync(
                generated, profileId: profileId, name: "Orphan", isActive: false, notes: ""
            )
        }
    }

    // MARK: - One-rep maxes

    func testOneRepMaxLifecycle() async throws {
        let profileId = try await bridge.saveProfileAsync(makeForm())
        let squat = try await exercise(named: "Barbell Back Squat")
        let bench = try await exercise(named: "Bench Press")

        let initialMaxes = try await bridge.listOneRepMaxesAsync(profileId: profileId)
        XCTAssertTrue(initialMaxes.isEmpty)

        try await bridge.setOneRepMaxAsync(profileId: profileId, exerciseId: squat.exerciseId, weightKg: 100.5)
        var maxes = try await bridge.listOneRepMaxesAsync(profileId: profileId)
        XCTAssertEqual(maxes.count, 1)
        XCTAssertEqual(maxes[0].exerciseId, squat.exerciseId)
        XCTAssertEqual(maxes[0].exerciseName, "Barbell Back Squat")
        XCTAssertEqual(maxes[0].weightKg, 100.5, accuracy: 0.001)

        try await bridge.setOneRepMaxAsync(profileId: profileId, exerciseId: squat.exerciseId, weightKg: 120)
        maxes = try await bridge.listOneRepMaxesAsync(profileId: profileId)
        XCTAssertEqual(maxes.count, 1)
        XCTAssertEqual(maxes[0].weightKg, 120, accuracy: 0.001)

        try await bridge.setOneRepMaxAsync(profileId: profileId, exerciseId: bench.exerciseId, weightKg: 80)
        maxes = try await bridge.listOneRepMaxesAsync(profileId: profileId)
        XCTAssertEqual(maxes.map(\.exerciseId), [squat.exerciseId, bench.exerciseId])

        try await bridge.removeOneRepMaxAsync(profileId: profileId, exerciseId: squat.exerciseId)
        maxes = try await bridge.listOneRepMaxesAsync(profileId: profileId)
        XCTAssertEqual(maxes.map(\.exerciseId), [bench.exerciseId])

        try await bridge.removeOneRepMaxAsync(profileId: profileId, exerciseId: bench.exerciseId)
        let maxesAfterRemove = try await bridge.listOneRepMaxesAsync(profileId: profileId)
        XCTAssertTrue(maxesAfterRemove.isEmpty)

        try await bridge.removeOneRepMaxAsync(profileId: profileId, exerciseId: bench.exerciseId)
        let maxesAfterSecondRemove = try await bridge.listOneRepMaxesAsync(profileId: profileId)
        XCTAssertTrue(maxesAfterSecondRemove.isEmpty)
    }

    func testOneRepMaxErrors() async throws {
        let profileId = try await bridge.saveProfileAsync(makeForm())
        let bench = try await exercise(named: "Bench Press")

        await assertBridgeError(.profileNotFound) {
            _ = try await self.bridge.listOneRepMaxesAsync(profileId: 9999)
        }
        await assertBridgeError(.profileNotFound) {
            try await self.bridge.setOneRepMaxAsync(profileId: 9999, exerciseId: bench.exerciseId, weightKg: 50)
        }
        await assertBridgeError(.profileNotFound) {
            try await self.bridge.removeOneRepMaxAsync(profileId: 9999, exerciseId: bench.exerciseId)
        }
        await assertBridgeError(.exerciseNotFound) {
            try await self.bridge.setOneRepMaxAsync(profileId: profileId, exerciseId: 999_999, weightKg: 50)
        }
        await assertBridgeError(.exerciseNotFound) {
            try await self.bridge.removeOneRepMaxAsync(profileId: profileId, exerciseId: 999_999)
        }
        let plank = try await exercise(named: "Plank")
        await assertBridgeError(.unsupportedMeasurement) {
            try await self.bridge.setOneRepMaxAsync(
                profileId: profileId,
                exerciseId: plank.exerciseId,
                weightKg: 50
            )
        }
        for (exerciseId, weight) in [(0, 50.0), (bench.exerciseId, 0.0), (bench.exerciseId, -5.0), (bench.exerciseId, Double.nan), (bench.exerciseId, Double.infinity)] {
            await assertBridgeError(.validationFailed) {
                try await self.bridge.setOneRepMaxAsync(profileId: profileId, exerciseId: Int64(exerciseId), weightKg: weight)
            }
        }
        let maxesAfterErrors = try await bridge.listOneRepMaxesAsync(profileId: profileId)
        XCTAssertTrue(maxesAfterErrors.isEmpty)
    }

    // MARK: - Catalog

    func testCatalogMapping() async throws {
        let exercises = try await bridge.listExercisesAsync(filter: nil)
        XCTAssertEqual(exercises.count, 58)
        XCTAssertEqual(Set(exercises.map(\.exerciseId)).count, 58)
        XCTAssertEqual(exercises.filter { $0.measurement == .duration }.count, 8)
        XCTAssertEqual(exercises.filter { $0.measurement == .reps }.count, 50)

        let bench = try await exercise(named: "Bench Press")
        XCTAssertEqual(bench.exerciseId, 3)
        XCTAssertEqual(bench.exerciseDescription, "")
        XCTAssertEqual(bench.primaryMuscle, .chestUpper)
        XCTAssertEqual(Set(bench.secondaryMuscles.map(\.intValue)), [9, 13])
        XCTAssertEqual(bench.structure, .compound)
        XCTAssertEqual(bench.kind, .resistance)
        XCTAssertEqual(bench.measurement, .reps)
        XCTAssertEqual(bench.purposeType, .main)
        XCTAssertEqual(bench.movementPattern, .pushHorizontal)
        XCTAssertEqual(bench.requiredEquipment.rawValue, 1025)
        XCTAssertEqual(bench.optionalEquipment.rawValue, 0)
        XCTAssertEqual(bench.difficulty, 3)
        XCTAssertEqual(bench.met, 5.0, accuracy: 0.001)
        XCTAssertEqual(bench.estimatedSetDurationSec, 75)
        XCTAssertEqual(bench.instructions, "")
        XCTAssertEqual(bench.videoUrl, "")
        XCTAssertTrue(bench.isPowerliftingLift)
        XCTAssertFalse(bench.hasAxialLoading)
        XCTAssertFalse(bench.hasSpinalFlexion)
        XCTAssertFalse(bench.hasOverheadMotion)
        XCTAssertFalse(bench.hasDeepKneeFlexion)
        XCTAssertFalse(bench.isUnilateral)
        XCTAssertNil(bench.regressionId)
        XCTAssertNil(bench.progressionId)
        XCTAssertEqual(bench.selectionPriority, 100)

        let squat = try await exercise(named: "Barbell Back Squat")
        XCTAssertEqual(squat.primaryMuscle, .legsQuads)
        XCTAssertEqual(Set(squat.secondaryMuscles.map(\.intValue)), [6, 7, 17])
        XCTAssertEqual(squat.movementPattern, .squat)
        XCTAssertEqual(squat.requiredEquipment.rawValue, 5)
        XCTAssertTrue(squat.isPowerliftingLift)
        XCTAssertTrue(squat.hasAxialLoading)
        XCTAssertTrue(squat.hasDeepKneeFlexion)

        let dumbbellBench = try await exercise(named: "Dumbbell Bench Press")
        XCTAssertEqual(dumbbellBench.requiredEquipment.rawValue, 1026)
        XCTAssertEqual(dumbbellBench.regressionId?.int64Value, 19)
        XCTAssertEqual(dumbbellBench.progressionId?.int64Value, 3)
        XCTAssertEqual(dumbbellBench.selectionPriority, 90)

        let treadmill = try await exercise(named: "Treadmill Run")
        XCTAssertEqual(treadmill.kind, .cardio)
        XCTAssertEqual(treadmill.measurement, .duration)
        XCTAssertEqual(treadmill.purposeType, .conditioning)
        XCTAssertEqual(treadmill.movementPattern, .other)

        let pullUp = try await exercise(named: "Pull-up")
        XCTAssertEqual(pullUp.measurement, .reps)
        let plank = try await exercise(named: "Plank")
        XCTAssertEqual(plank.measurement, .duration)
        let sidePlank = try await exercise(named: "Side Plank")
        XCTAssertEqual(sidePlank.exerciseId, 53)
        XCTAssertEqual(sidePlank.measurement, .duration)

        let fetchedExercise = try await bridge.getExerciseAsync(id: 3)
        let fetched = try XCTUnwrap(fetchedExercise)
        XCTAssertEqual(fetched.name, "Bench Press")
        let missing = try await bridge.getExerciseAsync(id: 999_999)
        XCTAssertNil(missing)
    }

    func testCatalogFilters() async throws {
        let byName = try await bridge.listExercisesAsync(filter: filter(nameContains: "bench"))
        XCTAssertEqual(byName.count, 5)
        XCTAssertTrue(byName.allSatisfy { $0.name.lowercased().contains("bench") })
        XCTAssertEqual(Set(byName.map(\.exerciseId)), [3, 28, 36, 37, 45])

        let byUpperName = try await bridge.listExercisesAsync(filter: filter(nameContains: "BENCH"))
        XCTAssertEqual(Set(byUpperName.map(\.exerciseId)), [3, 28, 36, 37, 45])

        let chest = try await bridge.listExercisesAsync(filter: filter(primaryMuscle: .chestUpper))
        XCTAssertEqual(Set(chest.map(\.exerciseId)), [3, 28, 29, 31, 32, 36])
        XCTAssertTrue(chest.allSatisfy { $0.primaryMuscle == .chestUpper })

        let barbell = try await bridge.listExercisesAsync(
            filter: filter(equipment: WPEquipmentMask(rawValue: 1 << 0))
        )
        XCTAssertEqual(
            Set(barbell.map(\.exerciseId)),
            [1, 2, 3, 5, 6, 7, 14, 35, 36, 40, 44, 45, 46, 49]
        )
        XCTAssertTrue(barbell.allSatisfy {
            $0.requiredEquipment.contains(WPEquipmentMask(rawValue: 1 << 0))
        })

        let noEquipment = try await bridge.listExercisesAsync(filter: filter(equipment: WPEquipmentMask(rawValue: 0)))
        XCTAssertEqual(Set(noEquipment.map(\.exerciseId)), [19, 20, 52, 53, 56, 57, 58])

        let cardio = try await bridge.listExercisesAsync(filter: filter(kind: .cardio))
        XCTAssertEqual(Set(cardio.map(\.exerciseId)), [26, 27, 55])

        let isolation = try await bridge.listExercisesAsync(filter: filter(structure: .isolation))
        XCTAssertFalse(isolation.isEmpty)
        XCTAssertTrue(isolation.allSatisfy { $0.structure == .isolation })
        XCTAssertTrue(isolation.contains { $0.exerciseId == 20 })

        let easy = try await bridge.listExercisesAsync(filter: filter(maxDifficulty: 1))
        XCTAssertTrue(easy.allSatisfy { $0.difficulty <= 1 })
        XCTAssertTrue(easy.contains { $0.exerciseId == 19 })

        let chestBarbell = try await bridge.listExercisesAsync(filter: filter(
            primaryMuscle: .chestUpper,
            equipment: WPEquipmentMask(rawValue: 1 << 0)
        ))
        XCTAssertEqual(Set(chestBarbell.map(\.exerciseId)), [3, 36])

        let none = try await bridge.listExercisesAsync(filter: filter(nameContains: "no-such-exercise"))
        XCTAssertTrue(none.isEmpty)
    }

    // MARK: - Generation

    func testGeneratePlanStructure() async throws {
        let profileId = try await bridge.saveProfileAsync(makeForm())

        let hypertrophy = try await bridge.generatePlanAsync(profileId: profileId, focus: .none)
        XCTAssertEqual(hypertrophy.focus, .none)
        XCTAssertEqual(hypertrophy.days.map(\.dayIndex), [0, 1, 2])
        XCTAssertEqual(hypertrophy.days.map(\.name), ["Full Body A", "Full Body B", "Full Body C"])
        for day in hypertrophy.days {
            XCTAssertFalse(day.exercises.isEmpty)
            XCTAssertLessThanOrEqual(day.exercises.count, 6)
            for planned in day.exercises {
                XCTAssertGreaterThan(planned.exerciseId, 0)
                XCTAssertFalse(planned.exerciseName.isEmpty)
                XCTAssertFalse(planned.exerciseName.hasPrefix("#"))
                XCTAssertEqual(planned.restSec, 135)
                if planned.measurement == .duration {
                    XCTAssertEqual(planned.reps, 0)
                    XCTAssertNotNil(planned.durationSec)
                    XCTAssertGreaterThan(planned.durationSec?.intValue ?? 0, 0)
                    XCTAssertNil(planned.weightKg)
                } else {
                    XCTAssertEqual(planned.measurement, .reps)
                    XCTAssertEqual(planned.reps, 10)
                    XCTAssertNil(planned.durationSec)
                    XCTAssertNil(planned.weightKg)
                }
            }
        }
        XCTAssertTrue(hypertrophy.days.flatMap(\.exercises).contains { $0.measurement == .duration })

        let strengthForm = makeForm(name: "Strength")
        strengthForm.goal = .strength
        strengthForm.frequency = .days4
        let strengthId = try await bridge.saveProfileAsync(strengthForm)
        let strength = try await bridge.generatePlanAsync(profileId: strengthId, focus: .none)
        XCTAssertEqual(strength.days.map(\.dayIndex), [0, 1, 2, 3])
        XCTAssertEqual(strength.days.map(\.name), ["Upper A", "Lower A", "Upper B", "Lower B"])
        XCTAssertTrue(strength.days.allSatisfy { !$0.exercises.isEmpty })
        for planned in strength.days.flatMap(\.exercises) {
            XCTAssertEqual(planned.sets, 4)
            XCTAssertEqual(planned.restSec, 270)
            if planned.measurement == .duration {
                XCTAssertEqual(planned.reps, 0)
                XCTAssertGreaterThan(planned.durationSec?.intValue ?? 0, 0)
            } else {
                XCTAssertEqual(planned.reps, 5)
                XCTAssertNil(planned.durationSec)
            }
        }
    }

    func testGeneratePlanWeightsFromOneRepMax() async throws {
        let form = makeForm()
        form.goal = .strength
        let profileId = try await bridge.saveProfileAsync(form)
        let squat = try await exercise(named: "Barbell Back Squat")
        try await bridge.setOneRepMaxAsync(profileId: profileId, exerciseId: squat.exerciseId, weightKg: 100)

        let plan = try await bridge.generatePlanAsync(profileId: profileId, focus: .none)
        let allExercises = plan.days.flatMap(\.exercises)
        let squats = allExercises.filter { $0.exerciseId == squat.exerciseId }
        XCTAssertFalse(squats.isEmpty)
        for planned in squats {
            XCTAssertEqual(planned.reps, 5)
            let weight = try XCTUnwrap(planned.weightKg)
            XCTAssertEqual(weight.doubleValue, 85, accuracy: 0.001)
        }
        XCTAssertTrue(allExercises.filter { $0.exerciseId != squat.exerciseId }.allSatisfy { $0.weightKg == nil })
    }

    func testGeneratePlanSpecializationFocus() async throws {
        let profileId = try await bridge.saveProfileAsync(makeForm())
        let catalog = Dictionary(
            uniqueKeysWithValues: try await bridge.listExercisesAsync(filter: nil).map { ($0.exerciseId, $0) }
        )

        let plain = try await bridge.generatePlanAsync(profileId: profileId, focus: .none)
        let focused = try await bridge.generatePlanAsync(profileId: profileId, focus: .chest)
        XCTAssertEqual(focused.focus, .chest)
        XCTAssertEqual(focused.days.count, plain.days.count)
        XCTAssertEqual(focused.days.map(\.dayIndex), plain.days.map(\.dayIndex))

        for day in focused.days {
            let first = try XCTUnwrap(day.exercises.first)
            let exercise = try XCTUnwrap(catalog[first.exerciseId])
            XCTAssertTrue(
                exercise.primaryMuscle == .chestUpper || exercise.primaryMuscle == .chestLower,
                "Expected chest focus first, got \(exercise.name)"
            )
        }
    }

    func testGenerateEmptyPlanAndSaveErrors() async throws {
        let form = makeForm()
        form.goal = .strength
        form.maxSessionMinutes = 10
        let profileId = try await bridge.saveProfileAsync(form)

        let empty = try await bridge.generatePlanAsync(profileId: profileId, focus: .none)
        XCTAssertTrue(empty.days.isEmpty)

        await assertBridgeError(.emptyPlan) {
            _ = try await self.bridge.saveGeneratedPlanAsync(
                empty, profileId: profileId, name: "Empty", isActive: false, notes: ""
            )
        }

        let validForm = makeForm(name: "Normal")
        let validProfileId = try await bridge.saveProfileAsync(validForm)
        let generated = try await bridge.generatePlanAsync(profileId: validProfileId, focus: .none)
        XCTAssertFalse(generated.days.isEmpty)

        await assertBridgeError(.profileNotFound) {
            _ = try await self.bridge.saveGeneratedPlanAsync(
                generated, profileId: 9999, name: "Plan", isActive: false, notes: ""
            )
        }
        await assertBridgeError(.invalidArgument) {
            _ = try await self.bridge.saveGeneratedPlanAsync(
                generated, profileId: validProfileId, name: "", isActive: false, notes: ""
            )
        }

        await assertBridgeError(.profileNotFound) {
            _ = try await self.bridge.generatePlanAsync(profileId: 9999, focus: .none)
        }
    }

    // MARK: - Plans

    func testSaveGeneratedPlanAndList() async throws {
        let profileId = try await bridge.saveProfileAsync(makeForm())
        let generated = try await bridge.generatePlanAsync(profileId: profileId, focus: .none)
        let planId = try await bridge.saveGeneratedPlanAsync(
            generated, profileId: profileId, name: "Мой план", isActive: true, notes: "Специализация: грудь"
        )
        XCTAssertGreaterThan(planId, 0)

        let plans = try await bridge.listPlansAsync(profileId: profileId)
        XCTAssertEqual(plans.count, 1)
        let plan = plans[0]
        XCTAssertEqual(plan.planId, planId)
        XCTAssertEqual(plan.userId, profileId)
        XCTAssertEqual(plan.name, "Мой план")
        XCTAssertEqual(plan.goal, .hypertrophy)
        XCTAssertEqual(plan.daysPerWeek, generated.days.count)
        XCTAssertTrue(plan.isActive)
        XCTAssertEqual(plan.notes, "Специализация: грудь")
        XCTAssertGreaterThan(plan.createdAt.timeIntervalSince1970, 0)
        XCTAssertGreaterThan(plan.updatedAt.timeIntervalSince1970, 0)
        XCTAssertEqual(plan.days.map(\.dayIndex), generated.days.map(\.dayIndex))
        XCTAssertEqual(plan.days.map(\.name), generated.days.map(\.name))

        for (day, sourceDay) in zip(plan.days, generated.days) {
            XCTAssertEqual(day.exercises.map(\.position), Array(0..<sourceDay.exercises.count))
            XCTAssertEqual(day.exercises.map(\.exerciseId), sourceDay.exercises.map(\.exerciseId))
            XCTAssertEqual(day.exercises.map(\.exerciseName), sourceDay.exercises.map(\.exerciseName))
            XCTAssertEqual(day.exercises.map(\.sets), sourceDay.exercises.map(\.sets))
            XCTAssertEqual(day.exercises.map(\.reps), sourceDay.exercises.map(\.reps))
            XCTAssertEqual(day.exercises.map(\.measurement), sourceDay.exercises.map(\.measurement))
            XCTAssertEqual(
                day.exercises.map(\.durationSec?.intValue),
                sourceDay.exercises.map(\.durationSec?.intValue)
            )
            XCTAssertEqual(day.exercises.map(\.restSec), sourceDay.exercises.map(\.restSec))
            XCTAssertTrue(day.exercises.allSatisfy { $0.weightKg == nil })
        }

        let fetchedPlan = try await bridge.getPlanAsync(id: planId)
        let fetched = try XCTUnwrap(fetchedPlan)
        XCTAssertEqual(fetched.name, "Мой план")
        XCTAssertEqual(fetched.days.count, generated.days.count)

        let secondId = try await bridge.saveGeneratedPlanAsync(
            generated, profileId: profileId, name: "Второй", isActive: false, notes: ""
        )
        let all = try await bridge.listPlansAsync(profileId: profileId)
        XCTAssertEqual(all.map(\.planId), [planId, secondId])
        XCTAssertEqual(all.map(\.isActive), [true, false])

        let otherUserPlans = try await bridge.listPlansAsync(profileId: 9999)
        XCTAssertTrue(otherUserPlans.isEmpty)
        let missingPlan = try await bridge.getPlanAsync(id: 999_999)
        XCTAssertNil(missingPlan)
    }

    func testActivateAndDeletePlan() async throws {
        let profileId = try await bridge.saveProfileAsync(makeForm())
        let generated = try await bridge.generatePlanAsync(profileId: profileId, focus: .none)
        let firstId = try await bridge.saveGeneratedPlanAsync(
            generated, profileId: profileId, name: "First", isActive: true, notes: ""
        )
        let secondId = try await bridge.saveGeneratedPlanAsync(
            generated, profileId: profileId, name: "Second", isActive: false, notes: ""
        )

        let activated = try await bridge.activatePlanAsync(id: secondId)
        XCTAssertTrue(activated)
        let firstPlan = try await bridge.getPlanAsync(id: firstId)
        let secondPlan = try await bridge.getPlanAsync(id: secondId)
        let first = try XCTUnwrap(firstPlan)
        let second = try XCTUnwrap(secondPlan)
        XCTAssertFalse(first.isActive)
        XCTAssertTrue(second.isActive)

        let missingActivation = try await bridge.activatePlanAsync(id: 999_999)
        XCTAssertFalse(missingActivation)

        let deleted = try await bridge.deletePlanAsync(id: firstId)
        XCTAssertTrue(deleted)
        let deletedPlan = try await bridge.getPlanAsync(id: firstId)
        XCTAssertNil(deletedPlan)
        let remainingPlans = try await bridge.listPlansAsync(profileId: profileId)
        XCTAssertEqual(remainingPlans.map(\.planId), [secondId])

        let deletedAgain = try await bridge.deletePlanAsync(id: firstId)
        XCTAssertFalse(deletedAgain)
        let missingDeletion = try await bridge.deletePlanAsync(id: 999_999)
        XCTAssertFalse(missingDeletion)
        let activateDeleted = try await bridge.activatePlanAsync(id: firstId)
        XCTAssertFalse(activateDeleted)

        let secondAfter = try await bridge.getPlanAsync(id: secondId)
        XCTAssertTrue(try XCTUnwrap(secondAfter).isActive)
    }

    func testUpdatePlanExercise() async throws {
        let profileId = try await bridge.saveProfileAsync(makeForm())
        let generated = try await bridge.generatePlanAsync(profileId: profileId, focus: .none)
        let planId = try await bridge.saveGeneratedPlanAsync(
            generated, profileId: profileId, name: "Editable", isActive: true, notes: "Keep"
        )
        let beforePlan = try await bridge.getPlanAsync(id: planId)
        let before = try XCTUnwrap(beforePlan)
        let target = before.days[0].exercises[0]

        let updated = try await bridge.updatePlanExerciseAsync(
            planId: planId,
            dayIndex: 0,
            position: 0,
            sets: 5,
            reps: 8,
            restSec: 120,
            weightKg: 42.5
        )
        XCTAssertTrue(updated)

        let afterPlan = try await bridge.getPlanAsync(id: planId)
        let after = try XCTUnwrap(afterPlan)
        let edited = after.days[0].exercises[0]
        XCTAssertEqual(edited.exerciseId, target.exerciseId)
        XCTAssertEqual(edited.sets, 5)
        XCTAssertEqual(edited.reps, 8)
        XCTAssertEqual(edited.restSec, 120)
        XCTAssertEqual(edited.weightKg?.doubleValue ?? 0, 42.5, accuracy: 0.001)
        XCTAssertEqual(after.name, "Editable")
        XCTAssertEqual(after.notes, "Keep")
        XCTAssertTrue(after.isActive)
        XCTAssertGreaterThanOrEqual(after.updatedAt, before.updatedAt)
        XCTAssertEqual(after.days[0].exercises[1].sets, before.days[0].exercises[1].sets)

        let cleared = try await bridge.updatePlanExerciseAsync(
            planId: planId, dayIndex: 0, position: 0, sets: 4, reps: 10, restSec: 90, weightKg: nil
        )
        XCTAssertTrue(cleared)
        let clearedPlanValue = try await bridge.getPlanAsync(id: planId)
        let clearedPlan = try XCTUnwrap(clearedPlanValue)
        XCTAssertEqual(clearedPlan.days[0].exercises[0].sets, 4)
        XCTAssertEqual(clearedPlan.days[0].exercises[0].reps, 10)
        XCTAssertEqual(clearedPlan.days[0].exercises[0].restSec, 90)
        XCTAssertNil(clearedPlan.days[0].exercises[0].weightKg)
        XCTAssertTrue(clearedPlan.isActive)

        let invalidParameters: [(Int, Int, Int, Double?)] = [
            (0, 5, 60, nil),
            (21, 5, 60, nil),
            (4, 0, 60, nil),
            (4, 101, 60, nil),
            (4, 5, -1, nil),
            (4, 5, 3601, nil),
            (4, 5, 60, -1),
            (4, 5, 60, .nan),
            (4, 5, 60, .infinity),
        ]
        for (sets, reps, restSec, weightKg) in invalidParameters {
            await assertBridgeError(.validationFailed) {
                _ = try await self.bridge.updatePlanExerciseAsync(
                    planId: planId,
                    dayIndex: 0,
                    position: 0,
                    sets: sets,
                    reps: reps,
                    restSec: restSec,
                    weightKg: weightKg.map { NSNumber(value: $0) }
                )
            }
        }

        let missingDay = try await bridge.updatePlanExerciseAsync(
            planId: planId, dayIndex: 99, position: 0, sets: 4, reps: 10, restSec: 60, weightKg: nil
        )
        XCTAssertFalse(missingDay)
        let missingPosition = try await bridge.updatePlanExerciseAsync(
            planId: planId, dayIndex: 0, position: 99, sets: 4, reps: 10, restSec: 60, weightKg: nil
        )
        XCTAssertFalse(missingPosition)
        let missingPlan = try await bridge.updatePlanExerciseAsync(
            planId: 999_999, dayIndex: 0, position: 0, sets: 4, reps: 10, restSec: 60, weightKg: nil
        )
        XCTAssertFalse(missingPlan)

        let unchangedPlan = try await bridge.getPlanAsync(id: planId)
        let unchanged = try XCTUnwrap(unchangedPlan)
        XCTAssertEqual(unchanged.days[0].exercises[0].sets, 4)
        XCTAssertEqual(unchanged.days[0].exercises[0].reps, 10)
    }

    func testUpdateDurationPlanExercise() async throws {
        let profileId = try await bridge.saveProfileAsync(makeForm())
        let generated = try await bridge.generatePlanAsync(profileId: profileId, focus: .none)
        let planId = try await bridge.saveGeneratedPlanAsync(
            generated, profileId: profileId, name: "Duration", isActive: false, notes: ""
        )
        let beforePlan = try await bridge.getPlanAsync(id: planId)
        let before = try XCTUnwrap(beforePlan)
        var targetDay: Int?
        var targetPosition: Int?
        for day in before.days {
            if let entry = day.exercises.first(where: { $0.measurement == .duration }) {
                targetDay = day.dayIndex
                targetPosition = Int(entry.position)
                break
            }
        }
        let dayIndex = try XCTUnwrap(targetDay)
        let position = try XCTUnwrap(targetPosition)

        let updated = try await bridge.updatePlanExerciseAsync(
            planId: planId,
            dayIndex: dayIndex,
            position: position,
            sets: 3,
            reps: nil,
            durationSec: NSNumber(value: 50),
            restSec: 45,
            weightKg: nil
        )
        XCTAssertTrue(updated)
        let afterPlan = try await bridge.getPlanAsync(id: planId)
        let after = try XCTUnwrap(afterPlan)
        let edited = try XCTUnwrap(after.days.first { $0.dayIndex == dayIndex }?.exercises.first { $0.position == position })
        XCTAssertEqual(edited.measurement, .duration)
        XCTAssertEqual(edited.sets, 3)
        XCTAssertEqual(edited.reps, 0)
        XCTAssertEqual(edited.durationSec?.intValue, 50)
        XCTAssertEqual(edited.restSec, 45)
        XCTAssertNil(edited.weightKg)

        for duration in [0, 3601] {
            await assertBridgeError(.validationFailed) {
                _ = try await self.bridge.updatePlanExerciseAsync(
                    planId: planId,
                    dayIndex: dayIndex,
                    position: position,
                    sets: 3,
                    reps: nil,
                    durationSec: NSNumber(value: duration),
                    restSec: 45,
                    weightKg: nil
                )
            }
        }
        await assertBridgeError(.validationFailed) {
            _ = try await self.bridge.updatePlanExerciseAsync(
                planId: planId,
                dayIndex: dayIndex,
                position: position,
                sets: 3,
                reps: 10,
                durationSec: NSNumber(value: 45),
                restSec: 45,
                weightKg: nil
            )
        }
        await assertBridgeError(.validationFailed) {
            _ = try await self.bridge.updatePlanExerciseAsync(
                planId: planId,
                dayIndex: dayIndex,
                position: position,
                sets: 3,
                reps: nil,
                durationSec: NSNumber(value: 45),
                restSec: 45,
                weightKg: NSNumber(value: 10)
            )
        }
        await assertBridgeError(.validationFailed) {
            _ = try await self.bridge.updatePlanExerciseAsync(
                planId: planId,
                dayIndex: 0,
                position: 0,
                sets: 3,
                reps: 10,
                durationSec: NSNumber(value: 45),
                restSec: 45,
                weightKg: nil
            )
        }
    }

    func testConcurrentCallsAreSerialized() async throws {
        let profileId = try await bridge.saveProfileAsync(makeForm())
        let exercises = try await bridge.listExercisesAsync(filter: nil).prefix(5)

        let client = bridge!
        try await withThrowingTaskGroup(of: Void.self) { group in
            for (index, exercise) in exercises.enumerated() {
                group.addTask {
                    try await client.setOneRepMaxAsync(
                        profileId: profileId,
                        exerciseId: exercise.exerciseId,
                        weightKg: Double(index + 1) * 10
                    )
                }
            }
            try await group.waitForAll()
        }

        let maxes = try await bridge.listOneRepMaxesAsync(profileId: profileId)
        XCTAssertEqual(maxes.count, exercises.count)
        for (index, exercise) in exercises.enumerated() {
            let entry = try XCTUnwrap(maxes.first { $0.exerciseId == exercise.exerciseId })
            XCTAssertEqual(entry.weightKg, Double(index + 1) * 10, accuracy: 0.001)
            XCTAssertEqual(entry.exerciseName, exercise.name)
        }
    }

    // MARK: - Helpers

    private func makeForm(name: String = "Test User") -> WPProfileForm {
        let form = WPProfileForm()
        form.name = name
        form.ageYears = 30
        form.gender = .male
        form.heightCm = 175
        form.weightKg = 75
        form.bodyFatPct = -1
        form.trainingAgeMonths = 0
        form.level = .novice
        form.goal = .hypertrophy
        form.frequency = .days3
        form.availableEquipment = WPEquipmentMask(rawValue: 0x7FF)
        form.constraintsMask = WPHealthConstraintMask(rawValue: 0)
        form.avoidAxialLoading = false
        form.avoidSpinalFlexion = false
        form.avoidOverheadMotion = false
        form.avoidDeepKneeFlexion = false
        form.preferUnilateral = false
        form.maxSessionMinutes = nil
        form.customNotes = ""
        return form
    }

    private func exercise(named name: String) async throws -> WPExercise {
        let exercises = try await bridge.listExercisesAsync(filter: nil)
        return try XCTUnwrap(exercises.first { $0.name == name })
    }

    private func filter(
        nameContains: String = "",
        primaryMuscle: WPMuscleGroup? = nil,
        equipment: WPEquipmentMask? = nil,
        kind: WPExerciseKind? = nil,
        structure: WPExerciseStructure? = nil,
        maxDifficulty: Int? = nil
    ) -> WPExerciseFilter {
        let filter = WPExerciseFilter()
        filter.nameContains = nameContains
        if let primaryMuscle {
            filter.primaryMuscle = NSNumber(value: primaryMuscle.rawValue)
        }
        if let equipment {
            filter.equipment = NSNumber(value: equipment.rawValue)
        }
        if let kind {
            filter.kind = NSNumber(value: kind.rawValue)
        }
        if let structure {
            filter.structure = NSNumber(value: structure.rawValue)
        }
        if let maxDifficulty {
            filter.maxDifficulty = NSNumber(value: maxDifficulty)
        }
        return filter
    }

    private func assertValidationFailure(
        _ form: WPProfileForm,
        expectedCode: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async {
        do {
            _ = try await bridge.saveProfileAsync(form)
            XCTFail("Expected validation failure", file: file, line: line)
        } catch let error as NSError {
            XCTAssertEqual(error.domain, WorkoutBridgeErrorDomain, file: file, line: line)
            XCTAssertEqual(error.code, WPErrorCode.validationFailed.rawValue, file: file, line: line)
            let code = error.userInfo[WPValidationErrorCodeKey] as? String
            XCTAssertEqual(code, expectedCode, file: file, line: line)
        } catch {
            XCTFail("Unexpected error: \(error)", file: file, line: line)
        }
    }

    private func assertBridgeError(
        _ expected: WPErrorCode,
        file: StaticString = #filePath,
        line: UInt = #line,
        _ body: () async throws -> Void
    ) async {
        do {
            try await body()
            XCTFail("Expected \(expected)", file: file, line: line)
        } catch let error as NSError {
            XCTAssertEqual(error.domain, WorkoutBridgeErrorDomain, file: file, line: line)
            XCTAssertEqual(error.code, expected.rawValue, file: file, line: line)
        } catch {
            XCTFail("Unexpected error: \(error)", file: file, line: line)
        }
    }
}

private extension WorkoutBridge {
    func listProfilesAsync() async throws -> [WPProfile] {
        try await withCheckedThrowingContinuation { continuation in
            listProfiles { profiles, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: profiles ?? [])
                }
            }
        }
    }

    func getProfileAsync(id: Int64) async throws -> WPProfile? {
        try await withCheckedThrowingContinuation { continuation in
            getProfile(id: id) { profile, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: profile)
                }
            }
        }
    }

    func saveProfileAsync(_ form: WPProfileForm) async throws -> Int64 {
        try await withCheckedThrowingContinuation { continuation in
            saveProfile(form) { profileId, error in
                if let error {
                    continuation.resume(throwing: error)
                } else if let profileId {
                    continuation.resume(returning: profileId.int64Value)
                } else {
                    continuation.resume(throwing: NSError(domain: "WorkoutBridgeTests", code: -1))
                }
            }
        }
    }

    func deleteProfileAsync(profileId: Int64) async throws -> Bool {
        try await withCheckedThrowingContinuation { continuation in
            deleteProfile(id: profileId) { deleted, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: deleted)
                }
            }
        }
    }

    func listOneRepMaxesAsync(profileId: Int64) async throws -> [WPOneRepMax] {
        try await withCheckedThrowingContinuation { continuation in
            listOneRepMaxes(profileId: profileId) { maxes, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: maxes ?? [])
                }
            }
        }
    }

    func setOneRepMaxAsync(profileId: Int64, exerciseId: Int64, weightKg: Double) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            setOneRepMax(profileId: profileId, exerciseId: exerciseId, weightKg: weightKg) { error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }
    }

    func removeOneRepMaxAsync(profileId: Int64, exerciseId: Int64) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            removeOneRepMax(profileId: profileId, exerciseId: exerciseId) { error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }
    }

    func listExercisesAsync(filter: WPExerciseFilter?) async throws -> [WPExercise] {
        try await withCheckedThrowingContinuation { continuation in
            listExercises(filter: filter) { exercises, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: exercises ?? [])
                }
            }
        }
    }

    func getExerciseAsync(id: Int64) async throws -> WPExercise? {
        try await withCheckedThrowingContinuation { continuation in
            getExercise(id: id) { exercise, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: exercise)
                }
            }
        }
    }

    func generatePlanAsync(profileId: Int64, focus: WPSpecializationFocus) async throws -> WPGeneratedPlan {
        try await withCheckedThrowingContinuation { continuation in
            generatePlan(profileId: profileId, focus: focus) { plan, error in
                if let error {
                    continuation.resume(throwing: error)
                } else if let plan {
                    continuation.resume(returning: plan)
                } else {
                    continuation.resume(throwing: NSError(domain: "WorkoutBridgeTests", code: -1))
                }
            }
        }
    }

    func saveGeneratedPlanAsync(
        _ plan: WPGeneratedPlan,
        profileId: Int64,
        name: String,
        isActive: Bool,
        notes: String
    ) async throws -> Int64 {
        try await withCheckedThrowingContinuation { continuation in
            saveGeneratedPlan(plan, profileId: profileId, name: name, isActive: isActive, notes: notes) { planId, error in
                if let error {
                    continuation.resume(throwing: error)
                } else if let planId {
                    continuation.resume(returning: planId.int64Value)
                } else {
                    continuation.resume(throwing: NSError(domain: "WorkoutBridgeTests", code: -1))
                }
            }
        }
    }

    func listPlansAsync(profileId: Int64) async throws -> [WPPlanInfo] {
        try await withCheckedThrowingContinuation { continuation in
            listPlans(profileId: profileId) { plans, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: plans ?? [])
                }
            }
        }
    }

    func getPlanAsync(id: Int64) async throws -> WPPlanInfo? {
        try await withCheckedThrowingContinuation { continuation in
            getPlan(id: id) { plan, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: plan)
                }
            }
        }
    }

    func updatePlanExerciseAsync(
        planId: Int64,
        dayIndex: Int,
        position: Int,
        sets: Int,
        reps: Int?,
        durationSec: NSNumber? = nil,
        restSec: Int,
        weightKg: NSNumber?
    ) async throws -> Bool {
        try await withCheckedThrowingContinuation { continuation in
            updatePlanExercise(
                planId: planId,
                dayIndex: dayIndex,
                position: position,
                sets: sets,
                reps: reps.map { NSNumber(value: $0) },
                durationSec: durationSec,
                restSec: restSec,
                weightKg: weightKg
            ) { updated, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: updated)
                }
            }
        }
    }

    func activatePlanAsync(id: Int64) async throws -> Bool {
        try await withCheckedThrowingContinuation { continuation in
            activatePlan(id: id) { activated, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: activated)
                }
            }
        }
    }

    func deletePlanAsync(id: Int64) async throws -> Bool {
        try await withCheckedThrowingContinuation { continuation in
            deletePlan(id: id) { deleted, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: deleted)
                }
            }
        }
    }
}
