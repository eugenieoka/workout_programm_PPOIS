import Foundation

enum WorkoutStrings {
    static let errorProfileNotFound = "Профиль не найден."
    static let errorExerciseNotFound = "Упражнение не найдено."
    static let errorEmptyPlan = "Не удалось подобрать упражнения для плана."
    static let errorInvalidArgument = "Некорректные данные."
    static let errorDatabase = "Ошибка базы данных."
    static let errorUnknown = "Ошибка приложения."

    static let validationDefault = "Проверьте введённые данные."
    static let validationInvalidName = "Введите имя профиля."
    static let validationNameTooLong = "Имя слишком длинное (не более 100 символов)."
    static let validationInvalidAge = "Возраст должен быть от 13 до 100 лет."
    static let validationHeightOutOfRange = "Рост должен быть больше 50 и меньше 250 см."
    static let validationWeightOutOfRange = "Вес должен быть больше 20 и меньше 300 кг."
    static let validationInvalidBodyFat = "Процент жира должен быть от 3 до 50 (или не указан)."
    static let validationInvalidTrainingAge = "Тренировочный стаж не может превышать возраст."
    static let validationInvalidGender = "Некорректный пол."
    static let validationInvalidLevel = "Некорректный уровень подготовки."
    static let validationInvalidGoal = "Некорректная цель тренировок."
    static let validationInvalidFrequency = "Количество тренировок в неделю — от 2 до 6."
    static let validationInvalidMaxSession = "Лимит сессии должен быть от 10 до 300 минут."

    static func validationMessage(for code: String?) -> String {
        switch code {
        case "INVALID_NAME": return validationInvalidName
        case "NAME_TOO_LONG": return validationNameTooLong
        case "INVALID_AGE": return validationInvalidAge
        case "HEIGHT_OUT_OF_RANGE": return validationHeightOutOfRange
        case "WEIGHT_OUT_OF_RANGE": return validationWeightOutOfRange
        case "INVALID_BODY_FAT": return validationInvalidBodyFat
        case "INVALID_TRAINING_AGE": return validationInvalidTrainingAge
        case "INVALID_GENDER": return validationInvalidGender
        case "INVALID_LEVEL": return validationInvalidLevel
        case "INVALID_GOAL": return validationInvalidGoal
        case "INVALID_FREQUENCY": return validationInvalidFrequency
        case "INVALID_MAX_SESSION": return validationInvalidMaxSession
        default: return validationDefault
        }
    }
}
