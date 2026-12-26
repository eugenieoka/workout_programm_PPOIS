#import "WorkoutBridge.h"
#import "WorkoutBridgeModels.h"

#import <objc/runtime.h>

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <functional>
#include <map>
#include <memory>
#include <optional>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

#include "app/DatabaseInitializer.h"
#include "app/ExerciseFilter.h"
#include "app/PlanInfo.h"
#include "app/ServiceError.h"
#include "app/WorkoutService.h"
#include "core/Exercise.h"
#include "core/Specialization.h"
#include "core/User.h"
#include "core/WorkoutPlan.h"

NSErrorDomain const WorkoutBridgeErrorDomain = @"WorkoutBridgeErrorDomain";
NSErrorUserInfoKey const WPValidationErrorCodeKey = @"WPValidationErrorCode";

namespace {

class BridgeValidationError : public std::exception {
public:
    explicit BridgeValidationError(workout::core::ValidationResult result)
        : result_(std::move(result)),
          message_(result_.toString()) {}

    [[nodiscard]] const char* what() const noexcept override { return message_.c_str(); }
    [[nodiscard]] const workout::core::ValidationResult& result() const noexcept { return result_; }

private:
    workout::core::ValidationResult result_;
    std::string message_;
};

NSString *ToNSString(const std::string& value) {
    NSString *string = [[NSString alloc] initWithBytes:value.data()
                                                length:value.size()
                                              encoding:NSUTF8StringEncoding];
    return string ?: @"";
}

std::string ToStdString(NSString *value) {
    if (value == nil) {
        return {};
    }
    const char *utf8 = value.UTF8String;
    return utf8 ? std::string(utf8) : std::string{};
}

NSDate *ToNSDate(std::chrono::system_clock::time_point timePoint) {
    const auto millis = std::chrono::duration_cast<std::chrono::milliseconds>(
        timePoint.time_since_epoch()).count();
    return [NSDate dateWithTimeIntervalSince1970:static_cast<NSTimeInterval>(millis) / 1000.0];
}

NSNumber *NullableDouble(const std::optional<double>& value) {
    return value ? @(*value) : nil;
}

NSError *MakeError(WPErrorCode code, NSString *message, NSDictionary *extra = nil) {
    NSMutableDictionary *info = [NSMutableDictionary dictionary];
    info[NSLocalizedDescriptionKey] = message;
    if (extra != nil) {
        [info addEntriesFromDictionary:extra];
    }
    return [NSError errorWithDomain:WorkoutBridgeErrorDomain code:code userInfo:info];
}

NSError *MapException(const std::exception& exception) {
    if (const auto* validation = dynamic_cast<const BridgeValidationError*>(&exception)) {
        const auto& result = validation->result();
        NSDictionary *extra = result.errorCodes.empty()
            ? nil
            : @{WPValidationErrorCodeKey: ToNSString(result.errorCodes.front())};
        return MakeError(WPErrorValidationFailed, ToNSString(exception.what()), extra);
    }
    if (const auto* serviceError = dynamic_cast<const workout::app::ServiceError*>(&exception)) {
        const std::string& code = serviceError->code();
        WPErrorCode mapped = WPErrorUnknown;
        if (code == "PROFILE_NOT_FOUND") {
            mapped = WPErrorProfileNotFound;
        } else if (code == "EXERCISE_NOT_FOUND") {
            mapped = WPErrorExerciseNotFound;
        } else if (code == "EMPTY_PLAN") {
            mapped = WPErrorEmptyPlan;
        } else if (code == "INVALID_ARGUMENT") {
            mapped = WPErrorInvalidArgument;
        } else if (code == "UNSUPPORTED_MEASUREMENT") {
            mapped = WPErrorUnsupportedMeasurement;
        }
        return MakeError(mapped, ToNSString(exception.what()));
    }
    if (dynamic_cast<const std::invalid_argument*>(&exception) != nullptr) {
        return MakeError(WPErrorValidationFailed, ToNSString(exception.what()));
    }
    if (dynamic_cast<const std::runtime_error*>(&exception) != nullptr) {
        return MakeError(WPErrorDatabase, ToNSString(exception.what()));
    }
    return MakeError(WPErrorUnknown, ToNSString(exception.what()));
}

NSError *RunAndMapError(const std::function<void()>& work) {
    try {
        work();
        return nil;
    } catch (const std::exception& exception) {
        return MapException(exception);
    } catch (...) {
        return MakeError(WPErrorUnknown, @"Unknown error");
    }
}

void DeliverOnMain(dispatch_block_t block) {
    dispatch_async(dispatch_get_main_queue(), block);
}

} // namespace

@interface WPGeneratedPlanBox : NSObject {
@public
    workout::core::WorkoutPlan plan;
}
@end

@implementation WPGeneratedPlanBox
@end

static char kGeneratedPlanBoxKey;

namespace {

workout::core::UserConstraints ConstraintsFromForm(WPProfileForm *form) {
    workout::core::UserConstraints constraints;
    constraints.constraintsMask = static_cast<std::uint16_t>(form.constraintsMask);
    constraints.availableEquipment = static_cast<workout::core::Equipment>(
        static_cast<std::uint16_t>(form.availableEquipment));
    constraints.userAvoidAxialLoading = form.avoidAxialLoading;
    constraints.userAvoidSpinalFlexion = form.avoidSpinalFlexion;
    constraints.userAvoidOverheadMotion = form.avoidOverheadMotion;
    constraints.userAvoidDeepKneeFlexion = form.avoidDeepKneeFlexion;
    constraints.userPreferUnilateral = form.preferUnilateral;
    if (form.maxSessionMinutes != nil) {
        constraints.maxSessionMinutes = form.maxSessionMinutes.intValue;
    }
    constraints.customNotes = ToStdString(form.customNotes);
    return constraints;
}

WPProfile *ToWPProfile(const workout::core::UserProfile& profile) {
    const workout::core::BodyMetrics& metrics = profile.getBodyMetrics();
    const workout::core::UserConstraints& constraints = profile.getConstraints();

    WPProfile *dto = [[WPProfile alloc] init];
    dto.profileId = profile.getId();
    dto.name = ToNSString(profile.getName());
    dto.ageYears = profile.getAge();
    dto.gender = static_cast<WPGender>(profile.getGender());
    dto.heightCm = metrics.heightCm;
    dto.weightKg = metrics.weightKg;
    dto.bodyFatPct = metrics.bodyFatPct;
    dto.trainingAgeMonths = profile.getTrainingAgeMonths();
    dto.level = static_cast<WPExperienceLevel>(profile.getLevel());
    dto.goal = static_cast<WPTrainingGoal>(profile.getGoal());
    dto.frequency = static_cast<WPTrainingFrequency>(profile.getFrequency());
    dto.availableEquipment = static_cast<WPEquipmentMask>(constraints.availableEquipment);
    dto.constraintsMask = static_cast<WPHealthConstraintMask>(constraints.constraintsMask);
    dto.avoidAxialLoading = constraints.userAvoidAxialLoading;
    dto.avoidSpinalFlexion = constraints.userAvoidSpinalFlexion;
    dto.avoidOverheadMotion = constraints.userAvoidOverheadMotion;
    dto.avoidDeepKneeFlexion = constraints.userAvoidDeepKneeFlexion;
    dto.preferUnilateral = constraints.userPreferUnilateral;
    dto.maxSessionMinutes = constraints.maxSessionMinutes
        ? @(*constraints.maxSessionMinutes)
        : nil;
    dto.customNotes = ToNSString(constraints.customNotes);
    dto.bmi = metrics.bmi;
    dto.bmrKcal = metrics.bmrKcal;
    dto.tdeeKcal = metrics.tdeeKcal;
    dto.ffmi = metrics.ffmi;
    dto.targetCalories = profile.getTargetCalories();
    dto.createdAt = ToNSDate(profile.getCreatedAt());
    dto.updatedAt = ToNSDate(profile.getUpdatedAt());
    return dto;
}

WPExercise *ToWPExercise(const workout::core::Exercise& exercise) {
    WPExercise *dto = [[WPExercise alloc] init];
    dto.exerciseId = exercise.getId();
    dto.name = ToNSString(exercise.getName());
    dto.exerciseDescription = ToNSString(exercise.getDescription());
    dto.primaryMuscle = static_cast<WPMuscleGroup>(exercise.getPrimaryMuscle());

    NSMutableArray<NSNumber *> *secondary = [NSMutableArray array];
    for (const workout::core::MuscleGroup muscle : exercise.getSecondaryMuscles()) {
        [secondary addObject:@(static_cast<NSInteger>(muscle))];
    }
    dto.secondaryMuscles = secondary;
    dto.structure = static_cast<WPExerciseStructure>(exercise.getStructure());
    dto.kind = static_cast<WPExerciseKind>(exercise.getKind());
    dto.measurement = static_cast<WPExerciseMeasurement>(exercise.getMeasurement());
    dto.purposeType = static_cast<WPPurposeType>(exercise.getPurposeType());
    dto.movementPattern = static_cast<WPMovementPattern>(exercise.getMovementPattern());
    dto.requiredEquipment = static_cast<WPEquipmentMask>(exercise.getRequiredEquipment());
    dto.optionalEquipment = static_cast<WPEquipmentMask>(exercise.getOptionalEquipment());
    dto.difficulty = exercise.getDifficulty();
    dto.met = exercise.getMET();
    dto.estimatedSetDurationSec = exercise.getEstimatedSetDurationSec();
    dto.instructions = ToNSString(exercise.getInstructions());
    dto.videoUrl = ToNSString(exercise.getVideoUrl());
    dto.isPowerliftingLift = exercise.isPowerliftingLift();
    dto.hasAxialLoading = exercise.hasAxialLoading();
    dto.hasSpinalFlexion = exercise.hasSpinalFlexion();
    dto.hasOverheadMotion = exercise.hasOverheadMotion();
    dto.hasDeepKneeFlexion = exercise.hasDeepKneeFlexion();
    dto.isUnilateral = exercise.isUnilateral();
    dto.regressionId = exercise.getRegressionId()
        ? @(*exercise.getRegressionId())
        : nil;
    dto.progressionId = exercise.getProgressionId()
        ? @(*exercise.getProgressionId())
        : nil;
    dto.selectionPriority = exercise.getSelectionPriority();
    return dto;
}

WPPlanExerciseInfo *ToWPPlanExerciseInfo(const workout::app::PlanExerciseInfo& exercise) {
    WPPlanExerciseInfo *dto = [[WPPlanExerciseInfo alloc] init];
    dto.position = exercise.position;
    dto.exerciseId = exercise.exerciseId;
    dto.exerciseName = ToNSString(exercise.exerciseName);
    dto.measurement = static_cast<WPExerciseMeasurement>(exercise.measurement);
    dto.sets = exercise.sets;
    dto.reps = exercise.reps;
    dto.durationSec = exercise.durationSec ? @(*exercise.durationSec) : nil;
    dto.restSec = exercise.restSec;
    dto.weightKg = NullableDouble(exercise.weightKg);
    dto.notes = ToNSString(exercise.notes);
    return dto;
}

WPPlanInfo *ToWPPlanInfo(const workout::app::PlanInfo& plan) {
    WPPlanInfo *dto = [[WPPlanInfo alloc] init];
    dto.planId = plan.id;
    dto.userId = plan.userId;
    dto.name = ToNSString(plan.name);
    dto.goal = static_cast<WPTrainingGoal>(plan.goal);
    dto.daysPerWeek = plan.daysPerWeek;
    dto.isActive = plan.isActive;
    dto.notes = ToNSString(plan.notes);

    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    formatter.dateFormat = @"yyyy-MM-dd'T'HH:mm:ss'Z'";
    formatter.timeZone = [NSTimeZone timeZoneWithAbbreviation:@"UTC"];
    NSDate *created = [formatter dateFromString:ToNSString(plan.createdAt)];
    NSDate *updated = [formatter dateFromString:ToNSString(plan.updatedAt)];
    dto.createdAt = created ?: [NSDate dateWithTimeIntervalSince1970:0];
    dto.updatedAt = updated ?: [NSDate dateWithTimeIntervalSince1970:0];

    NSMutableArray<WPDayInfo *> *days = [NSMutableArray arrayWithCapacity:plan.days.size()];
    for (const workout::app::PlanDayInfo& day : plan.days) {
        WPDayInfo *dayDto = [[WPDayInfo alloc] init];
        dayDto.dayIndex = day.dayIndex;
        dayDto.name = ToNSString(day.name);
        NSMutableArray<WPPlanExerciseInfo *> *exercises =
            [NSMutableArray arrayWithCapacity:day.exercises.size()];
        for (const workout::app::PlanExerciseInfo& exercise : day.exercises) {
            [exercises addObject:ToWPPlanExerciseInfo(exercise)];
        }
        dayDto.exercises = exercises;
        [days addObject:dayDto];
    }
    dto.days = days;
    return dto;
}

} // namespace

@implementation WPProfile
@end

@implementation WPProfileForm
- (instancetype)init {
    self = [super init];
    if (self) {
        _profileId = -1;
        _name = @"";
        _bodyFatPct = -1.0;
        _customNotes = @"";
    }
    return self;
}
@end

@implementation WPExercise
@end

@implementation WPExerciseFilter
- (instancetype)init {
    self = [super init];
    if (self) {
        _nameContains = @"";
    }
    return self;
}
@end

@implementation WPOneRepMax
@end

@implementation WPGeneratedExercise
@end

@implementation WPGeneratedDay
@end

@implementation WPGeneratedPlan
@end

@implementation WPPlanExerciseInfo
@end

@implementation WPDayInfo
@end

@implementation WPPlanInfo
@end

@implementation WorkoutBridge {
    std::unique_ptr<workout::app::DatabaseInitializer> _initializer;
    // Declared after _initializer so WorkoutService is destroyed first.
    std::unique_ptr<workout::app::WorkoutService> _service;
    dispatch_queue_t _queue;
}

- (nullable instancetype)initWithDatabasePath:(NSString *)databasePath
                                      dataDir:(NSString *)dataDir
                                        error:(NSError * _Nullable * _Nullable)error {
    self = [super init];
    if (self == nil) {
        return nil;
    }

    NSError *initError = RunAndMapError([&]() {
        _initializer = std::make_unique<workout::app::DatabaseInitializer>(
            ToStdString(databasePath), ToStdString(dataDir));
        _initializer->initialize();
        _service = std::make_unique<workout::app::WorkoutService>(_initializer->database());
    });
    if (initError != nil) {
        if (error != nullptr) {
            *error = initError;
        }
        return nil;
    }

    _queue = dispatch_queue_create("com.workoutplanner.bridge", DISPATCH_QUEUE_SERIAL);
    return self;
}

- (void)dealloc {
    _service.reset();
}

// Profiles

- (void)listProfilesWithCompletion:
    (void (^)(NSArray<WPProfile *> * _Nullable profiles, NSError * _Nullable error))completion {
    dispatch_async(_queue, ^{
        NSMutableArray<WPProfile *> *profiles = nil;
        NSError *error = RunAndMapError([&]() {
            profiles = [NSMutableArray array];
            for (const workout::core::UserProfile& profile : self->_service->listProfiles()) {
                [profiles addObject:ToWPProfile(profile)];
            }
        });
        DeliverOnMain(^{ completion(error == nil ? profiles : nil, error); });
    });
}

- (void)getProfileWithId:(int64_t)profileId
              completion:(void (^)(WPProfile * _Nullable profile, NSError * _Nullable error))completion {
    dispatch_async(_queue, ^{
        WPProfile *profile = nil;
        NSError *error = RunAndMapError([&]() {
            const auto stored = self->_service->getProfile(profileId);
            if (stored) {
                profile = ToWPProfile(*stored);
            }
        });
        DeliverOnMain(^{ completion(error == nil ? profile : nil, error); });
    });
}

- (void)saveProfile:(WPProfileForm *)form
         completion:(void (^)(NSNumber * _Nullable profileId, NSError * _Nullable error))completion {
    dispatch_async(_queue, ^{
        NSNumber *savedId = nil;
        NSError *error = RunAndMapError([&]() {
            const std::string name = ToStdString(form.name);
            const double bodyFatPct = form.bodyFatPct;
            const int trainingAgeMonths = form.trainingAgeMonths;

            const workout::core::ValidationResult validation = workout::core::UserProfile::validate(
                name, static_cast<int>(form.ageYears), static_cast<workout::core::Gender>(form.gender),
                form.heightCm, form.weightKg,
                static_cast<workout::core::ExperienceLevel>(form.level),
                static_cast<workout::core::TrainingGoal>(form.goal),
                static_cast<workout::core::TrainingFrequency>(form.frequency),
                ConstraintsFromForm(form), bodyFatPct, static_cast<int>(trainingAgeMonths));
            if (!validation.isValid) {
                throw BridgeValidationError(validation);
            }

            const auto created = workout::core::UserProfile::create(
                name, static_cast<int>(form.ageYears), static_cast<workout::core::Gender>(form.gender),
                form.heightCm, form.weightKg,
                static_cast<workout::core::ExperienceLevel>(form.level),
                static_cast<workout::core::TrainingGoal>(form.goal),
                static_cast<workout::core::TrainingFrequency>(form.frequency),
                ConstraintsFromForm(form), bodyFatPct, static_cast<int>(trainingAgeMonths));
            if (!created) {
                throw BridgeValidationError(validation);
            }

            workout::core::UserProfile profile = *created;
            if (form.profileId > 0) {
                const auto existing = self->_service->getProfile(form.profileId);
                if (!existing) {
                    throw workout::app::ServiceError(
                        "PROFILE_NOT_FOUND",
                        "Profile " + std::to_string(form.profileId) + " not found");
                }
                profile = workout::core::UserProfile::createFromDb(
                    existing->getId(), profile.getName(), profile.getGender(),
                    profile.getBodyMetrics(), profile.getLevel(), profile.getGoal(),
                    profile.getFrequency(), profile.getConstraints(),
                    existing->getCreatedAt(), std::chrono::system_clock::now(),
                    existing->getEstimated1RM());
            }

            const int64_t id = self->_service->saveProfile(profile);
            savedId = @(id);
        });
        DeliverOnMain(^{ completion(error == nil ? savedId : nil, error); });
    });
}

- (void)deleteProfileWithId:(int64_t)profileId
                 completion:(void (^)(BOOL deleted, NSError * _Nullable error))completion {
    dispatch_async(_queue, ^{
        BOOL deleted = NO;
        NSError *error = RunAndMapError([&]() {
            deleted = self->_service->deleteProfile(profileId);
        });
        DeliverOnMain(^{ completion(error == nil ? deleted : NO, error); });
    });
}

// One-rep maxes

- (void)listOneRepMaxesForProfileId:(int64_t)profileId
                         completion:
                             (void (^)(NSArray<WPOneRepMax *> * _Nullable maxes,
                                       NSError * _Nullable error))completion {
    dispatch_async(_queue, ^{
        NSMutableArray<WPOneRepMax *> *maxes = nil;
        NSError *error = RunAndMapError([&]() {
            const std::map<workout::core::ExerciseId, double> stored =
                self->_service->getOneRepMaxes(profileId);
            maxes = [NSMutableArray arrayWithCapacity:stored.size()];
            for (const auto& [exerciseId, kg] : stored) {
                WPOneRepMax *entry = [[WPOneRepMax alloc] init];
                entry.exerciseId = exerciseId;
                const auto exercise = self->_service->getExercise(exerciseId);
                entry.exerciseName = exercise
                    ? ToNSString(exercise->getName())
                    : ToNSString("#" + std::to_string(exerciseId));
                entry.weightKg = kg;
                [maxes addObject:entry];
            }
        });
        DeliverOnMain(^{ completion(error == nil ? maxes : nil, error); });
    });
}

- (void)setOneRepMaxForProfileId:(int64_t)profileId
                      exerciseId:(int64_t)exerciseId
                        weightKg:(double)weightKg
                      completion:(void (^)(NSError * _Nullable error))completion {
    dispatch_async(_queue, ^{
        NSError *error = RunAndMapError([&]() {
            self->_service->setOneRepMax(profileId, exerciseId, weightKg);
        });
        DeliverOnMain(^{ completion(error); });
    });
}

- (void)removeOneRepMaxForProfileId:(int64_t)profileId
                         exerciseId:(int64_t)exerciseId
                         completion:(void (^)(NSError * _Nullable error))completion {
    dispatch_async(_queue, ^{
        NSError *error = RunAndMapError([&]() {
            self->_service->removeOneRepMax(profileId, exerciseId);
        });
        DeliverOnMain(^{ completion(error); });
    });
}

// Catalog

- (void)listExercisesWithFilter:(nullable WPExerciseFilter *)filter
                     completion:
                         (void (^)(NSArray<WPExercise *> * _Nullable exercises,
                                   NSError * _Nullable error))completion {
    dispatch_async(_queue, ^{
        NSMutableArray<WPExercise *> *exercises = nil;
        NSError *error = RunAndMapError([&]() {
            workout::app::ExerciseFilter cppFilter;
            if (filter != nil) {
                cppFilter.nameContains = ToStdString(filter.nameContains);
                if (filter.primaryMuscle != nil) {
                    cppFilter.primaryMuscle = static_cast<workout::core::MuscleGroup>(
                        filter.primaryMuscle.integerValue);
                }
                if (filter.equipment != nil) {
                    cppFilter.equipment = static_cast<workout::core::Equipment>(
                        filter.equipment.unsignedIntegerValue);
                }
                if (filter.kind != nil) {
                    cppFilter.kind = static_cast<workout::core::ExerciseKind>(
                        filter.kind.integerValue);
                }
                if (filter.structure != nil) {
                    cppFilter.structure = static_cast<workout::core::ExerciseStructure>(
                        filter.structure.integerValue);
                }
                if (filter.maxDifficulty != nil) {
                    cppFilter.maxDifficulty = filter.maxDifficulty.intValue;
                }
            }

            exercises = [NSMutableArray array];
            for (const workout::core::Exercise& exercise : self->_service->listExercises(cppFilter)) {
                [exercises addObject:ToWPExercise(exercise)];
            }
        });
        DeliverOnMain(^{ completion(error == nil ? exercises : nil, error); });
    });
}

- (void)getExerciseWithId:(int64_t)exerciseId
               completion:(void (^)(WPExercise * _Nullable exercise, NSError * _Nullable error))completion {
    dispatch_async(_queue, ^{
        WPExercise *exercise = nil;
        NSError *error = RunAndMapError([&]() {
            const auto stored = self->_service->getExercise(exerciseId);
            if (stored) {
                exercise = ToWPExercise(*stored);
            }
        });
        DeliverOnMain(^{ completion(error == nil ? exercise : nil, error); });
    });
}

// Generation

- (void)generatePlanForProfileId:(int64_t)profileId
                           focus:(WPSpecializationFocus)focus
                      completion:
                          (void (^)(WPGeneratedPlan * _Nullable plan,
                                    NSError * _Nullable error))completion {
    dispatch_async(_queue, ^{
        WPGeneratedPlan *dto = nil;
        NSError *error = RunAndMapError([&]() {
            const auto profile = self->_service->getProfile(profileId);
            if (!profile) {
                throw workout::app::ServiceError(
                    "PROFILE_NOT_FOUND",
                    "Profile " + std::to_string(profileId) + " not found");
            }

            workout::core::WorkoutPlan generated = self->_service->generatePlan(
                *profile, static_cast<workout::core::SpecializationFocus>(focus));

            std::map<workout::core::ExerciseId, std::string> names;
            for (const workout::core::Exercise& exercise : self->_service->listExercises()) {
                names.emplace(exercise.getId(), exercise.getName());
            }

            NSMutableArray<WPGeneratedDay *> *days = [NSMutableArray array];
            for (const workout::core::PlanDay& day : generated.getDays()) {
                WPGeneratedDay *dayDto = [[WPGeneratedDay alloc] init];
                dayDto.dayIndex = day.dayIndex;
                dayDto.name = ToNSString(day.name);
                NSMutableArray<WPGeneratedExercise *> *exercises = [NSMutableArray array];
                for (const workout::core::PlannedExercise& exercise : day.exercises) {
                    WPGeneratedExercise *exerciseDto = [[WPGeneratedExercise alloc] init];
                    exerciseDto.exerciseId = exercise.exerciseId;
                    const auto nameIt = names.find(exercise.exerciseId);
                    exerciseDto.exerciseName = nameIt != names.end()
                        ? ToNSString(nameIt->second)
                        : ToNSString("#" + std::to_string(exercise.exerciseId));
                    exerciseDto.measurement =
                        static_cast<WPExerciseMeasurement>(exercise.measurement);
                    exerciseDto.sets = exercise.sets;
                    exerciseDto.reps = exercise.reps;
                    exerciseDto.durationSec =
                        exercise.measurement == workout::core::ExerciseMeasurement::Duration
                            ? @(exercise.durationSec)
                            : nil;
                    exerciseDto.restSec = exercise.restSec;
                    exerciseDto.weightKg = NullableDouble(exercise.weightKg);
                    [exercises addObject:exerciseDto];
                }
                dayDto.exercises = exercises;
                [days addObject:dayDto];
            }

            dto = [[WPGeneratedPlan alloc] init];
            dto.focus = focus;
            dto.days = days;

            WPGeneratedPlanBox *box = [[WPGeneratedPlanBox alloc] init];
            box->plan = std::move(generated);
            objc_setAssociatedObject(dto, &kGeneratedPlanBoxKey, box,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        });
        DeliverOnMain(^{ completion(error == nil ? dto : nil, error); });
    });
}

- (void)saveGeneratedPlan:(WPGeneratedPlan *)plan
                profileId:(int64_t)profileId
                     name:(NSString *)name
                 isActive:(BOOL)isActive
                    notes:(NSString *)notes
               completion:(void (^)(NSNumber * _Nullable planId, NSError * _Nullable error))completion {
    dispatch_async(_queue, ^{
        NSNumber *savedId = nil;
        NSError *error = RunAndMapError([&]() {
            WPGeneratedPlanBox *box = objc_getAssociatedObject(plan, &kGeneratedPlanBoxKey);
            if (box == nil) {
                throw std::invalid_argument("plan was not created by WorkoutBridge");
            }

            const auto profile = self->_service->getProfile(profileId);
            if (!profile) {
                throw workout::app::ServiceError(
                    "PROFILE_NOT_FOUND",
                    "Profile " + std::to_string(profileId) + " not found");
            }

            const int64_t id = self->_service->saveGeneratedPlan(
                *profile, box->plan, ToStdString(name), isActive == YES,
                ToStdString(notes));
            savedId = @(id);
        });
        DeliverOnMain(^{ completion(error == nil ? savedId : nil, error); });
    });
}

// Plans

- (void)listPlansForProfileId:(int64_t)profileId
                   completion:
                       (void (^)(NSArray<WPPlanInfo *> * _Nullable plans,
                                 NSError * _Nullable error))completion {
    dispatch_async(_queue, ^{
        NSMutableArray<WPPlanInfo *> *plans = nil;
        NSError *error = RunAndMapError([&]() {
            plans = [NSMutableArray array];
            for (const workout::app::PlanInfo& plan : self->_service->listPlans(profileId)) {
                [plans addObject:ToWPPlanInfo(plan)];
            }
        });
        DeliverOnMain(^{ completion(error == nil ? plans : nil, error); });
    });
}

- (void)getPlanWithId:(int64_t)planId
           completion:(void (^)(WPPlanInfo * _Nullable plan, NSError * _Nullable error))completion {
    dispatch_async(_queue, ^{
        WPPlanInfo *plan = nil;
        NSError *error = RunAndMapError([&]() {
            const auto stored = self->_service->getPlan(planId);
            if (stored) {
                plan = ToWPPlanInfo(*stored);
            }
        });
        DeliverOnMain(^{ completion(error == nil ? plan : nil, error); });
    });
}

- (void)updatePlanExerciseForPlanId:(int64_t)planId
                           dayIndex:(NSInteger)dayIndex
                           position:(NSInteger)position
                               sets:(NSInteger)sets
                               reps:(nullable NSNumber *)reps
                        durationSec:(nullable NSNumber *)durationSec
                            restSec:(NSInteger)restSec
                           weightKg:(nullable NSNumber *)weightKg
                         completion:(void (^)(BOOL updated, NSError * _Nullable error))completion {
    dispatch_async(_queue, ^{
        BOOL updated = NO;
        NSError *error = RunAndMapError([&]() {
            std::optional<int> repsValue;
            if (reps != nil) {
                repsValue = reps.intValue;
            }
            std::optional<int> durationValue;
            if (durationSec != nil) {
                durationValue = durationSec.intValue;
            }
            std::optional<double> weight;
            if (weightKg != nil) {
                weight = weightKg.doubleValue;
            }
            updated = self->_service->updatePlanExercise(
                planId, static_cast<int>(dayIndex), static_cast<int>(position),
                static_cast<int>(sets), repsValue, durationValue,
                static_cast<int>(restSec), weight);
        });
        DeliverOnMain(^{ completion(error == nil ? updated : NO, error); });
    });
}

- (void)activatePlanWithId:(int64_t)planId
                completion:(void (^)(BOOL activated, NSError * _Nullable error))completion {
    dispatch_async(_queue, ^{
        BOOL activated = NO;
        NSError *error = RunAndMapError([&]() {
            activated = self->_service->activatePlan(planId);
        });
        DeliverOnMain(^{ completion(error == nil ? activated : NO, error); });
    });
}

- (void)deletePlanWithId:(int64_t)planId
              completion:(void (^)(BOOL deleted, NSError * _Nullable error))completion {
    dispatch_async(_queue, ^{
        BOOL deleted = NO;
        NSError *error = RunAndMapError([&]() {
            deleted = self->_service->deletePlan(planId);
        });
        DeliverOnMain(^{ completion(error == nil ? deleted : NO, error); });
    });
}

@end
