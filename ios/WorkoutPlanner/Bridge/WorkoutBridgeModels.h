#pragma once

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

extern NSErrorDomain const WorkoutBridgeErrorDomain;

typedef NS_ENUM(NSInteger, WPErrorCode) {
    WPErrorUnknown = 1,
    WPErrorValidationFailed = 2,
    WPErrorDatabase = 3,
    WPErrorProfileNotFound = 100,
    WPErrorExerciseNotFound = 101,
    WPErrorEmptyPlan = 102,
    WPErrorInvalidArgument = 103,
    WPErrorUnsupportedMeasurement = 104,
};

extern NSErrorUserInfoKey const WPValidationErrorCodeKey;

typedef NS_ENUM(NSInteger, WPGender) {
    WPGenderMale = 0,
    WPGenderFemale = 1,
    WPGenderOther = 2,
};

typedef NS_ENUM(NSInteger, WPExperienceLevel) {
    WPExperienceLevelNovice = 0,
    WPExperienceLevelIntermediate = 1,
    WPExperienceLevelAdvanced = 2,
};

typedef NS_ENUM(NSInteger, WPTrainingGoal) {
    WPTrainingGoalStrength = 0,
    WPTrainingGoalHypertrophy = 1,
    WPTrainingGoalWeightLoss = 2,
    WPTrainingGoalMaintenance = 3,
};

typedef NS_ENUM(NSInteger, WPTrainingFrequency) {
    WPTrainingFrequencyDays2 = 2,
    WPTrainingFrequencyDays3 = 3,
    WPTrainingFrequencyDays4 = 4,
    WPTrainingFrequencyDays5 = 5,
    WPTrainingFrequencyDays6 = 6,
};

typedef NS_ENUM(NSInteger, WPSpecializationFocus) {
    WPSpecializationFocusNone = 0,
    WPSpecializationFocusChest = 1,
    WPSpecializationFocusBack = 2,
    WPSpecializationFocusLegs = 3,
    WPSpecializationFocusShoulders = 4,
    WPSpecializationFocusArms = 5,
    WPSpecializationFocusCore = 6,
};

typedef NS_ENUM(NSInteger, WPMuscleGroup) {
    WPMuscleGroupChestUpper = 0,
    WPMuscleGroupChestLower = 1,
    WPMuscleGroupBackLats = 2,
    WPMuscleGroupBackTraps = 3,
    WPMuscleGroupBackRhomboids = 4,
    WPMuscleGroupLegsQuads = 5,
    WPMuscleGroupLegsGlutes = 6,
    WPMuscleGroupLegsHamstrings = 7,
    WPMuscleGroupLegsCalves = 8,
    WPMuscleGroupShouldersFront = 9,
    WPMuscleGroupShouldersSide = 10,
    WPMuscleGroupShouldersRear = 11,
    WPMuscleGroupArmsBiceps = 12,
    WPMuscleGroupArmsTriceps = 13,
    WPMuscleGroupArmsForearms = 14,
    WPMuscleGroupCoreAbs = 15,
    WPMuscleGroupCoreObliques = 16,
    WPMuscleGroupCoreLowerBack = 17,
};

typedef NS_OPTIONS(NSUInteger, WPEquipmentMask) {
    WPEquipmentNone = 0,
    WPEquipmentBarbell = 1 << 0,
    WPEquipmentDumbbells = 1 << 1,
    WPEquipmentPowerRack = 1 << 2,
    WPEquipmentCableMachine = 1 << 3,
    WPEquipmentMachines = 1 << 4,
    WPEquipmentPullUpBar = 1 << 5,
    WPEquipmentDipStation = 1 << 6,
    WPEquipmentBands = 1 << 7,
    WPEquipmentKettlebells = 1 << 8,
    WPEquipmentCardioMachines = 1 << 9,
    WPEquipmentBench = 1 << 10,
};

typedef NS_OPTIONS(NSUInteger, WPHealthConstraintMask) {
    WPHealthConstraintNone = 0,
    WPHealthConstraintLowerBackPain = 1 << 1,
    WPHealthConstraintKneePain = 1 << 2,
    WPHealthConstraintShoulderImpingement = 1 << 3,
    WPHealthConstraintElbowTendinopathy = 1 << 4,
    WPHealthConstraintWristPain = 1 << 5,
    WPHealthConstraintHipImpingement = 1 << 6,
    WPHealthConstraintCardiovascularIssue = 1 << 7,
    WPHealthConstraintHernia = 1 << 8,
    WPHealthConstraintCustom = 1 << 9,
};

typedef NS_ENUM(NSInteger, WPExerciseStructure) {
    WPExerciseStructureCompound = 0,
    WPExerciseStructureIsolation = 1,
};

typedef NS_ENUM(NSInteger, WPExerciseKind) {
    WPExerciseKindResistance = 0,
    WPExerciseKindOlympic = 1,
    WPExerciseKindCardio = 2,
    WPExerciseKindMobility = 3,
};

typedef NS_ENUM(NSInteger, WPExerciseMeasurement) {
    WPExerciseMeasurementReps = 0,
    WPExerciseMeasurementDuration = 1,
};

typedef NS_ENUM(NSInteger, WPPurposeType) {
    WPPurposeTypeMain = 0,
    WPPurposeTypeAccessory = 1,
    WPPurposeTypeCorrective = 2,
    WPPurposeTypeConditioning = 3,
    WPPurposeTypeWarmup = 4,
};

typedef NS_ENUM(NSInteger, WPMovementPattern) {
    WPMovementPatternSquat = 0,
    WPMovementPatternHinge = 1,
    WPMovementPatternLunge = 2,
    WPMovementPatternPushHorizontal = 3,
    WPMovementPatternPushVertical = 4,
    WPMovementPatternPullHorizontal = 5,
    WPMovementPatternPullVertical = 6,
    WPMovementPatternCarry = 7,
    WPMovementPatternRotation = 8,
    WPMovementPatternOther = 9,
};

@interface WPProfile : NSObject
@property (nonatomic, assign) int64_t profileId;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) NSInteger ageYears;
@property (nonatomic, assign) WPGender gender;
@property (nonatomic, assign) double heightCm;
@property (nonatomic, assign) double weightKg;
@property (nonatomic, assign) double bodyFatPct;
@property (nonatomic, assign) NSInteger trainingAgeMonths;
@property (nonatomic, assign) WPExperienceLevel level;
@property (nonatomic, assign) WPTrainingGoal goal;
@property (nonatomic, assign) WPTrainingFrequency frequency;
@property (nonatomic, assign) WPEquipmentMask availableEquipment;
@property (nonatomic, assign) WPHealthConstraintMask constraintsMask;
@property (nonatomic, assign) BOOL avoidAxialLoading;
@property (nonatomic, assign) BOOL avoidSpinalFlexion;
@property (nonatomic, assign) BOOL avoidOverheadMotion;
@property (nonatomic, assign) BOOL avoidDeepKneeFlexion;
@property (nonatomic, assign) BOOL preferUnilateral;
@property (nonatomic, strong, nullable) NSNumber *maxSessionMinutes;
@property (nonatomic, copy) NSString *customNotes;
@property (nonatomic, assign) double bmi;
@property (nonatomic, assign) double bmrKcal;
@property (nonatomic, assign) double tdeeKcal;
@property (nonatomic, assign) double ffmi;
@property (nonatomic, assign) double targetCalories;
@property (nonatomic, strong) NSDate *createdAt;
@property (nonatomic, strong) NSDate *updatedAt;
@end

@interface WPProfileForm : NSObject
@property (nonatomic, assign) int64_t profileId;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) NSInteger ageYears;
@property (nonatomic, assign) WPGender gender;
@property (nonatomic, assign) double heightCm;
@property (nonatomic, assign) double weightKg;
@property (nonatomic, assign) double bodyFatPct;
@property (nonatomic, assign) NSInteger trainingAgeMonths;
@property (nonatomic, assign) WPExperienceLevel level;
@property (nonatomic, assign) WPTrainingGoal goal;
@property (nonatomic, assign) WPTrainingFrequency frequency;
@property (nonatomic, assign) WPEquipmentMask availableEquipment;
@property (nonatomic, assign) WPHealthConstraintMask constraintsMask;
@property (nonatomic, assign) BOOL avoidAxialLoading;
@property (nonatomic, assign) BOOL avoidSpinalFlexion;
@property (nonatomic, assign) BOOL avoidOverheadMotion;
@property (nonatomic, assign) BOOL avoidDeepKneeFlexion;
@property (nonatomic, assign) BOOL preferUnilateral;
@property (nonatomic, strong, nullable) NSNumber *maxSessionMinutes;
@property (nonatomic, copy) NSString *customNotes;
@end

@interface WPExercise : NSObject
@property (nonatomic, assign) int64_t exerciseId;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *exerciseDescription;
@property (nonatomic, assign) WPMuscleGroup primaryMuscle;
@property (nonatomic, copy) NSArray<NSNumber *> *secondaryMuscles;
@property (nonatomic, assign) WPExerciseStructure structure;
@property (nonatomic, assign) WPExerciseKind kind;
@property (nonatomic, assign) WPExerciseMeasurement measurement;
@property (nonatomic, assign) WPPurposeType purposeType;
@property (nonatomic, assign) WPMovementPattern movementPattern;
@property (nonatomic, assign) WPEquipmentMask requiredEquipment;
@property (nonatomic, assign) WPEquipmentMask optionalEquipment;
@property (nonatomic, assign) NSInteger difficulty;
@property (nonatomic, assign) double met;
@property (nonatomic, assign) NSInteger estimatedSetDurationSec;
@property (nonatomic, copy) NSString *instructions;
@property (nonatomic, copy) NSString *videoUrl;
@property (nonatomic, assign) BOOL isPowerliftingLift;
@property (nonatomic, assign) BOOL hasAxialLoading;
@property (nonatomic, assign) BOOL hasSpinalFlexion;
@property (nonatomic, assign) BOOL hasOverheadMotion;
@property (nonatomic, assign) BOOL hasDeepKneeFlexion;
@property (nonatomic, assign) BOOL isUnilateral;
@property (nonatomic, strong, nullable) NSNumber *regressionId;
@property (nonatomic, strong, nullable) NSNumber *progressionId;
@property (nonatomic, assign) NSInteger selectionPriority;
@end

@interface WPExerciseFilter : NSObject
@property (nonatomic, copy) NSString *nameContains;
@property (nonatomic, strong, nullable) NSNumber *primaryMuscle;
@property (nonatomic, strong, nullable) NSNumber *equipment;
@property (nonatomic, strong, nullable) NSNumber *kind;
@property (nonatomic, strong, nullable) NSNumber *structure;
@property (nonatomic, strong, nullable) NSNumber *maxDifficulty;
@end

@interface WPOneRepMax : NSObject
@property (nonatomic, assign) int64_t exerciseId;
@property (nonatomic, copy) NSString *exerciseName;
@property (nonatomic, assign) double weightKg;
@end

@interface WPGeneratedExercise : NSObject
@property (nonatomic, assign) int64_t exerciseId;
@property (nonatomic, copy) NSString *exerciseName;
@property (nonatomic, assign) WPExerciseMeasurement measurement;
@property (nonatomic, assign) NSInteger sets;
@property (nonatomic, assign) NSInteger reps;
@property (nonatomic, strong, nullable) NSNumber *durationSec;
@property (nonatomic, assign) NSInteger restSec;
@property (nonatomic, strong, nullable) NSNumber *weightKg;
@end

@interface WPGeneratedDay : NSObject
@property (nonatomic, assign) NSInteger dayIndex;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSArray<WPGeneratedExercise *> *exercises;
@end

@interface WPGeneratedPlan : NSObject
@property (nonatomic, assign) WPSpecializationFocus focus;
@property (nonatomic, copy) NSArray<WPGeneratedDay *> *days;
@end

@interface WPPlanExerciseInfo : NSObject
@property (nonatomic, assign) NSInteger position;
@property (nonatomic, assign) int64_t exerciseId;
@property (nonatomic, copy) NSString *exerciseName;
@property (nonatomic, assign) WPExerciseMeasurement measurement;
@property (nonatomic, assign) NSInteger sets;
@property (nonatomic, assign) NSInteger reps;
@property (nonatomic, strong, nullable) NSNumber *durationSec;
@property (nonatomic, assign) NSInteger restSec;
@property (nonatomic, strong, nullable) NSNumber *weightKg;
@property (nonatomic, copy) NSString *notes;
@end

@interface WPDayInfo : NSObject
@property (nonatomic, assign) NSInteger dayIndex;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSArray<WPPlanExerciseInfo *> *exercises;
@end

@interface WPPlanInfo : NSObject
@property (nonatomic, assign) int64_t planId;
@property (nonatomic, assign) int64_t userId;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) WPTrainingGoal goal;
@property (nonatomic, assign) NSInteger daysPerWeek;
@property (nonatomic, assign) BOOL isActive;
@property (nonatomic, copy) NSString *notes;
@property (nonatomic, strong) NSDate *createdAt;
@property (nonatomic, strong) NSDate *updatedAt;
@property (nonatomic, copy) NSArray<WPDayInfo *> *days;
@end

NS_ASSUME_NONNULL_END
