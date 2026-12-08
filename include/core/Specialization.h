#pragma once

#include <cstdint>
#include <optional>

#include "Exercise.h"

namespace workout::core {

/**
 * @brief Optional focus for a generated workout plan.
 *
 * The focus adds volume for one major muscle group without replacing the
 * normal goal-based split. Presentation layers map the value to their own
 * labels.
 */
enum class SpecializationFocus : uint8_t {
    None = 0,
    Chest,
    Back,
    Legs,
    Shoulders,
    Arms,
    Core
};

[[nodiscard]] std::optional<MajorMuscleGroup> toMajorGroup(
    SpecializationFocus focus) noexcept;

[[nodiscard]] const char* toString(SpecializationFocus focus) noexcept;

} // namespace workout::core
