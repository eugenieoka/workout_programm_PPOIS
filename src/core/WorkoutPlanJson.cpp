#include "core/WorkoutPlan.h"

#include <cstddef>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

#include <nlohmann/json.hpp>

namespace workout::core {
namespace {

using json = nlohmann::json;

ExerciseMeasurement measurementFromString(const std::string& value) {
    if (value == "Reps") {
        return ExerciseMeasurement::Reps;
    }
    if (value == "Duration") {
        return ExerciseMeasurement::Duration;
    }
    throw std::runtime_error("Unknown Measurement value: " + value);
}

PlannedExercise plannedExerciseFromJson(const json& value) {
    if (!value.is_object()) {
        throw std::runtime_error("Exercise must be a JSON object");
    }

    PlannedExercise exercise;
    exercise.exerciseId = value.at("ExerciseId").get<ExerciseId>();
    exercise.sets = value.at("Sets").get<int>();
    if (value.contains("Measurement") && !value.at("Measurement").is_null()) {
        if (!value.at("Measurement").is_string()) {
            throw std::runtime_error("Measurement must be a string");
        }
        exercise.measurement =
            measurementFromString(value.at("Measurement").get<std::string>());
    } else if (value.contains("DurationSec") && !value.at("DurationSec").is_null()) {
        exercise.measurement = ExerciseMeasurement::Duration;
    }

    if (exercise.measurement == ExerciseMeasurement::Duration) {
        if (!value.contains("DurationSec") || value.at("DurationSec").is_null()) {
            throw std::runtime_error("DurationSec is required for duration exercises");
        }
        if (value.contains("Reps") && !value.at("Reps").is_null()) {
            throw std::runtime_error("Reps is not allowed for duration exercises");
        }
        exercise.durationSec = value.at("DurationSec").get<int>();
        exercise.reps = 0;
    } else {
        if (value.contains("DurationSec") && !value.at("DurationSec").is_null()) {
            throw std::runtime_error("DurationSec is not allowed for reps exercises");
        }
        exercise.reps = value.at("Reps").get<int>();
        exercise.durationSec = 0;
    }

    exercise.restSec = value.at("RestSec").get<int>();
    if (value.contains("WeightKg") && !value.at("WeightKg").is_null()) {
        if (!value.at("WeightKg").is_number()) {
            throw std::runtime_error("WeightKg must be a number or null");
        }
        exercise.weightKg = value.at("WeightKg").get<double>();
    }
    return exercise;
}

PlanDay planDayFromJson(const json& value) {
    if (!value.is_object()) {
        throw std::runtime_error("Day must be a JSON object");
    }

    PlanDay day;
    day.dayIndex = value.at("DayIndex").get<int>();
    day.name = value.at("Name").get<std::string>();

    const json& exercises = value.at("Exercises");
    if (!exercises.is_array()) {
        throw std::runtime_error("Exercises must be an array");
    }

    day.exercises.reserve(exercises.size());
    for (const auto& exercise : exercises) {
        day.exercises.push_back(plannedExerciseFromJson(exercise));
    }

    return day;
}

} // namespace

std::string WorkoutPlan::toJson() const {
    const ValidationResult validation = validate();
    if (!validation.isValid) {
        throw std::invalid_argument(validation.toString());
    }

    json root;
    root["Days"] = json::array();

    for (const PlanDay& day : days_) {
        json dayJson;
        dayJson["DayIndex"] = day.dayIndex;
        dayJson["Name"] = day.name;
        dayJson["Exercises"] = json::array();

        for (const PlannedExercise& exercise : day.exercises) {
            json exerciseJson = {
                {"ExerciseId", exercise.exerciseId},
                {"Sets", exercise.sets},
                {"RestSec", exercise.restSec}
            };
            if (exercise.measurement == ExerciseMeasurement::Duration) {
                exerciseJson["Measurement"] = "Duration";
                exerciseJson["DurationSec"] = exercise.durationSec;
            } else {
                exerciseJson["Measurement"] = "Reps";
                exerciseJson["Reps"] = exercise.reps;
                if (exercise.weightKg) {
                    exerciseJson["WeightKg"] = *exercise.weightKg;
                }
            }
            dayJson["Exercises"].push_back(std::move(exerciseJson));
        }

        root["Days"].push_back(std::move(dayJson));
    }

    return root.dump(2);
}

WorkoutPlan WorkoutPlan::fromJson(const std::string& text) {
    try {
        const json root = json::parse(text);
        if (!root.is_object()) {
            throw std::runtime_error("Root must be a JSON object");
        }

        const json& daysJson = root.at("Days");
        if (!daysJson.is_array()) {
            throw std::runtime_error("Days must be an array");
        }

        std::vector<PlanDay> days;
        days.reserve(daysJson.size());
        for (const auto& dayJson : daysJson) {
            days.push_back(planDayFromJson(dayJson));
        }

        WorkoutPlan plan{std::move(days)};
        const ValidationResult validation = plan.validate();
        if (!validation.isValid) {
            throw std::runtime_error(validation.toString());
        }
        return plan;
    } catch (const std::exception& error) {
        throw std::runtime_error(std::string("WorkoutPlan::fromJson: ") + error.what());
    }
}

} // namespace workout::core
