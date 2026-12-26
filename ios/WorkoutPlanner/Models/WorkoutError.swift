import Foundation

enum WorkoutError: Error, Equatable, LocalizedError {
    case validation(code: String?)
    case database
    case profileNotFound
    case exerciseNotFound
    case emptyPlan
    case invalidArgument
    case unsupportedMeasurement
    case unknown

    var errorDescription: String? {
        switch self {
        case .validation(let code):
            return WorkoutStrings.validationMessage(for: code)
        case .database:
            return WorkoutStrings.errorDatabase
        case .profileNotFound:
            return WorkoutStrings.errorProfileNotFound
        case .exerciseNotFound:
            return WorkoutStrings.errorExerciseNotFound
        case .emptyPlan:
            return WorkoutStrings.errorEmptyPlan
        case .invalidArgument:
            return WorkoutStrings.errorInvalidArgument
        case .unsupportedMeasurement:
            return WorkoutStrings.errorUnsupportedMeasurement
        case .unknown:
            return WorkoutStrings.errorUnknown
        }
    }

    var message: String {
        errorDescription ?? WorkoutStrings.errorUnknown
    }

    static func message(for error: Error) -> String {
        if let workoutError = error as? WorkoutError {
            return workoutError.message
        }
        return WorkoutError(error: error).message
    }
}
