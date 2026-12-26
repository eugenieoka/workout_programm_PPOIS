#include "core/WorkoutPlan.h"

#include <gtest/gtest.h>

#include <stdexcept>
#include <string>
#include <vector>

namespace {

using namespace workout::core;

WorkoutPlan makePlan() {
    return WorkoutPlan{std::vector<PlanDay>{
        {0, "Upper A", {{10, 4, 10, 135, 85.0}, {20, 3, 12, 90}}},
        {1, "Lower A", {{30, 4, 5, 270}}}
    }};
}

} // namespace

TEST(WorkoutPlanJson, SerializesAllFields) {
    const std::string text = makePlan().toJson();

    EXPECT_NE(text.find("\"Days\": ["), std::string::npos);
    EXPECT_NE(text.find("\"DayIndex\": 0"), std::string::npos);
    EXPECT_NE(text.find("\"Name\": \"Upper A\""), std::string::npos);
    EXPECT_NE(text.find("\"ExerciseId\": 10"), std::string::npos);
    EXPECT_NE(text.find("\"Sets\": 4"), std::string::npos);
    EXPECT_NE(text.find("\"Measurement\": \"Reps\""), std::string::npos);
    EXPECT_NE(text.find("\"Reps\": 10"), std::string::npos);
    EXPECT_NE(text.find("\"RestSec\": 135"), std::string::npos);
    EXPECT_NE(text.find("\"WeightKg\": 85"), std::string::npos);
    EXPECT_NE(text.find("\"Name\": \"Lower A\""), std::string::npos);
    EXPECT_NE(text.find("\"RestSec\": 270"), std::string::npos);
}

TEST(WorkoutPlanJson, RoundTrips) {
    const WorkoutPlan plan = makePlan();
    const std::string text = plan.toJson();

    const WorkoutPlan restored = WorkoutPlan::fromJson(text);

    EXPECT_EQ(restored.getDayCount(), plan.getDayCount());
    ASSERT_EQ(restored.getDays().size(), plan.getDays().size());

    for (std::size_t i = 0; i < plan.getDays().size(); ++i) {
        EXPECT_EQ(restored.getDays()[i].dayIndex, plan.getDays()[i].dayIndex);
        EXPECT_EQ(restored.getDays()[i].name, plan.getDays()[i].name);
        ASSERT_EQ(restored.getDays()[i].exercises.size(),
                  plan.getDays()[i].exercises.size());

        for (std::size_t j = 0; j < plan.getDays()[i].exercises.size(); ++j) {
            EXPECT_EQ(restored.getDays()[i].exercises[j].exerciseId,
                      plan.getDays()[i].exercises[j].exerciseId);
            EXPECT_EQ(restored.getDays()[i].exercises[j].sets,
                      plan.getDays()[i].exercises[j].sets);
            EXPECT_EQ(restored.getDays()[i].exercises[j].reps,
                      plan.getDays()[i].exercises[j].reps);
            EXPECT_EQ(restored.getDays()[i].exercises[j].measurement,
                      plan.getDays()[i].exercises[j].measurement);
            EXPECT_EQ(restored.getDays()[i].exercises[j].durationSec,
                      plan.getDays()[i].exercises[j].durationSec);
            EXPECT_EQ(restored.getDays()[i].exercises[j].restSec,
                      plan.getDays()[i].exercises[j].restSec);
            const std::optional<double>& expectedWeight =
                plan.getDays()[i].exercises[j].weightKg;
            const std::optional<double>& restoredWeight =
                restored.getDays()[i].exercises[j].weightKg;
            EXPECT_EQ(restoredWeight.has_value(), expectedWeight.has_value());
            if (expectedWeight) {
                ASSERT_TRUE(restoredWeight.has_value());
                EXPECT_DOUBLE_EQ(*restoredWeight, *expectedWeight);
            }
        }
    }

    EXPECT_EQ(restored.toJson(), text);
}

TEST(WorkoutPlanJson, RoundTripsEmptyPlan) {
    const WorkoutPlan plan;
    const std::string text = plan.toJson();

    EXPECT_NE(text.find("\"Days\": []"), std::string::npos);

    const WorkoutPlan restored = WorkoutPlan::fromJson(text);
    EXPECT_TRUE(restored.isEmpty());
    EXPECT_EQ(restored.getDayCount(), 0u);
}

TEST(WorkoutPlanJson, AcceptsBoundaryValues) {
    const WorkoutPlan plan{std::vector<PlanDay>{
        {0, "Boundary", {{1, 1, 1, 0, 0.0}, {2, 20, 100, 3600}}}
    }};

    const WorkoutPlan restored = WorkoutPlan::fromJson(plan.toJson());
    ASSERT_EQ(restored.getDayCount(), 1u);
    ASSERT_EQ(restored.getDays()[0].exercises.size(), 2u);
    EXPECT_EQ(restored.getDays()[0].exercises[0].sets, 1);
    EXPECT_EQ(restored.getDays()[0].exercises[0].reps, 1);
    EXPECT_EQ(restored.getDays()[0].exercises[0].restSec, 0);
    ASSERT_TRUE(restored.getDays()[0].exercises[0].weightKg.has_value());
    EXPECT_DOUBLE_EQ(*restored.getDays()[0].exercises[0].weightKg, 0.0);
    EXPECT_EQ(restored.getDays()[0].exercises[1].sets, 20);
    EXPECT_EQ(restored.getDays()[0].exercises[1].reps, 100);
    EXPECT_EQ(restored.getDays()[0].exercises[1].restSec, 3600);
    EXPECT_FALSE(restored.getDays()[0].exercises[1].weightKg.has_value());
}

TEST(WorkoutPlanJson, RoundTripsDurationExercises) {
    const WorkoutPlan plan{std::vector<PlanDay>{
        {0, "Timed",
         {{20, 3, 0, 30, std::nullopt, ExerciseMeasurement::Duration, 45},
          {55, 1, 0, 0, std::nullopt, ExerciseMeasurement::Duration, 3600}}}
    }};

    const std::string text = plan.toJson();
    EXPECT_NE(text.find("\"Measurement\": \"Duration\""), std::string::npos);
    EXPECT_NE(text.find("\"DurationSec\": 45"), std::string::npos);
    EXPECT_EQ(text.find("\"Reps\""), std::string::npos);

    const WorkoutPlan restored = WorkoutPlan::fromJson(text);
    ASSERT_EQ(restored.getDays().size(), 1u);
    ASSERT_EQ(restored.getDays()[0].exercises.size(), 2u);
    const PlannedExercise& first = restored.getDays()[0].exercises[0];
    EXPECT_EQ(first.measurement, ExerciseMeasurement::Duration);
    EXPECT_EQ(first.sets, 3);
    EXPECT_EQ(first.reps, 0);
    EXPECT_EQ(first.durationSec, 45);
    EXPECT_EQ(first.restSec, 30);
    EXPECT_FALSE(first.weightKg.has_value());
    const PlannedExercise& second = restored.getDays()[0].exercises[1];
    EXPECT_EQ(second.measurement, ExerciseMeasurement::Duration);
    EXPECT_EQ(second.durationSec, 3600);
}

TEST(WorkoutPlanJson, AcceptsLegacyDurationPlanWithoutMeasurement) {
    const WorkoutPlan legacy = WorkoutPlan::fromJson(
        R"({"Days":[{"DayIndex":0,"Name":"Timed","Exercises":[{"ExerciseId":20,"Sets":3,"DurationSec":45,"RestSec":30}]}]})");
    ASSERT_EQ(legacy.getDays().size(), 1u);
    ASSERT_EQ(legacy.getDays()[0].exercises.size(), 1u);
    const PlannedExercise& exercise = legacy.getDays()[0].exercises[0];
    EXPECT_EQ(exercise.measurement, ExerciseMeasurement::Duration);
    EXPECT_EQ(exercise.durationSec, 45);
    EXPECT_EQ(exercise.reps, 0);
    EXPECT_FALSE(exercise.weightKg.has_value());
}

TEST(WorkoutPlanJson, OmitsUnsetWeightAndAcceptsLegacyPlans) {
    const WorkoutPlan plan{std::vector<PlanDay>{
        {0, "Upper A", {{10, 4, 10, 135}}}
    }};
    const std::string text = plan.toJson();
    EXPECT_EQ(text.find("WeightKg"), std::string::npos);

    const WorkoutPlan legacy = WorkoutPlan::fromJson(
        R"({"Days":[{"DayIndex":0,"Name":"Upper A","Exercises":[{"ExerciseId":10,"Sets":4,"Reps":10,"RestSec":135}]}]})");
    ASSERT_EQ(legacy.getDays()[0].exercises.size(), 1u);
    EXPECT_EQ(legacy.getDays()[0].exercises[0].measurement,
              ExerciseMeasurement::Reps);
    EXPECT_EQ(legacy.getDays()[0].exercises[0].reps, 10);
    EXPECT_EQ(legacy.getDays()[0].exercises[0].durationSec, 0);
    EXPECT_FALSE(legacy.getDays()[0].exercises[0].weightKg.has_value());

    const WorkoutPlan withNull = WorkoutPlan::fromJson(
        R"({"Days":[{"DayIndex":0,"Name":"A","Exercises":[{"ExerciseId":1,"Sets":3,"Reps":10,"RestSec":60,"WeightKg":null}]}]})");
    ASSERT_EQ(withNull.getDays()[0].exercises.size(), 1u);
    EXPECT_FALSE(withNull.getDays()[0].exercises[0].weightKg.has_value());
}

TEST(WorkoutPlanJson, RejectsMalformedJson) {
    EXPECT_THROW(WorkoutPlan::fromJson("{"), std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson("[]"), std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson("{}"), std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(R"({"Days":{}})"), std::runtime_error);
}

TEST(WorkoutPlanJson, RejectsInvalidDays) {
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":-1,"Name":"A","Exercises":[]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":" ","Exercises":[]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":{}}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[]},{"DayIndex":1,"Name":"B","Exercises":[]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A"}]})"),
                 std::runtime_error);
}

TEST(WorkoutPlanJson, RejectsInvalidExercises) {
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[{"ExerciseId":0,"Sets":3,"Reps":10,"RestSec":90}]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[{"ExerciseId":1,"Sets":0,"Reps":10,"RestSec":90}]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[{"ExerciseId":1,"Sets":21,"Reps":10,"RestSec":90}]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[{"ExerciseId":1,"Sets":3,"Reps":0,"RestSec":90}]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[{"ExerciseId":1,"Sets":3,"Reps":101,"RestSec":90}]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[{"ExerciseId":1,"Sets":3,"Reps":10,"RestSec":-1}]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[{"ExerciseId":1,"Sets":3,"Reps":10,"RestSec":3601}]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[{"ExerciseId":1,"Sets":3,"Reps":10}]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[{"ExerciseId":1,"Sets":3,"Reps":10,"RestSec":90,"WeightKg":-0.1}]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[{"ExerciseId":1,"Sets":3,"Reps":10,"RestSec":90,"WeightKg":"85"}]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[{"ExerciseId":20,"Sets":3,"DurationSec":45,"RestSec":30}]})}"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[{"ExerciseId":1,"Sets":3,"Reps":10,"DurationSec":45,"RestSec":90}]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[{"ExerciseId":20,"Sets":3,"Measurement":"Duration","RestSec":30}]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[{"ExerciseId":20,"Sets":3,"Measurement":"Duration","DurationSec":0,"RestSec":30}]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[{"ExerciseId":20,"Sets":3,"Measurement":"Duration","DurationSec":3601,"RestSec":30}]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[{"ExerciseId":20,"Sets":3,"Measurement":"Duration","DurationSec":45,"RestSec":30,"WeightKg":5.0}]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[{"ExerciseId":20,"Sets":3,"Measurement":"Duration","DurationSec":45,"Reps":10,"RestSec":30}]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[{"ExerciseId":1,"Sets":3,"Measurement":"Time","Reps":10,"RestSec":30}]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[{"ExerciseId":1,"Sets":3,"Measurement":1,"Reps":10,"RestSec":30}]}]})"),
                 std::runtime_error);
    EXPECT_THROW(WorkoutPlan::fromJson(
                     R"({"Days":[{"DayIndex":1,"Name":"A","Exercises":[[]]}]})"),
                 std::runtime_error);
}
