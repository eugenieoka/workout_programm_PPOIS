#include <gtest/gtest.h>

#include "TestHelpers.h"
#include "db/DatabaseInitializer.h"
#include "db/ExerciseRepository.h"
#include "db/PlanRepository.h"
#include "db/UserRepository.h"

#include <algorithm>
#include <cmath>
#include <memory>
#include <stdexcept>
#include <string>
#include <vector>

#ifndef WORKOUT_DATA_DIR
#define WORKOUT_DATA_DIR "."
#endif

#ifndef WORKOUT_FIXTURES_DIR
#define WORKOUT_FIXTURES_DIR "."
#endif

namespace workout::infra {
namespace {

int schemaVersion(Database& db) {
    Statement stmt(db.getRawConnection(), "PRAGMA user_version;");
    if (!stmt.step()) {
        throw std::runtime_error("Failed to read PRAGMA user_version");
    }
    return stmt.columnInt(0);
}

class DatabaseTest : public ::testing::Test {
protected:
    void SetUp() override {
        db = std::make_unique<Database>(":memory:");
        db->executeFile(std::string(WORKOUT_DATA_DIR) + "/schema.sql");
        db->executeFile(std::string(WORKOUT_DATA_DIR) + "/seed.sql");
    }

    int64_t createUser() {
        core::UserConstraints constraints;
        constraints.constraintsMask =
            core::HC_MASK(core::HealthConstraint::KneePain);
        constraints.availableEquipment =
            core::Equipment::Barbell | core::Equipment::PowerRack;
        constraints.userAvoidOverheadMotion = true;
        constraints.maxSessionMinutes = 60;
        constraints.customNotes = "test notes";

        const auto profile = core::UserProfile::create(
            "Test User", 30, core::Gender::Male, 180.0, 80.0,
            core::ExperienceLevel::Intermediate, core::TrainingGoal::Strength,
            core::TrainingFrequency::Days3, constraints, 15.0, 24);
        EXPECT_TRUE(profile.has_value());

        return UserRepository(*db).save(
            profile->withEstimated1RM(1, 100.0).withEstimated1RM(3, 80.0));
    }

    std::unique_ptr<Database> db;
};

TEST_F(DatabaseTest, SchemaAndSeedAreLoaded) {
    ExerciseRepository repo(*db);

    const auto exercises = repo.findAll();
    ASSERT_EQ(exercises.size(), 58u);

    const auto bench = repo.findByName("Bench Press");
    ASSERT_TRUE(bench.has_value());
    EXPECT_EQ(bench->getPrimaryMuscle(), core::MuscleGroup::Chest_Upper);
    EXPECT_EQ(bench->getRequiredEquipment(),
              core::Equipment::Barbell | core::Equipment::Bench);
    EXPECT_EQ(bench->getSelectionPriority(), 100);

    const auto squat = repo.findById(1);
    ASSERT_TRUE(squat.has_value());
    EXPECT_TRUE(squat->hasAxialLoading());
    EXPECT_TRUE(squat->hasDeepKneeFlexion());
    EXPECT_EQ(squat->getSecondaryMuscles().size(), 3u);
    EXPECT_EQ(squat->getSelectionPriority(), 100);

    const auto goblet = repo.findById(34);
    ASSERT_TRUE(goblet.has_value());
    EXPECT_EQ(goblet->getName(), "Goblet Squat");
    EXPECT_EQ(goblet->getRequiredEquipment(), core::Equipment::Dumbbells);
    EXPECT_EQ(goblet->getOptionalEquipment(), core::Equipment::Kettlebells);
    EXPECT_TRUE(goblet->hasDeepKneeFlexion());
    EXPECT_EQ(goblet->getSelectionPriority(), 70);

    const auto incline = repo.findByName("Incline Barbell Bench Press");
    ASSERT_TRUE(incline.has_value());
    EXPECT_EQ(incline->getSelectionPriority(), 95);

    const auto plank = repo.findByName("Plank");
    ASSERT_TRUE(plank.has_value());
    EXPECT_EQ(plank->getMeasurement(), core::ExerciseMeasurement::Duration);
    EXPECT_TRUE(plank->isDurationBased());
    EXPECT_FALSE(plank->supportsOneRepMax());

    for (const char* timedName : {"Treadmill Run", "Rowing Machine",
                                  "Side Plank", "Stationary Bike",
                                  "90/90 Hold", "Cat-Cow",
                                  "World's Greatest Stretch"}) {
        const auto timed = repo.findByName(timedName);
        ASSERT_TRUE(timed.has_value()) << timedName;
        EXPECT_EQ(timed->getMeasurement(), core::ExerciseMeasurement::Duration)
            << timedName;
    }

    for (const char* repsName : {"Pull-up", "Chin-up", "Dips"}) {
        const auto reps = repo.findByName(repsName);
        ASSERT_TRUE(reps.has_value()) << repsName;
        EXPECT_EQ(reps->getMeasurement(), core::ExerciseMeasurement::Reps)
            << repsName;
        EXPECT_TRUE(reps->supportsOneRepMax()) << repsName;
    }

    const auto bike = repo.findByName("Stationary Bike");
    ASSERT_TRUE(bike.has_value());
    EXPECT_EQ(bike->getKind(), core::ExerciseKind::Cardio);

    const auto catCow = repo.findByName("Cat-Cow");
    ASSERT_TRUE(catCow.has_value());
    EXPECT_EQ(catCow->getKind(), core::ExerciseKind::Mobility);
    EXPECT_EQ(catCow->getPrimaryMuscle(), core::MuscleGroup::Core_LowerBack);

    const auto stretch = repo.findByName("World's Greatest Stretch");
    ASSERT_TRUE(stretch.has_value());
    EXPECT_EQ(stretch->getSelectionPriority(), 20);
}

TEST_F(DatabaseTest, UserRoundTrip) {
    UserRepository repo(*db);
    const int64_t id = createUser();
    ASSERT_GT(id, 0);

    const auto loaded = repo.findById(id);
    ASSERT_TRUE(loaded.has_value());
    EXPECT_EQ(loaded->getName(), "Test User");
    EXPECT_DOUBLE_EQ(loaded->getBodyMetrics().weightKg, 80.0);
    EXPECT_DOUBLE_EQ(loaded->getEstimated1RM(1), 100.0);
    EXPECT_DOUBLE_EQ(loaded->getEstimated1RM(3), 80.0);
    EXPECT_TRUE(loaded->getConstraints().userAvoidOverheadMotion);
    ASSERT_TRUE(loaded->getConstraints().maxSessionMinutes.has_value());
    EXPECT_EQ(*loaded->getConstraints().maxSessionMinutes, 60);
    EXPECT_EQ(loaded->getConstraints().customNotes, "test notes");

    // Reading does not change updatedAt.
    const auto updatedAt = loaded->getUpdatedAt();
    EXPECT_EQ(repo.findById(id)->getUpdatedAt(), updatedAt);

    // UPDATE of an existing profile.
    repo.save(loaded->withBodyWeight(82.5));
    EXPECT_DOUBLE_EQ(repo.findById(id)->getBodyMetrics().weightKg, 82.5);

    // 1RM: update and removal.
    repo.save(repo.findById(id)->withEstimated1RM(1, 105.0).withEstimated1RM(3, 0.0));
    EXPECT_DOUBLE_EQ(repo.findById(id)->getEstimated1RM(1), 105.0);
    EXPECT_DOUBLE_EQ(repo.findById(id)->getEstimated1RM(3), 0.0);

    EXPECT_EQ(repo.findAll().size(), 1u);
    EXPECT_TRUE(repo.remove(id));
    EXPECT_FALSE(repo.findById(id).has_value());
}

TEST_F(DatabaseTest, ExerciseSaveUpdatesAndRemoves) {
    ExerciseRepository repo(*db);

    auto created = core::Exercise::create(
        100, "Test Cable Fly", "description", core::MuscleGroup::Chest_Upper,
        {core::MuscleGroup::Chest_Lower, core::MuscleGroup::Shoulders_Front},
        core::ExerciseStructure::Isolation, core::ExerciseKind::Resistance,
        core::PurposeType::Accessory, core::MovementPattern::Push_Horizontal,
        core::Equipment::CableMachine, core::Equipment::Bench, 2, 3.5, 45,
        "instructions", "video");
    ASSERT_TRUE(created.has_value());
    EXPECT_EQ(repo.save(*created), 100);

    const auto loaded = repo.findById(100);
    ASSERT_TRUE(loaded.has_value());
    EXPECT_EQ(loaded->getName(), "Test Cable Fly");
    EXPECT_EQ(loaded->getSecondaryMuscles().size(), 2u);
    EXPECT_EQ(loaded->getRequiredEquipment(), core::Equipment::CableMachine);
    EXPECT_EQ(loaded->getMeasurement(), core::ExerciseMeasurement::Reps);

    // A second save -> UPDATE, including measurement persistence.
    auto updatedData = test::validExerciseData(100);
    updatedData.name = "Test Cable Fly 2";
    updatedData.measurement = core::ExerciseMeasurement::Duration;
    const auto updated = test::createExercise(updatedData);
    ASSERT_TRUE(updated.has_value());
    EXPECT_EQ(repo.save(*updated), 100);
    EXPECT_EQ(repo.findById(100)->getName(), "Test Cable Fly 2");
    EXPECT_EQ(repo.findById(100)->getMeasurement(),
              core::ExerciseMeasurement::Duration);

    EXPECT_TRUE(repo.remove(100));
    EXPECT_FALSE(repo.findById(100).has_value());
}

TEST_F(DatabaseTest, PlanRoundTripAndCascade) {
    const int64_t userId = createUser();
    PlanRepository repo(*db);

    PlanExerciseRecord squat;
    squat.exerciseId = 1;
    squat.sets = 5;
    squat.reps = 5;
    squat.restSec = 180;
    squat.weightKg = 100.0;

    PlanExerciseRecord bench;
    bench.exerciseId = 3;
    bench.sets = 4;
    bench.reps = 8;
    bench.restSec = 120;

    PlanExerciseRecord plank;
    plank.exerciseId = 20;
    plank.sets = 3;
    plank.durationSec = 45;
    plank.restSec = 30;

    PlanDayRecord dayA;
    dayA.name = "Day A";
    dayA.exercises = {squat, bench, plank};

    PlanRecord plan;
    plan.userId = userId;
    plan.name = "Test Plan";
    plan.daysPerWeek = 1;
    plan.isActive = true;
    plan.days = {dayA};

    const int64_t planId = repo.save(plan);
    ASSERT_GT(planId, 0);

    const auto loaded = repo.findById(planId);
    ASSERT_TRUE(loaded.has_value());
    EXPECT_EQ(loaded->name, "Test Plan");
    ASSERT_EQ(loaded->days.size(), 1u);
    ASSERT_EQ(loaded->days[0].exercises.size(), 3u);
    EXPECT_EQ(loaded->days[0].exercises[0].position, 0);
    EXPECT_EQ(loaded->days[0].exercises[1].position, 1);
    EXPECT_EQ(loaded->days[0].exercises[2].position, 2);
    ASSERT_TRUE(loaded->days[0].exercises[0].weightKg.has_value());
    EXPECT_DOUBLE_EQ(*loaded->days[0].exercises[0].weightKg, 100.0);
    EXPECT_FALSE(loaded->days[0].exercises[1].weightKg.has_value());
    EXPECT_TRUE(loaded->days[0].exercises[0].reps.has_value());
    EXPECT_FALSE(loaded->days[0].exercises[2].reps.has_value());
    ASSERT_TRUE(loaded->days[0].exercises[2].durationSec.has_value());
    EXPECT_EQ(*loaded->days[0].exercises[2].durationSec, 45);
    EXPECT_FALSE(loaded->days[0].exercises[2].weightKg.has_value());
    EXPECT_TRUE(loaded->isActive);

    // UPDATE: replacing days.
    auto changed = *loaded;
    changed.name = "Updated Plan";
    changed.days.clear();
    EXPECT_EQ(repo.save(changed), planId);
    const auto updated = repo.findById(planId);
    EXPECT_EQ(updated->name, "Updated Plan");
    EXPECT_TRUE(updated->days.empty());

    // One active plan per user.
    PlanRecord second = plan;
    second.id = -1;
    second.name = "Second Plan";
    second.isActive = true;
    const int64_t secondId = repo.save(second);
    ASSERT_GT(secondId, 0);
    EXPECT_FALSE(repo.findById(planId)->isActive);
    EXPECT_TRUE(repo.findById(secondId)->isActive);

    EXPECT_EQ(repo.findByUser(userId).size(), 2u);
    EXPECT_TRUE(repo.remove(secondId));

    // Deleting a profile cascades to its plans.
    EXPECT_TRUE(UserRepository(*db).remove(userId));
    EXPECT_FALSE(repo.findById(planId).has_value());
}

TEST_F(DatabaseTest, PlanRepositoryRequiresExactlyOneExerciseTarget) {
    const int64_t userId = createUser();
    PlanRepository repo(*db);

    const auto makePlan = [userId](PlanExerciseRecord exercise) {
        PlanDayRecord day;
        day.name = "Day A";
        day.exercises = {exercise};

        PlanRecord plan;
        plan.userId = userId;
        plan.name = "Invalid";
        plan.daysPerWeek = 1;
        plan.days = {day};
        return plan;
    };

    PlanExerciseRecord both;
    both.exerciseId = 4;
    both.sets = 3;
    both.reps = 8;
    both.durationSec = 45;
    both.restSec = 60;
    EXPECT_THROW(repo.save(makePlan(both)), std::invalid_argument);

    PlanExerciseRecord neither;
    neither.exerciseId = 4;
    neither.sets = 3;
    neither.restSec = 60;
    EXPECT_THROW(repo.save(makePlan(neither)), std::invalid_argument);

    PlanExerciseRecord durationWithWeight;
    durationWithWeight.exerciseId = 20;
    durationWithWeight.sets = 3;
    durationWithWeight.durationSec = 45;
    durationWithWeight.restSec = 30;
    durationWithWeight.weightKg = 5.0;
    EXPECT_THROW(repo.save(makePlan(durationWithWeight)), std::invalid_argument);
}

TEST_F(DatabaseTest, RejectsUnknownExerciseForOneRepMax) {
    core::UserConstraints constraints;
    const auto profile = core::UserProfile::create(
        "FK Test", 25, core::Gender::Female, 165.0, 60.0,
        core::ExperienceLevel::Novice, core::TrainingGoal::Hypertrophy,
        core::TrainingFrequency::Days3, constraints, -1.0, 3);
    ASSERT_TRUE(profile.has_value());
    const auto withUnknown = profile->withEstimated1RM(9999, 50.0);

    EXPECT_THROW(UserRepository(*db).save(withUnknown), std::runtime_error);
}

TEST_F(DatabaseTest, TransactionGuardRejectsNestedCalls) {
    EXPECT_FALSE(db->inTransaction());

    db->beginTransaction();
    EXPECT_TRUE(db->inTransaction());
    EXPECT_THROW(db->beginTransaction(), std::logic_error);

    db->rollback();
    EXPECT_FALSE(db->inTransaction());
    EXPECT_THROW(db->commit(), std::logic_error);
    EXPECT_THROW(db->rollback(), std::logic_error);
}

TEST_F(DatabaseTest, FindAllLoadsOneRepMaxesForEveryProfile) {
    const int64_t firstId = createUser();
    ASSERT_GT(firstId, 0);

    core::UserConstraints constraints;
    const auto second = core::UserProfile::create(
        "Second User", 40, core::Gender::Female, 165.0, 60.0,
        core::ExperienceLevel::Novice, core::TrainingGoal::Hypertrophy,
        core::TrainingFrequency::Days2, constraints, -1.0, 6);
    ASSERT_TRUE(second.has_value());
    const int64_t secondId = UserRepository(*db).save(second->withEstimated1RM(2, 55.0));
    ASSERT_GT(secondId, 0);

    const auto all = UserRepository(*db).findAll();
    ASSERT_EQ(all.size(), 2u);

    EXPECT_EQ(all[0].getId(), firstId);
    EXPECT_DOUBLE_EQ(all[0].getEstimated1RM(1), 100.0);
    EXPECT_DOUBLE_EQ(all[0].getEstimated1RM(3), 80.0);
    EXPECT_DOUBLE_EQ(all[0].getEstimated1RM(2), 0.0);

    EXPECT_EQ(all[1].getId(), secondId);
    EXPECT_DOUBLE_EQ(all[1].getEstimated1RM(2), 55.0);
    EXPECT_DOUBLE_EQ(all[1].getEstimated1RM(1), 0.0);
}

TEST_F(DatabaseTest, FindCompatibleFiltersInSql) {
    ExerciseRepository repo(*db);

    const auto names = [&repo](const core::UserConstraints& constraints) {
        std::vector<std::string> result;
        for (const auto& exercise : repo.findCompatible(constraints)) {
            result.push_back(exercise.getName());
        }
        return result;
    };

    const auto contains = [](const std::vector<std::string>& values, const std::string& name) {
        return std::find(values.begin(), values.end(), name) != values.end();
    };

    core::UserConstraints barbellOnly;
    barbellOnly.availableEquipment = core::Equipment::Barbell;

    const auto withBarbell = names(barbellOnly);
    EXPECT_TRUE(contains(withBarbell, "Overhead Press"));
    EXPECT_FALSE(contains(withBarbell, "Pull-up"));
    EXPECT_FALSE(contains(withBarbell, "Bench Press"));

    core::UserConstraints avoidingOverhead = barbellOnly;
    avoidingOverhead.userAvoidOverheadMotion = true;
    EXPECT_FALSE(contains(names(avoidingOverhead), "Overhead Press"));

    core::UserConstraints kneePain = barbellOnly;
    kneePain.addConstraint(core::HealthConstraint::KneePain);
    EXPECT_FALSE(contains(names(kneePain), "Barbell Back Squat"));

    core::UserConstraints bodyweightOnly;
    const auto bodyweight = names(bodyweightOnly);
    EXPECT_TRUE(contains(bodyweight, "Push-up"));
    EXPECT_FALSE(contains(bodyweight, "Overhead Press"));
}

TEST_F(DatabaseTest, ExerciseSelectionPriorityRoundTrip) {
    ExerciseRepository repo(*db);

    auto data = test::validExerciseData(200);
    data.name = "Priority Test Exercise";
    data.selectionPriority = 73;

    const auto created = test::createExercise(data);
    ASSERT_TRUE(created.has_value());
    repo.save(*created);
    EXPECT_EQ(repo.findById(200)->getSelectionPriority(), 73);

    data.selectionPriority = 15;
    const auto updated = test::createExercise(data);
    ASSERT_TRUE(updated.has_value());
    repo.save(*updated);
    EXPECT_EQ(repo.findById(200)->getSelectionPriority(), 15);
}

TEST(DatabaseInitializerTest, CreatesCurrentSchemaVersionForFreshDatabase) {
    Database db(":memory:");
    DatabaseInitializer(db, WORKOUT_DATA_DIR).initialize();

    EXPECT_EQ(schemaVersion(db), DatabaseInitializer::kCurrentSchemaVersion);
    ExerciseRepository repo(db);
    ASSERT_EQ(repo.findAll().size(), 58u);
    EXPECT_EQ(repo.findById(36)->getSelectionPriority(), 95);
    EXPECT_EQ(repo.findById(58)->getSelectionPriority(), 20);
    EXPECT_EQ(repo.findById(20)->getMeasurement(),
              core::ExerciseMeasurement::Duration);
}

TEST(DatabaseInitializerTest, MigratesVersionOneDatabase) {
    Database db(":memory:");
    db.executeFile(std::string(WORKOUT_FIXTURES_DIR) + "/schema_v1.sql");

    // A row that already existed before the migration must keep its data.
    db.execute("INSERT INTO exercises (id, name) VALUES (1, 'Legacy Squat');");

    DatabaseInitializer(db, WORKOUT_DATA_DIR).initialize();

    EXPECT_EQ(schemaVersion(db), DatabaseInitializer::kCurrentSchemaVersion);
    ExerciseRepository repo(db);
    ASSERT_EQ(repo.findAll().size(), 58u);

    const auto legacy = repo.findById(1);
    ASSERT_TRUE(legacy.has_value());
    EXPECT_EQ(legacy->getName(), "Legacy Squat");
    EXPECT_EQ(legacy->getSelectionPriority(), 100);

    const auto goblet = repo.findById(34);
    ASSERT_TRUE(goblet.has_value());
    EXPECT_EQ(goblet->getName(), "Goblet Squat");
}

TEST(DatabaseInitializerTest, MigratesVersionTwoDurationAndOneRepMaxData) {
    Database db(":memory:");
    db.executeFile(std::string(WORKOUT_FIXTURES_DIR) + "/schema_v1.sql");
    db.executeFile(std::string(WORKOUT_DATA_DIR) +
                   "/migrations/002_add_selection_priority.sql");
    ASSERT_EQ(schemaVersion(db), 2);

    db.execute("INSERT INTO exercises (id, name, kind, estimated_set_duration_sec) "
               "VALUES (4, 'Pull-up', 0, 60);");
    db.execute("INSERT INTO exercises (id, name, kind, estimated_set_duration_sec) "
               "VALUES (20, 'Plank', 0, 45);");
    db.execute("INSERT INTO exercises (id, name, kind, estimated_set_duration_sec) "
               "VALUES (26, 'Treadmill Run', 2, 60);");
    db.execute("INSERT INTO user_profiles (id, name, height_cm, weight_kg, age_years) "
               "VALUES (1, 'Legacy User', 180.0, 80.0, 30);");
    db.execute("INSERT INTO user_estimated_1rm (profile_id, exercise_id, weight_kg) "
               "VALUES (1, 4, 50.0), (1, 20, 10.0), (1, 26, 70.0);");
    db.execute("INSERT INTO workout_plans (id, user_id, name, days_per_week) "
               "VALUES (1, 1, 'Legacy Plan', 1);");
    db.execute("INSERT INTO plan_days (id, plan_id, day_index, name) "
               "VALUES (1, 1, 0, 'Day A');");
    db.execute("INSERT INTO plan_exercises "
               "(plan_day_id, exercise_id, position, sets, reps, rest_sec, weight_kg) "
               "VALUES (1, 4, 0, 4, 8, 90, 5.0), "
               "(1, 20, 1, 3, 10, 30, 2.5), "
               "(1, 26, 2, 1, 5, 60, NULL);");

    DatabaseInitializer(db, WORKOUT_DATA_DIR).initialize();

    EXPECT_EQ(schemaVersion(db), DatabaseInitializer::kCurrentSchemaVersion);
    ExerciseRepository exercises(db);
    ASSERT_EQ(exercises.findAll().size(), 58u);
    EXPECT_EQ(exercises.findById(4)->getMeasurement(),
              core::ExerciseMeasurement::Reps);
    EXPECT_EQ(exercises.findById(20)->getMeasurement(),
              core::ExerciseMeasurement::Duration);
    EXPECT_EQ(exercises.findById(26)->getMeasurement(),
              core::ExerciseMeasurement::Duration);

    UserRepository users(db);
    const auto profile = users.findById(1);
    ASSERT_TRUE(profile.has_value());
    EXPECT_DOUBLE_EQ(profile->getEstimated1RM(4), 50.0);
    EXPECT_DOUBLE_EQ(profile->getEstimated1RM(20), 0.0);
    EXPECT_DOUBLE_EQ(profile->getEstimated1RM(26), 0.0);

    PlanRepository plans(db);
    const auto plan = plans.findById(1);
    ASSERT_TRUE(plan.has_value());
    ASSERT_EQ(plan->days.size(), 1u);
    ASSERT_EQ(plan->days[0].exercises.size(), 3u);

    const PlanExerciseRecord& pullUp = plan->days[0].exercises[0];
    EXPECT_EQ(pullUp.exerciseId, 4);
    EXPECT_EQ(pullUp.sets, 4);
    ASSERT_TRUE(pullUp.reps.has_value());
    EXPECT_EQ(*pullUp.reps, 8);
    EXPECT_FALSE(pullUp.durationSec.has_value());
    ASSERT_TRUE(pullUp.weightKg.has_value());
    EXPECT_DOUBLE_EQ(*pullUp.weightKg, 5.0);

    const PlanExerciseRecord& plank = plan->days[0].exercises[1];
    EXPECT_EQ(plank.exerciseId, 20);
    EXPECT_EQ(plank.sets, 3);
    EXPECT_FALSE(plank.reps.has_value());
    ASSERT_TRUE(plank.durationSec.has_value());
    EXPECT_EQ(*plank.durationSec, 45);
    EXPECT_FALSE(plank.weightKg.has_value());

    const PlanExerciseRecord& run = plan->days[0].exercises[2];
    EXPECT_EQ(run.exerciseId, 26);
    EXPECT_EQ(run.sets, 1);
    EXPECT_FALSE(run.reps.has_value());
    ASSERT_TRUE(run.durationSec.has_value());
    EXPECT_EQ(*run.durationSec, 60);
    EXPECT_FALSE(run.weightKg.has_value());
}

TEST(DatabaseInitializerTest, IsIdempotent) {
    Database db(":memory:");
    DatabaseInitializer initializer(db, WORKOUT_DATA_DIR);
    initializer.initialize();
    initializer.initialize();

    ExerciseRepository repo(db);
    EXPECT_EQ(repo.findAll().size(), 58u);
}

TEST(DatabaseInitializerTest, RejectsNewerSchemaVersion) {
    Database db(":memory:");
    db.execute("PRAGMA user_version = 99;");

    EXPECT_THROW(DatabaseInitializer(db, WORKOUT_DATA_DIR).initialize(),
                 std::runtime_error);
}

} // namespace
} // namespace workout::infra