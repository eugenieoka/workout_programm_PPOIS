import Foundation

enum BridgeMapping {
    static func userProfile(_ wp: WPProfile) -> UserProfile {
        UserProfile(
            id: wp.profileId,
            name: wp.name,
            ageYears: wp.ageYears,
            gender: Gender(rawValue: wp.gender.rawValue) ?? .other,
            heightCm: wp.heightCm,
            weightKg: wp.weightKg,
            bodyFatPct: wp.bodyFatPct,
            trainingAgeMonths: wp.trainingAgeMonths,
            level: ExperienceLevel(rawValue: wp.level.rawValue) ?? .novice,
            goal: TrainingGoal(rawValue: wp.goal.rawValue) ?? .hypertrophy,
            frequency: TrainingFrequency(rawValue: wp.frequency.rawValue) ?? .days3,
            availableEquipment: Equipment(rawValue: wp.availableEquipment.rawValue),
            healthConstraints: HealthConstraint(rawValue: wp.constraintsMask.rawValue),
            avoidAxialLoading: wp.avoidAxialLoading,
            avoidSpinalFlexion: wp.avoidSpinalFlexion,
            avoidOverheadMotion: wp.avoidOverheadMotion,
            avoidDeepKneeFlexion: wp.avoidDeepKneeFlexion,
            preferUnilateral: wp.preferUnilateral,
            maxSessionMinutes: wp.maxSessionMinutes?.intValue,
            customNotes: wp.customNotes,
            bmi: wp.bmi,
            bmrKcal: wp.bmrKcal,
            tdeeKcal: wp.tdeeKcal,
            ffmi: wp.ffmi,
            targetCalories: wp.targetCalories,
            createdAt: wp.createdAt,
            updatedAt: wp.updatedAt
        )
    }

    static func profileForm(_ form: ProfileFormData) -> WPProfileForm {
        let wp = WPProfileForm()
        wp.profileId = form.id ?? 0
        wp.name = form.name
        wp.ageYears = form.ageYears
        wp.gender = WPGender(rawValue: form.gender.rawValue) ?? .male
        wp.heightCm = form.heightCm
        wp.weightKg = form.weightKg
        wp.bodyFatPct = form.bodyFatPct
        wp.trainingAgeMonths = form.trainingAgeMonths
        wp.level = WPExperienceLevel(rawValue: form.level.rawValue) ?? .novice
        wp.goal = WPTrainingGoal(rawValue: form.goal.rawValue) ?? .hypertrophy
        wp.frequency = WPTrainingFrequency(rawValue: form.frequency.rawValue) ?? .days3
        wp.availableEquipment = WPEquipmentMask(rawValue: form.availableEquipment.rawValue)
        wp.constraintsMask = WPHealthConstraintMask(rawValue: form.healthConstraints.rawValue)
        wp.avoidAxialLoading = form.avoidAxialLoading
        wp.avoidSpinalFlexion = form.avoidSpinalFlexion
        wp.avoidOverheadMotion = form.avoidOverheadMotion
        wp.avoidDeepKneeFlexion = form.avoidDeepKneeFlexion
        wp.preferUnilateral = form.preferUnilateral
        wp.maxSessionMinutes = form.maxSessionMinutes.map { NSNumber(value: $0) }
        wp.customNotes = form.customNotes
        return wp
    }

    static func oneRepMax(_ wp: WPOneRepMax) -> OneRepMax {
        OneRepMax(
            exerciseId: wp.exerciseId,
            exerciseName: wp.exerciseName,
            weightKg: wp.weightKg
        )
    }

    static func exercise(_ wp: WPExercise) -> Exercise {
        Exercise(
            id: wp.exerciseId,
            name: wp.name,
            exerciseDescription: wp.exerciseDescription,
            primaryMuscle: MuscleGroup(rawValue: wp.primaryMuscle.rawValue) ?? .chestUpper,
            secondaryMuscles: wp.secondaryMuscles.compactMap {
                MuscleGroup(rawValue: $0.intValue)
            },
            structure: ExerciseStructure(rawValue: wp.structure.rawValue) ?? .compound,
            kind: ExerciseKind(rawValue: wp.kind.rawValue) ?? .resistance,
            measurement: ExerciseMeasurement(rawValue: wp.measurement.rawValue) ?? .reps,
            purposeType: PurposeType(rawValue: wp.purposeType.rawValue) ?? .main,
            movementPattern: MovementPattern(rawValue: wp.movementPattern.rawValue) ?? .other,
            requiredEquipment: Equipment(rawValue: wp.requiredEquipment.rawValue),
            optionalEquipment: Equipment(rawValue: wp.optionalEquipment.rawValue),
            difficulty: wp.difficulty,
            met: wp.met,
            estimatedSetDurationSec: wp.estimatedSetDurationSec,
            instructions: wp.instructions,
            videoUrl: wp.videoUrl,
            isPowerliftingLift: wp.isPowerliftingLift,
            hasAxialLoading: wp.hasAxialLoading,
            hasSpinalFlexion: wp.hasSpinalFlexion,
            hasOverheadMotion: wp.hasOverheadMotion,
            hasDeepKneeFlexion: wp.hasDeepKneeFlexion,
            isUnilateral: wp.isUnilateral,
            regressionId: wp.regressionId?.int64Value,
            progressionId: wp.progressionId?.int64Value,
            selectionPriority: wp.selectionPriority
        )
    }

    static func exerciseFilter(_ filter: ExerciseFilter?) -> WPExerciseFilter? {
        guard let filter else { return nil }
        let wp = WPExerciseFilter()
        wp.nameContains = ""
        if let primaryMuscle = filter.primaryMuscle {
            wp.primaryMuscle = NSNumber(value: primaryMuscle.rawValue)
        }
        if let equipment = filter.equipment {
            wp.equipment = NSNumber(value: equipment.rawValue)
        }
        if let kind = filter.kind {
            wp.kind = NSNumber(value: kind.rawValue)
        }
        if let structure = filter.structure {
            wp.structure = NSNumber(value: structure.rawValue)
        }
        if let maxDifficulty = filter.maxDifficulty {
            wp.maxDifficulty = NSNumber(value: maxDifficulty)
        }
        return wp
    }

    static func generatedPlan(_ wp: WPGeneratedPlan) -> GeneratedPlan {
        GeneratedPlan(
            id: UUID(),
            focus: SpecializationFocus(rawValue: wp.focus.rawValue) ?? .none,
            days: wp.days.map { day in
                GeneratedDay(
                    dayIndex: day.dayIndex,
                    name: day.name,
                    exercises: day.exercises.map { exercise in
                        GeneratedExercise(
                            exerciseId: exercise.exerciseId,
                            exerciseName: exercise.exerciseName,
                            sets: exercise.sets,
                            reps: exercise.reps,
                            restSec: exercise.restSec,
                            weightKg: exercise.weightKg?.doubleValue,
                            measurement: ExerciseMeasurement(rawValue: exercise.measurement.rawValue) ?? .reps,
                            durationSec: exercise.durationSec?.intValue
                        )
                    }
                )
            }
        )
    }

    static func focus(_ focus: SpecializationFocus) -> WPSpecializationFocus {
        WPSpecializationFocus(rawValue: focus.rawValue) ?? .none
    }

    static func plan(_ wp: WPPlanInfo) -> PlanInfo {
        PlanInfo(
            id: wp.planId,
            userId: wp.userId,
            name: wp.name,
            goal: TrainingGoal(rawValue: wp.goal.rawValue) ?? .hypertrophy,
            daysPerWeek: wp.daysPerWeek,
            isActive: wp.isActive,
            notes: wp.notes,
            createdAt: wp.createdAt,
            updatedAt: wp.updatedAt,
            days: wp.days.map { day in
                PlanDayInfo(
                    dayIndex: day.dayIndex,
                    name: day.name,
                    exercises: day.exercises.map { exercise in
                        PlanExerciseInfo(
                            position: exercise.position,
                            exerciseId: exercise.exerciseId,
                            exerciseName: exercise.exerciseName,
                            sets: exercise.sets,
                            reps: exercise.reps,
                            restSec: exercise.restSec,
                            weightKg: exercise.weightKg?.doubleValue,
                            notes: exercise.notes,
                            measurement: ExerciseMeasurement(rawValue: exercise.measurement.rawValue) ?? .reps,
                            durationSec: exercise.durationSec?.intValue
                        )
                    }
                )
            }
        )
    }
}

extension WorkoutError {
    init(error: Error) {
        let nsError = error as NSError
        guard nsError.domain == WorkoutBridgeErrorDomain else {
            self = .unknown
            return
        }
        switch nsError.code {
        case WPErrorCode.validationFailed.rawValue:
            self = .validation(code: nsError.userInfo[WPValidationErrorCodeKey] as? String)
        case WPErrorCode.database.rawValue:
            self = .database
        case WPErrorCode.profileNotFound.rawValue:
            self = .profileNotFound
        case WPErrorCode.exerciseNotFound.rawValue:
            self = .exerciseNotFound
        case WPErrorCode.emptyPlan.rawValue:
            self = .emptyPlan
        case WPErrorCode.invalidArgument.rawValue:
            self = .invalidArgument
        case WPErrorCode.unsupportedMeasurement.rawValue:
            self = .unsupportedMeasurement
        default:
            self = .unknown
        }
    }
}
