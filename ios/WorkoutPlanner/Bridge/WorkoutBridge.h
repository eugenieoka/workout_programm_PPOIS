#pragma once

#import <Foundation/Foundation.h>

#import "WorkoutBridgeModels.h"

NS_ASSUME_NONNULL_BEGIN

/**
 * Objective-C facade over workout::app::WorkoutService.
 *
 * All service calls run on one serial queue; completions are delivered on the
 * main queue.
 */
@interface WorkoutBridge : NSObject

- (nullable instancetype)initWithDatabasePath:(NSString *)databasePath
                                      dataDir:(NSString *)dataDir
                                        error:(NSError * _Nullable * _Nullable)error NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

// Profiles

- (void)listProfilesWithCompletion:
    (void (^)(NSArray<WPProfile *> * _Nullable profiles, NSError * _Nullable error))completion;
- (void)getProfileWithId:(int64_t)profileId
              completion:(void (^)(WPProfile * _Nullable profile, NSError * _Nullable error))completion;
- (void)saveProfile:(WPProfileForm *)form
         completion:(void (^)(NSNumber * _Nullable profileId, NSError * _Nullable error))completion;
- (void)deleteProfileWithId:(int64_t)profileId
                 completion:(void (^)(BOOL deleted, NSError * _Nullable error))completion;

// One-rep maxes

- (void)listOneRepMaxesForProfileId:(int64_t)profileId
                         completion:
                             (void (^)(NSArray<WPOneRepMax *> * _Nullable maxes,
                                       NSError * _Nullable error))completion;
- (void)setOneRepMaxForProfileId:(int64_t)profileId
                      exerciseId:(int64_t)exerciseId
                        weightKg:(double)weightKg
                      completion:(void (^)(NSError * _Nullable error))completion;
- (void)removeOneRepMaxForProfileId:(int64_t)profileId
                         exerciseId:(int64_t)exerciseId
                         completion:(void (^)(NSError * _Nullable error))completion;

// Catalog

- (void)listExercisesWithFilter:(nullable WPExerciseFilter *)filter
                     completion:
                         (void (^)(NSArray<WPExercise *> * _Nullable exercises,
                                   NSError * _Nullable error))completion;
- (void)getExerciseWithId:(int64_t)exerciseId
               completion:(void (^)(WPExercise * _Nullable exercise, NSError * _Nullable error))completion;

// Generation

- (void)generatePlanForProfileId:(int64_t)profileId
                           focus:(WPSpecializationFocus)focus
                      completion:
                          (void (^)(WPGeneratedPlan * _Nullable plan,
                                    NSError * _Nullable error))completion;
- (void)saveGeneratedPlan:(WPGeneratedPlan *)plan
                profileId:(int64_t)profileId
                     name:(NSString *)name
                 isActive:(BOOL)isActive
                    notes:(NSString *)notes
               completion:(void (^)(NSNumber * _Nullable planId, NSError * _Nullable error))completion;

// Plans

- (void)listPlansForProfileId:(int64_t)profileId
                   completion:
                       (void (^)(NSArray<WPPlanInfo *> * _Nullable plans,
                                 NSError * _Nullable error))completion;
- (void)getPlanWithId:(int64_t)planId
           completion:(void (^)(WPPlanInfo * _Nullable plan, NSError * _Nullable error))completion;
- (void)updatePlanExerciseForPlanId:(int64_t)planId
                           dayIndex:(int)dayIndex
                           position:(int)position
                               sets:(int)sets
                               reps:(int)reps
                            restSec:(int)restSec
                           weightKg:(nullable NSNumber *)weightKg
                         completion:(void (^)(BOOL updated, NSError * _Nullable error))completion;
- (void)activatePlanWithId:(int64_t)planId
                completion:(void (^)(BOOL activated, NSError * _Nullable error))completion;
- (void)deletePlanWithId:(int64_t)planId
              completion:(void (^)(BOOL deleted, NSError * _Nullable error))completion;

@end

NS_ASSUME_NONNULL_END
