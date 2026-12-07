#include "core/Specialization.h"

namespace workout::core {

std::optional<MajorMuscleGroup> toMajorGroup(SpecializationFocus focus) noexcept {
    switch (focus) {
        case SpecializationFocus::None:
            return std::nullopt;
        case SpecializationFocus::Chest:
            return MajorMuscleGroup::Chest;
        case SpecializationFocus::Back:
            return MajorMuscleGroup::Back;
        case SpecializationFocus::Legs:
            return MajorMuscleGroup::Legs;
        case SpecializationFocus::Shoulders:
            return MajorMuscleGroup::Shoulders;
        case SpecializationFocus::Arms:
            return MajorMuscleGroup::Arms;
        case SpecializationFocus::Core:
            return MajorMuscleGroup::Core;
    }
    return std::nullopt;
}

const char* toString(SpecializationFocus focus) noexcept {
    switch (focus) {
        case SpecializationFocus::None:
            return "None";
        case SpecializationFocus::Chest:
            return "Chest";
        case SpecializationFocus::Back:
            return "Back";
        case SpecializationFocus::Legs:
            return "Legs";
        case SpecializationFocus::Shoulders:
            return "Shoulders";
        case SpecializationFocus::Arms:
            return "Arms";
        case SpecializationFocus::Core:
            return "Core";
    }
    return "Unknown";
}

} // namespace workout::core
