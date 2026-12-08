#include <gtest/gtest.h>

#include "TestHelpers.h"
#include "db/DatabaseInitializer.h"
#include "db/ExerciseRepository.h"
#include "db/PlanRepository.h"
#include "db/SqlTime.h"
#include "db/UserRepository.h"

#include <algorithm>
#include <chrono>
#include <cmath>
#include <filesystem>
#include <fstream>
#include <iterator>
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

bool hasTable(Database& db, const std::string& name) {
    Statement stmt(db.getRawConnection(),
                   "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?;");
    stmt.bind(1, name);
    return stmt.step();
}

bool hasColumn(Database& db, const std::string& table, const std::string& column) {
    // PRAGMA table_info does not accept bind parameters; the table name is a
    // test constant, so concatenation is safe here.
    Statement stmt(db.getRawConnection(), "PRAGMA table_info(" + table + ");");
    while (stmt.step()) {
        if (stmt.columnText(1) == column) {
            return true;
        }
    }
    return false;
}

// Temporary data directory with a unique name per test.
class TempDir {
public:
    explicit TempDir(const std::string& name)
        : path_(std::filesystem::temp_directory_path() /
                ("workout_db_test_" + name + "_" +
                 std::to_string(std::chrono::steady_clock::now()
                                    .time_since_epoch()
                                    .count()))) {
        std::filesystem::create_directories(path_);
    }

    ~TempDir() {
        std::error_code error;
        std::filesystem::remove_all(path_, error);
    }

    TempDir(const TempDir&) = delete;
    TempDir& operator=(const TempDir&) = delete;

    [[nodiscard]] std::string path() const { return path_.string(); }

    void write(const std::string& relative, const std::string& content) const {
        const std::filesystem::path file = path_ / relative;
        std::filesystem::create_directories(file.parent_path());
        std::ofstream out(file, std::ios::binary);
        out << content;
        if (!out) {
            throw std::runtime_error("Failed to write " + file.string());
        }
    }

    void copyFile(const std::string& source, const std::string& relative) const {
        const std::filesystem::path target = path_ / relative;
        std::filesystem::create_directories(target.parent_path());
        std::filesystem::copy_file(source, target,
                                   std::filesystem::copy_options::overwrite_existing);
    }

private:
    std::filesystem::path path_;
};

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
    ASSERT_EQ(exercises.size(), 36u);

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

    // A second save -> UPDATE.
    const auto updated = core::Exercise::create(
        100, "Test Cable Fly 2", loaded->getDescription(), loaded->getPrimaryMuscle(),
        loaded->getSecondaryMuscles(), loaded->getStructure(), loaded->getKind(),
        loaded->getPurposeType(), loaded->getMovementPattern(),
        loaded->getRequiredEquipment(), loaded->getOptionalEquipment(),
        loaded->getDifficulty(), loaded->getMET(), loaded->getEstimatedSetDurationSec(),
        loaded->getInstructions(), loaded->getVideoUrl(), loaded->isPowerliftingLift(),
        loaded->hasAxialLoading(), loaded->hasSpinalFlexion(), loaded->hasOverheadMotion(),
        loaded->hasDeepKneeFlexion(), loaded->isUnilateral(),
        loaded->getRegressionId(), loaded->getProgressionId());
    ASSERT_TRUE(updated.has_value());
    EXPECT_EQ(repo.save(*updated), 100);
    EXPECT_EQ(repo.findById(100)->getName(), "Test Cable Fly 2");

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

    PlanDayRecord dayA;
    dayA.name = "Day A";
    dayA.exercises = {squat, bench};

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
    ASSERT_EQ(loaded->days[0].exercises.size(), 2u);
    EXPECT_EQ(loaded->days[0].exercises[0].position, 0);
    EXPECT_EQ(loaded->days[0].exercises[1].position, 1);
    ASSERT_TRUE(loaded->days[0].exercises[0].weightKg.has_value());
    EXPECT_DOUBLE_EQ(*loaded->days[0].exercises[0].weightKg, 100.0);
    EXPECT_FALSE(loaded->days[0].exercises[1].weightKg.has_value());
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

TEST_F(DatabaseTest, PlanUpdatedAtRefreshesOnUpdate) {
    const int64_t userId = createUser();
    PlanRepository repo(*db);

    PlanRecord plan;
    plan.userId = userId;
    plan.name = "Timestamp Plan";
    plan.daysPerWeek = 1;
    plan.createdAt = "2000-01-01T00:00:00Z";
    plan.updatedAt = "2000-01-01T00:00:00Z";

    const int64_t planId = repo.save(plan);
    const auto created = repo.findById(planId);
    ASSERT_TRUE(created.has_value());
    // An explicit timestamp is honoured on INSERT (imports).
    EXPECT_EQ(created->createdAt, "2000-01-01T00:00:00Z");
    EXPECT_EQ(created->updatedAt, "2000-01-01T00:00:00Z");

    auto changed = *created;
    changed.name = "Timestamp Plan v2";
    repo.save(changed);

    const auto updated = repo.findById(planId);
    ASSERT_TRUE(updated.has_value());
    EXPECT_EQ(updated->name, "Timestamp Plan v2");
    // created_at is preserved, updated_at always reflects the save.
    EXPECT_EQ(updated->createdAt, "2000-01-01T00:00:00Z");
    EXPECT_NE(updated->updatedAt, "2000-01-01T00:00:00Z");
}

TEST_F(DatabaseTest, PlanAutoIndexesFollowExplicitOnes) {
    const int64_t userId = createUser();
    PlanRepository repo(*db);

    PlanExerciseRecord first;
    first.exerciseId = 1;
    first.sets = 3;
    first.reps = 5;
    first.position = 0;

    PlanExerciseRecord second;
    second.exerciseId = 3;
    second.sets = 3;
    second.reps = 5;
    second.position = -1; // automatic -> after position 0

    PlanDayRecord explicitDay;
    explicitDay.dayIndex = 1;
    explicitDay.name = "Explicit";
    explicitDay.exercises = {first, second};

    PlanDayRecord autoDay;
    autoDay.dayIndex = -1; // automatic -> after day 1
    autoDay.name = "Auto";
    autoDay.exercises = {first};

    PlanRecord plan;
    plan.userId = userId;
    plan.days = {explicitDay, autoDay};

    const int64_t planId = repo.save(plan);
    const auto loaded = repo.findById(planId);
    ASSERT_TRUE(loaded.has_value());
    ASSERT_EQ(loaded->days.size(), 2u);
    EXPECT_EQ(loaded->days[0].dayIndex, 1);
    EXPECT_EQ(loaded->days[1].dayIndex, 2);
    ASSERT_EQ(loaded->days[0].exercises.size(), 2u);
    EXPECT_EQ(loaded->days[0].exercises[0].position, 0);
    EXPECT_EQ(loaded->days[0].exercises[1].position, 1);
}

TEST_F(DatabaseTest, PlanRejectsDuplicateExplicitIndexes) {
    const int64_t userId = createUser();
    PlanRepository repo(*db);

    PlanExerciseRecord exercise;
    exercise.exerciseId = 1;
    exercise.sets = 3;
    exercise.reps = 5;

    PlanRecord duplicateDays;
    duplicateDays.userId = userId;
    PlanDayRecord dayOne;
    dayOne.dayIndex = 0;
    PlanDayRecord dayTwo;
    dayTwo.dayIndex = 0;
    duplicateDays.days = {dayOne, dayTwo};
    EXPECT_THROW(repo.save(duplicateDays), std::invalid_argument);

    PlanRecord duplicatePositions;
    duplicatePositions.userId = userId;
    PlanExerciseRecord posZeroA = exercise;
    posZeroA.position = 0;
    PlanExerciseRecord posZeroB = exercise;
    posZeroB.position = 0;
    PlanDayRecord day;
    day.exercises = {posZeroA, posZeroB};
    duplicatePositions.days = {day};
    EXPECT_THROW(repo.save(duplicatePositions), std::invalid_argument);

    // Both failed saves were rolled back completely.
    EXPECT_TRUE(repo.findByUser(userId).empty());
}

TEST(SqlTimeTest, ParsesCanonicalTimestamp) {
    const auto parsed = sql::fromIso("2026-03-20T14:22:00Z");
    EXPECT_EQ(sql::toIso(parsed), "2026-03-20T14:22:00Z");
}

TEST(SqlTimeTest, RejectsTrailingCharacters) {
    EXPECT_THROW(sql::fromIso("2026-01-01T00:00:00Zgarbage"), std::runtime_error);
    EXPECT_THROW(sql::fromIso("2026-01-01T00:00:00"), std::runtime_error);
}

TEST(SqlTimeTest, RejectsImpossibleDates) {
    EXPECT_THROW(sql::fromIso("2026-02-30T00:00:00Z"), std::runtime_error);
    EXPECT_THROW(sql::fromIso("2026-13-01T00:00:00Z"), std::runtime_error);
}

TEST(SqlTimeTest, RejectsGarbage) {
    EXPECT_THROW(sql::fromIso("not-a-date"), std::runtime_error);
    EXPECT_THROW(sql::fromIso(""), std::runtime_error);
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

TEST(DatabaseInitializerTest, CreatesSchemaVersionTwoForFreshDatabase) {
    Database db(":memory:");
    DatabaseInitializer(db, WORKOUT_DATA_DIR).initialize();

    EXPECT_EQ(schemaVersion(db), DatabaseInitializer::kCurrentSchemaVersion);
    ExerciseRepository repo(db);
    ASSERT_EQ(repo.findAll().size(), 36u);
    EXPECT_EQ(repo.findById(36)->getSelectionPriority(), 95);
}

TEST(DatabaseInitializerTest, MigratesVersionOneDatabase) {
    Database db(":memory:");
    db.executeFile(std::string(WORKOUT_FIXTURES_DIR) + "/schema_v1.sql");

    // A row that already existed before the migration must keep its data.
    db.execute("INSERT INTO exercises (id, name) VALUES (1, 'Legacy Squat');");

    DatabaseInitializer(db, WORKOUT_DATA_DIR).initialize();

    EXPECT_EQ(schemaVersion(db), 2);
    ExerciseRepository repo(db);
    ASSERT_EQ(repo.findAll().size(), 36u);

    const auto legacy = repo.findById(1);
    ASSERT_TRUE(legacy.has_value());
    EXPECT_EQ(legacy->getName(), "Legacy Squat");
    EXPECT_EQ(legacy->getSelectionPriority(), 100);

    const auto goblet = repo.findById(34);
    ASSERT_TRUE(goblet.has_value());
    EXPECT_EQ(goblet->getName(), "Goblet Squat");
}

TEST(DatabaseInitializerTest, IsIdempotent) {
    Database db(":memory:");
    DatabaseInitializer initializer(db, WORKOUT_DATA_DIR);
    initializer.initialize();
    initializer.initialize();

    ExerciseRepository repo(db);
    EXPECT_EQ(repo.findAll().size(), 36u);
}

TEST(DatabaseInitializerTest, RejectsNewerSchemaVersion) {
    Database db(":memory:");
    db.execute("PRAGMA user_version = 99;");

    EXPECT_THROW(DatabaseInitializer(db, WORKOUT_DATA_DIR).initialize(),
                 std::runtime_error);
}

TEST(DatabaseInitializerTest, RollsBackFailedMigration) {
    Database db(":memory:");
    db.executeFile(std::string(WORKOUT_FIXTURES_DIR) + "/schema_v1.sql");
    db.execute("INSERT INTO exercises (id, name) VALUES (1, 'Legacy Squat');");

    TempDir data("failed_migration");
    data.write("seed.sql", "");
    data.write("migrations/002_add_selection_priority.sql",
               "ALTER TABLE exercises ADD COLUMN selection_priority INTEGER NOT NULL DEFAULT 50\n"
               "    CHECK (selection_priority BETWEEN 0 AND 100);\n"
               "INSERT INTO missing_table (id) VALUES (1);\n"
               "PRAGMA user_version = 2;\n");

    EXPECT_THROW(DatabaseInitializer(db, data.path()).initialize(), std::runtime_error);

    // The ALTER and the version bump were rolled back together.
    EXPECT_EQ(schemaVersion(db), 1);
    EXPECT_FALSE(hasColumn(db, "exercises", "selection_priority"));

    Statement legacy(db.getRawConnection(), "SELECT name FROM exercises WHERE id = 1;");
    ASSERT_TRUE(legacy.step());
    EXPECT_EQ(legacy.columnText(0), "Legacy Squat");
}

TEST(DatabaseInitializerTest, RollsBackMigrationThatDoesNotBumpVersion) {
    Database db(":memory:");
    db.executeFile(std::string(WORKOUT_FIXTURES_DIR) + "/schema_v1.sql");

    TempDir data("missing_version_bump");
    data.write("seed.sql", "");
    data.write("migrations/002_add_selection_priority.sql",
               "ALTER TABLE exercises ADD COLUMN selection_priority INTEGER NOT NULL DEFAULT 50;\n");

    EXPECT_THROW(DatabaseInitializer(db, data.path()).initialize(), std::runtime_error);

    EXPECT_EQ(schemaVersion(db), 1);
    EXPECT_FALSE(hasColumn(db, "exercises", "selection_priority"));
}

TEST(DatabaseInitializerTest, RollsBackFreshSchemaWhenSeedFails) {
    Database db(":memory:");

    TempDir data("failed_seed");
    data.copyFile(std::string(WORKOUT_DATA_DIR) + "/schema.sql", "schema.sql");
    data.write("seed.sql", "INSERT INTO missing_table (id) VALUES (1);\n");

    EXPECT_THROW(DatabaseInitializer(db, data.path()).initialize(), std::runtime_error);

    // Initialization is all-or-nothing for a fresh file.
    EXPECT_EQ(schemaVersion(db), 0);
    EXPECT_FALSE(hasTable(db, "exercises"));
    EXPECT_FALSE(hasTable(db, "user_profiles"));
}

TEST(DatabaseInitializerTest, RollsBackSeedOnExistingDatabase) {
    Database db(":memory:");
    DatabaseInitializer(db, WORKOUT_DATA_DIR).initialize();

    TempDir data("failed_reseed");
    data.write("seed.sql",
               "INSERT OR IGNORE INTO exercises (id, name) VALUES (999, 'Partial Seed');\n"
               "INSERT INTO missing_table (id) VALUES (1);\n");

    EXPECT_THROW(DatabaseInitializer(db, data.path()).initialize(), std::runtime_error);

    EXPECT_EQ(schemaVersion(db), 2);
    Statement check(db.getRawConnection(),
                    "SELECT COUNT(*) FROM exercises WHERE id = 999;");
    ASSERT_TRUE(check.step());
    EXPECT_EQ(check.columnInt(0), 0);
}

TEST(DatabaseInitializerTest, SeedSurfacesConstraintViolations) {
    Database db(":memory:");
    DatabaseInitializer(db, WORKOUT_DATA_DIR).initialize();

    TempDir data("bad_seed_value");
    data.write("seed.sql",
               "INSERT INTO exercises (id, name, difficulty) VALUES (900, 'Bad', 9)\n"
               "ON CONFLICT (id) DO NOTHING;\n");

    // INSERT OR IGNORE would have dropped this row silently.
    EXPECT_THROW(DatabaseInitializer(db, data.path()).initialize(), std::runtime_error);

    Statement check(db.getRawConnection(),
                    "SELECT COUNT(*) FROM exercises WHERE id = 900;");
    ASSERT_TRUE(check.step());
    EXPECT_EQ(check.columnInt(0), 0);
}

TEST(DatabaseSeedFileTest, UsesUpsertInsteadOfInsertOrIgnore) {
    std::ifstream seed(std::string(WORKOUT_DATA_DIR) + "/seed.sql", std::ios::binary);
    ASSERT_TRUE(seed.good());
    const std::string content((std::istreambuf_iterator<char>(seed)),
                              std::istreambuf_iterator<char>());

    EXPECT_EQ(content.find("INSERT OR IGNORE"), std::string::npos);
    EXPECT_NE(content.find("ON CONFLICT"), std::string::npos);
}

TEST_F(DatabaseTest, RejectsInvalidConstraintValues) {
    EXPECT_THROW(
        db->execute(
            "INSERT INTO exercises (id, name, selection_priority) VALUES (500, 'Bad priority', 101);"),
        std::runtime_error);
    EXPECT_THROW(
        db->execute(
            "INSERT INTO exercises (id, name, difficulty) VALUES (501, 'Bad difficulty', 0);"),
        std::runtime_error);

    const int64_t userId = createUser();
    db->execute("INSERT INTO workout_plans (user_id, days_per_week) VALUES (" +
                std::to_string(userId) + ", 3);");
    const int64_t planId = db->lastInsertRowId();

    EXPECT_THROW(
        db->execute("INSERT INTO plan_days (plan_id, day_index) VALUES (" +
                    std::to_string(planId) + ", -1);"),
        std::runtime_error);

    db->execute("INSERT INTO plan_days (plan_id, day_index) VALUES (" +
                std::to_string(planId) + ", 0);");
    const int64_t dayId = db->lastInsertRowId();

    EXPECT_THROW(
        db->execute("INSERT INTO plan_exercises "
                    "(plan_day_id, exercise_id, position, sets, reps) VALUES (" +
                    std::to_string(dayId) + ", 1, 0, 0, 10);"),
        std::runtime_error);
    EXPECT_THROW(
        db->execute("INSERT INTO plan_exercises "
                    "(plan_day_id, exercise_id, position, sets, reps) VALUES (" +
                    std::to_string(dayId) + ", 1, 0, 3, 0);"),
        std::runtime_error);
}

} // namespace
} // namespace workout::infra