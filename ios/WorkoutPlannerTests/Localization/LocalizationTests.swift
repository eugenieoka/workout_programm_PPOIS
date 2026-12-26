import XCTest
@testable import WorkoutPlanner

final class LocalizationTests: XCTestCase {
    func testExerciseCatalogCoversAllExercises() {
        XCTAssertEqual(ExerciseCatalog.entries.count, 58)
        XCTAssertEqual(Set(ExerciseCatalog.entries.map(\.canonicalName)).count, 58)
        XCTAssertEqual(Set(ExerciseCatalog.entries.map(\.russianName)).count, 58)
        XCTAssertTrue(
            ExerciseCatalog.entries.allSatisfy {
                !$0.canonicalName.isEmpty && !$0.russianName.isEmpty && !$0.aliases.isEmpty
            }
        )

        XCTAssertEqual(
            ExerciseCatalog.localizedName(for: "Barbell Back Squat"),
            "Приседания со штангой"
        )
        XCTAssertEqual(ExerciseCatalog.localizedName(for: "Bench Press"), "Жим лёжа")
        XCTAssertEqual(
            ExerciseCatalog.localizedName(for: "Incline Barbell Bench Press"),
            "Жим штанги лёжа на наклонной скамье"
        )
        XCTAssertEqual(ExerciseCatalog.localizedName(for: "Treadmill Run"), "Бег на дорожке")
        XCTAssertEqual(ExerciseCatalog.localizedName(for: "Side Plank"), "Боковая планка")
        XCTAssertEqual(
            ExerciseCatalog.localizedName(for: "World's Greatest Stretch"),
            "Лучшая растяжка"
        )
        XCTAssertEqual(
            ExerciseCatalog.localizedName(for: "Unknown Exercise"),
            "Unknown Exercise"
        )
        XCTAssertTrue(ExerciseCatalog.aliases(for: "Barbell Back Squat").contains("присед"))
        XCTAssertEqual(ExerciseCatalog.aliases(for: "Unknown Exercise"), "")
    }

    func testExerciseSearchMatchesCanonicalRussianAndAliases() {
        XCTAssertTrue(ExerciseCatalog.matches(canonicalName: "Bench Press", query: "жим лёжа"))
        XCTAssertTrue(ExerciseCatalog.matches(canonicalName: "Bench Press", query: "ЖИМ ЛЕЖА"))
        XCTAssertTrue(ExerciseCatalog.matches(canonicalName: "Bench Press", query: "жим лежа грудь"))
        XCTAssertTrue(ExerciseCatalog.matches(canonicalName: "Bench Press", query: "BENCH"))
        XCTAssertTrue(
            ExerciseCatalog.matches(
                canonicalName: "Barbell Back Squat",
                query: "приседания со штангой"
            )
        )
        XCTAssertTrue(ExerciseCatalog.matches(canonicalName: "Barbell Back Squat", query: "присед"))
        XCTAssertTrue(ExerciseCatalog.matches(canonicalName: "Treadmill Run", query: "бег"))
        XCTAssertTrue(ExerciseCatalog.matches(canonicalName: "Treadmill Run", query: "TREADMILL"))
        XCTAssertTrue(ExerciseCatalog.matches(canonicalName: "Bench Press", query: ""))
        XCTAssertFalse(ExerciseCatalog.matches(canonicalName: "Bench Press", query: "становая"))

        let bench = makeExercise(name: "Bench Press")
        var filter = ExerciseFilter()
        filter.nameContains = "жим лёжа"
        XCTAssertTrue(filter.matches(bench))

        filter.nameContains = "жим лежа грудь"
        XCTAssertTrue(filter.matches(bench))

        filter.nameContains = "становая"
        XCTAssertFalse(filter.matches(bench))
    }

    func testDayLocalization() {
        XCTAssertEqual(DayLocalization.localizedName("Full Body"), "Всё тело")
        XCTAssertEqual(DayLocalization.localizedName("Full Body A"), "Всё тело А")
        XCTAssertEqual(DayLocalization.localizedName("Full Body B"), "Всё тело Б")
        XCTAssertEqual(DayLocalization.localizedName("Full Body C"), "Всё тело В")
        XCTAssertEqual(DayLocalization.localizedName("Upper A"), "Верх тела А")
        XCTAssertEqual(DayLocalization.localizedName("Lower B"), "Низ тела Б")
        XCTAssertEqual(DayLocalization.localizedName("Push A"), "Жим А")
        XCTAssertEqual(DayLocalization.localizedName("Pull C"), "Тяга В")
        XCTAssertEqual(DayLocalization.localizedName("Legs"), "Ноги")
        XCTAssertEqual(DayLocalization.localizedName("Unknown A"), "Unknown A")
        XCTAssertEqual(DayLocalization.localizedName(""), "")
    }

    func testWarmupAndCooldownByDayFocus() {
        XCTAssertEqual(DayLocalization.warmupTitle, "Разминка (рекомендация)")
        XCTAssertEqual(DayLocalization.cooldownTitle, "Заминка (рекомендация)")

        XCTAssertEqual(
            DayLocalization.warmupItems(for: "Upper A"),
            [
                "5–10 минут лёгкого кардио.",
                "Динамическая мобилизация: плечи, грудь, спина и локти.",
                "1–2 подхода первого упражнения с лёгкой нагрузкой.",
            ]
        )
        XCTAssertEqual(
            DayLocalization.cooldownItems(for: "Pull B"),
            [
                "5–10 минут лёгкого кардио.",
                "Статическая растяжка: спина, широчайшие, бицепсы и предплечья.",
            ]
        )
        XCTAssertEqual(
            DayLocalization.mobilityAreas(for: "Full Body A"),
            "плечи, грудь, спина, бёдра и голеностопы"
        )
        XCTAssertEqual(
            DayLocalization.stretchAreas(for: "Full Body A"),
            "грудь, спина, плечи, бёдра и икры"
        )
        XCTAssertEqual(
            DayLocalization.mobilityAreas(for: "Push A"),
            "плечи, грудь, локти и запястья"
        )
        XCTAssertEqual(
            DayLocalization.stretchAreas(for: "Push A"),
            "грудь, плечи и трицепсы"
        )
        XCTAssertEqual(
            DayLocalization.mobilityAreas(for: "Lower A"),
            "бёдра, колени и голеностопы"
        )
        XCTAssertEqual(
            DayLocalization.stretchAreas(for: "Legs A"),
            "бёдра, икры и поясница"
        )
        XCTAssertEqual(
            DayLocalization.mobilityAreas(for: "Legs A"),
            "бёдра, колени и голеностопы"
        )
        XCTAssertEqual(
            DayLocalization.mobilityAreas(for: "Unknown"),
            "плечи, спина, бёдра и голеностопы"
        )
        XCTAssertEqual(
            DayLocalization.stretchAreas(for: "Unknown"),
            "основные группы мышц"
        )
    }

    func testEnumAndMaskLabels() {
        XCTAssertEqual(
            Gender.allCases.map(WorkoutStrings.genderLabel),
            ["мужской", "женский", "другой"]
        )
        XCTAssertEqual(
            ExperienceLevel.allCases.map(WorkoutStrings.levelLabel),
            ["новичок", "средний", "продвинутый"]
        )
        XCTAssertEqual(
            TrainingGoal.allCases.map(WorkoutStrings.goalLabel),
            ["сила", "гипертрофия", "похудение", "поддержание"]
        )
        XCTAssertEqual(
            TrainingFrequency.allCases.map(WorkoutStrings.frequencyLabel),
            [
                "2 раза в неделю",
                "3 раза в неделю",
                "4 раза в неделю",
                "5 раз в неделю",
                "6 раз в неделю",
            ]
        )
        XCTAssertEqual(
            ExerciseStructure.allCases.map(WorkoutStrings.structureLabel),
            ["многосуставное", "изолирующее"]
        )
        XCTAssertEqual(
            ExerciseKind.allCases.map(WorkoutStrings.kindLabel),
            ["силовое", "олимпийское", "кардио", "мобильность"]
        )
        XCTAssertEqual(
            ExerciseMeasurement.allCases.map(WorkoutStrings.measurementLabel),
            ["повторения", "длительность"]
        )
        XCTAssertEqual(
            PurposeType.allCases.map(WorkoutStrings.purposeLabel),
            [
                "основное",
                "вспомогательное",
                "корректирующее",
                "кондиционное",
                "разминочное",
            ]
        )
        XCTAssertEqual(
            MovementPattern.allCases.map(WorkoutStrings.movementPatternLabel),
            [
                "приседание",
                "наклон",
                "выпад",
                "горизонтальный жим",
                "вертикальный жим",
                "горизонтальная тяга",
                "вертикальная тяга",
                "переноска",
                "вращение",
                "другое",
            ]
        )
        XCTAssertEqual(
            SpecializationFocus.allCases.map(WorkoutStrings.focusLabel),
            ["без специализации", "грудь", "спина", "ноги", "плечи", "руки", "пресс"]
        )
        XCTAssertEqual(WorkoutStrings.planStatusLabel(true), "активен")
        XCTAssertEqual(WorkoutStrings.planStatusLabel(false), "неактивен")

        let expectedEquipment: [(Equipment, String)] = [
            (.barbell, "штанга"),
            (.dumbbells, "гантели"),
            (.powerRack, "силовая рама"),
            (.cableMachine, "блочный тренажёр"),
            (.machines, "тренажёры"),
            (.pullUpBar, "турник"),
            (.dipStation, "брусья"),
            (.bands, "резинки"),
            (.kettlebells, "гири"),
            (.cardioMachines, "кардиотренажёры"),
            (.bench, "скамья"),
        ]
        for (equipment, label) in expectedEquipment {
            XCTAssertEqual(WorkoutStrings.equipmentLabel(equipment), label)
        }
        XCTAssertEqual(WorkoutStrings.equipmentLabel([]), "без оборудования")
        XCTAssertEqual(WorkoutStrings.equipmentListLabel([]), "без оборудования")
        XCTAssertEqual(WorkoutStrings.equipmentListLabel([.barbell, .bench]), "штанга, скамья")
        XCTAssertEqual(
            WorkoutStrings.equipmentListLabel(.all),
            expectedEquipment.map(\.1).joined(separator: ", ")
        )

        let expectedConstraints: [(HealthConstraint, String)] = [
            (.lowerBackPain, "нижняя часть спины"),
            (.kneePain, "колени"),
            (.shoulderImpingement, "плечи"),
            (.elbowTendinopathy, "локти"),
            (.wristPain, "запястья"),
            (.hipImpingement, "тазобедренные суставы"),
            (.cardiovascularIssue, "сердечно-сосудистые"),
            (.hernia, "грыжа"),
            (.custom, "другое"),
        ]
        for (constraint, label) in expectedConstraints {
            XCTAssertEqual(WorkoutStrings.healthConstraintLabel(constraint), label)
        }
        XCTAssertEqual(WorkoutStrings.healthConstraintLabel([]), "нет")
        XCTAssertEqual(WorkoutStrings.healthConstraintListLabel([]), "нет")
        XCTAssertEqual(
            WorkoutStrings.healthConstraintListLabel([.kneePain, .lowerBackPain]),
            "нижняя часть спины, колени"
        )
        XCTAssertEqual(
            WorkoutStrings.healthConstraintListLabel(.init(rawValue: 0x3FE)),
            expectedConstraints.map(\.1).joined(separator: ", ")
        )

        XCTAssertEqual(
            MuscleGroup.allCases.map(WorkoutStrings.muscleGroupLabel),
            [
                "верх груди",
                "низ груди",
                "широчайшие",
                "трапеции",
                "ромбовидные",
                "квадрицепсы",
                "ягодицы",
                "бицепс бедра",
                "икры",
                "передние дельты",
                "средние дельты",
                "задние дельты",
                "бицепс",
                "трицепс",
                "предплечья",
                "пресс",
                "косые мышцы",
                "поясница",
            ]
        )
    }

    func testAgeAndProfileHealthLabels() {
        XCTAssertEqual(WorkoutStrings.ageLabel(1), "1 год")
        XCTAssertEqual(WorkoutStrings.ageLabel(2), "2 года")
        XCTAssertEqual(WorkoutStrings.ageLabel(5), "5 лет")
        XCTAssertEqual(WorkoutStrings.ageLabel(11), "11 лет")
        XCTAssertEqual(WorkoutStrings.ageLabel(21), "21 год")
        XCTAssertEqual(WorkoutStrings.ageLabel(22), "22 года")
        XCTAssertEqual(WorkoutStrings.ageLabel(25), "25 лет")
        XCTAssertEqual(WorkoutStrings.ageLabel(30), "30 лет")
        XCTAssertEqual(WorkoutStrings.ageLabel(111), "111 лет")
        XCTAssertEqual(WorkoutStrings.ageLabel(112), "112 лет")
        XCTAssertEqual(WorkoutStrings.ageLabel(121), "121 год")

        let emptyHealth = makeProfile(
            healthConstraints: [],
            avoidAxialLoading: false,
            avoidSpinalFlexion: false,
            avoidOverheadMotion: false,
            avoidDeepKneeFlexion: false,
            preferUnilateral: false
        )
        XCTAssertEqual(WorkoutStrings.profileHealthLabel(for: emptyHealth), "нет")

        let constrained = makeProfile(
            healthConstraints: [.lowerBackPain, .kneePain],
            avoidAxialLoading: true,
            avoidSpinalFlexion: false,
            avoidOverheadMotion: false,
            avoidDeepKneeFlexion: true,
            preferUnilateral: true
        )
        XCTAssertEqual(
            WorkoutStrings.profileHealthLabel(for: constrained),
            "нижняя часть спины, колени, избегать осевой нагрузки, избегать глубокого сгибания коленей, предпочитать односторонние упражнения"
        )
    }

    func testExerciseMediaStrings() {
        XCTAssertEqual(WorkoutStrings.exerciseMediaSectionTitle, "Иллюстрации")
        XCTAssertEqual(WorkoutStrings.exerciseMediaStartCaption, "Исходное положение")
        XCTAssertEqual(WorkoutStrings.exerciseMediaPeakCaption, "Конечная позиция")
        XCTAssertEqual(WorkoutStrings.exerciseMediaMainCaption, "Техника выполнения")
        XCTAssertEqual(
            WorkoutStrings.exerciseMediaCaption(for: .start),
            "Исходное положение"
        )
        XCTAssertEqual(
            WorkoutStrings.exerciseMediaCaption(for: .peak),
            "Конечная позиция"
        )
        XCTAssertEqual(
            WorkoutStrings.exerciseMediaCaption(for: .main),
            "Техника выполнения"
        )
        XCTAssertEqual(
            WorkoutStrings.exerciseMediaAccessibilityLabel(
                exerciseName: ExerciseCatalog.localizedName(for: "Barbell Back Squat"),
                phase: .start
            ),
            "Приседания со штангой: исходное положение"
        )
        XCTAssertEqual(
            WorkoutStrings.exerciseMediaAccessibilityLabel(
                exerciseName: ExerciseCatalog.localizedName(for: "Treadmill Run"),
                phase: .main
            ),
            "Бег на дорожке: техника выполнения"
        )
    }

    func testExerciseFeaturesLabel() {
        XCTAssertEqual(
            WorkoutStrings.exerciseFeaturesLabel(for: makeExercise(name: "Bench Press")),
            "нет"
        )
        let squat = makeExercise(
            name: "Barbell Back Squat",
            isPowerliftingLift: true,
            hasAxialLoading: true,
            hasSpinalFlexion: false,
            hasOverheadMotion: false,
            hasDeepKneeFlexion: true,
            isUnilateral: false
        )
        XCTAssertEqual(
            WorkoutStrings.exerciseFeaturesLabel(for: squat),
            "пауэрлифтинговое упражнение, осевая нагрузка, глубокое сгибание коленей"
        )
        let lunge = makeExercise(
            name: "Walking Lunge",
            isPowerliftingLift: false,
            hasAxialLoading: false,
            hasSpinalFlexion: true,
            hasOverheadMotion: true,
            hasDeepKneeFlexion: false,
            isUnilateral: true
        )
        XCTAssertEqual(
            WorkoutStrings.exerciseFeaturesLabel(for: lunge),
            "сгибание позвоночника, движения над головой, одностороннее упражнение"
        )
    }

    func testPlanLabelsAndFormatting() {
        XCTAssertEqual(WorkoutStrings.specializationNote(for: .none), "")
        XCTAssertEqual(
            WorkoutStrings.specializationNote(for: .chest),
            "Специализация: грудь"
        )
        XCTAssertEqual(
            WorkoutStrings.specializationNote(for: .legs),
            "Специализация: ноги"
        )
        XCTAssertEqual(
            WorkoutStrings.planDayTitle(dayIndex: 0, canonicalName: "Full Body A"),
            "День 1: Всё тело А"
        )
        XCTAssertEqual(
            WorkoutStrings.planDayTitle(dayIndex: 2, canonicalName: "Push B"),
            "День 3: Жим Б"
        )
        XCTAssertEqual(
            WorkoutStrings.planDayTitle(dayIndex: 0, canonicalName: ""),
            "День 1"
        )
        XCTAssertEqual(
            WorkoutFormat.prescription(sets: 4, reps: 5, restSec: 270),
            "4 × 5 · отдых 270 сек"
        )
        XCTAssertEqual(
            WorkoutFormat.prescription(sets: 3, durationSec: 45, restSec: 60),
            "3 × 45 сек · отдых 60 сек"
        )
        XCTAssertEqual(WorkoutFormat.approximateWeight(85), "вес ≈ 85 кг")
        XCTAssertEqual(WorkoutFormat.daysPerWeek(1), "1 день в неделю")
        XCTAssertEqual(WorkoutFormat.daysPerWeek(2), "2 дня в неделю")
        XCTAssertEqual(WorkoutFormat.daysPerWeek(5), "5 дней в неделю")
        XCTAssertEqual(WorkoutFormat.daysPerWeek(11), "11 дней в неделю")
        XCTAssertEqual(WorkoutFormat.daysPerWeek(21), "21 день в неделю")
        XCTAssertEqual(WorkoutFormat.daysPerWeek(22), "22 дня в неделю")
        XCTAssertEqual(WorkoutStrings.errorPlanNotFound, "План не найден.")
        XCTAssertEqual(WorkoutStrings.activatePlan, "Активировать план")
        XCTAssertEqual(WorkoutStrings.deletePlanTitle, "Удалить план?")
        XCTAssertEqual(WorkoutStrings.setsField, "Подходы")
        XCTAssertEqual(WorkoutStrings.repsField, "Повторения")
        XCTAssertEqual(WorkoutStrings.durationField, "Длительность подхода, с")
        XCTAssertEqual(WorkoutStrings.restField, "Отдых")
        XCTAssertEqual(WorkoutStrings.measurementField, "Измерение")
        XCTAssertEqual(WorkoutStrings.specifyWeight, "Указать вес")
        XCTAssertEqual(
            WorkoutStrings.validationPlanSets,
            "Количество подходов — от 1 до 20."
        )
        XCTAssertEqual(
            WorkoutStrings.validationPlanReps,
            "Количество повторений — от 1 до 100."
        )
        XCTAssertEqual(
            WorkoutStrings.validationPlanDuration,
            "Длительность подхода — от 1 до 3600 секунд."
        )
        XCTAssertEqual(
            WorkoutStrings.validationPlanRest,
            "Отдых должен быть от 0 до 3600 секунд."
        )
        XCTAssertEqual(
            WorkoutStrings.validationPlanWeight,
            "Вес должен быть от 0 до 1000 кг."
        )
        XCTAssertEqual(
            WorkoutStrings.planExerciseUpdateFailed,
            "Не удалось обновить упражнение. Проверьте параметры."
        )
    }

    func testWorkoutErrorMessages() {
        XCTAssertEqual(
            WorkoutError.validation(code: "INVALID_NAME").message,
            WorkoutStrings.validationInvalidName
        )
        XCTAssertEqual(
            WorkoutError.validation(code: nil).message,
            WorkoutStrings.validationDefault
        )
        XCTAssertEqual(WorkoutError.database.message, WorkoutStrings.errorDatabase)
        XCTAssertEqual(WorkoutError.emptyPlan.message, WorkoutStrings.errorEmptyPlan)
        XCTAssertEqual(
            WorkoutError.unsupportedMeasurement.message,
            WorkoutStrings.errorUnsupportedMeasurement
        )
        let unsupported = NSError(
            domain: WorkoutBridgeErrorDomain,
            code: WPErrorCode.unsupportedMeasurement.rawValue
        )
        XCTAssertEqual(WorkoutError(error: unsupported), .unsupportedMeasurement)

        let missingProfile = NSError(
            domain: WorkoutBridgeErrorDomain,
            code: WPErrorCode.profileNotFound.rawValue
        )
        XCTAssertEqual(
            WorkoutError.message(for: missingProfile),
            WorkoutStrings.errorProfileNotFound
        )

        let invalidHeight = NSError(
            domain: WorkoutBridgeErrorDomain,
            code: WPErrorCode.validationFailed.rawValue,
            userInfo: [WPValidationErrorCodeKey: "HEIGHT_OUT_OF_RANGE"]
        )
        XCTAssertEqual(
            WorkoutError.message(for: invalidHeight),
            WorkoutStrings.validationHeightOutOfRange
        )

        let foreign = NSError(domain: "UnexpectedDomain", code: 1)
        XCTAssertEqual(WorkoutError.message(for: foreign), WorkoutStrings.errorUnknown)
    }

    private func makeProfile(
        healthConstraints: HealthConstraint,
        avoidAxialLoading: Bool,
        avoidSpinalFlexion: Bool,
        avoidOverheadMotion: Bool,
        avoidDeepKneeFlexion: Bool,
        preferUnilateral: Bool
    ) -> UserProfile {
        let now = Date(timeIntervalSince1970: 0)
        return UserProfile(
            id: 1,
            name: "Тест",
            ageYears: 30,
            gender: .male,
            heightCm: 175,
            weightKg: 75,
            bodyFatPct: -1,
            trainingAgeMonths: 0,
            level: .novice,
            goal: .hypertrophy,
            frequency: .days3,
            availableEquipment: .all,
            healthConstraints: healthConstraints,
            avoidAxialLoading: avoidAxialLoading,
            avoidSpinalFlexion: avoidSpinalFlexion,
            avoidOverheadMotion: avoidOverheadMotion,
            avoidDeepKneeFlexion: avoidDeepKneeFlexion,
            preferUnilateral: preferUnilateral,
            maxSessionMinutes: nil,
            customNotes: "",
            bmi: 24.49,
            bmrKcal: 1700,
            tdeeKcal: 2300,
            ffmi: 0,
            targetCalories: 2600,
            createdAt: now,
            updatedAt: now
        )
    }

    private func makeExercise(
        name: String,
        isPowerliftingLift: Bool = false,
        hasAxialLoading: Bool = false,
        hasSpinalFlexion: Bool = false,
        hasOverheadMotion: Bool = false,
        hasDeepKneeFlexion: Bool = false,
        isUnilateral: Bool = false
    ) -> Exercise {
        Exercise(
            id: 1,
            name: name,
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
            isPowerliftingLift: isPowerliftingLift,
            hasAxialLoading: hasAxialLoading,
            hasSpinalFlexion: hasSpinalFlexion,
            hasOverheadMotion: hasOverheadMotion,
            hasDeepKneeFlexion: hasDeepKneeFlexion,
            isUnilateral: isUnilateral,
            regressionId: nil,
            progressionId: nil,
            selectionPriority: 100
        )
    }
}
