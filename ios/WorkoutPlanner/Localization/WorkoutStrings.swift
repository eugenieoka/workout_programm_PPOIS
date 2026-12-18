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

    static let appTitle = "Планировщик тренировок"
    static let startupErrorTitle = "Не удалось запустить приложение"
    static let errorAlertTitle = "Ошибка"

    static let tabProfiles = "Профили"
    static let tabCatalog = "Каталог"
    static let tabGenerator = "Генератор"
    static let tabPlans = "Планы"

    static let placeholderProfiles = "Здесь будут профили, параметры тела и 1ПМ."
    static let placeholderCatalog = "Здесь будет каталог упражнений с поиском и фильтрами."
    static let placeholderGenerator = "Здесь можно будет сгенерировать план тренировок."
    static let placeholderPlans = "Здесь будут сохранённые планы тренировок."

    static let nameField = "Имя"
    static let ageField = "Возраст"
    static let genderField = "Пол"
    static let heightField = "Рост, см"
    static let weightField = "Вес, кг"
    static let bodyFatField = "Процент жира"
    static let trainingAgeField = "Тренировочный стаж, мес"
    static let levelField = "Уровень"
    static let goalField = "Цель"
    static let frequencyField = "Частота тренировок"
    static let equipmentField = "Оборудование"
    static let healthField = "Ограничения здоровья"
    static let maxSessionField = "Лимит сессии, мин"
    static let notesField = "Заметки"
    static let planStatusField = "Статус"
    static let daysPerWeekField = "Дней в неделю"

    static let newProfileTitle = "Новый профиль"
    static let editProfileTitle = "Редактировать профиль"
    static let createProfile = "Создать профиль"
    static let noProfilesTitle = "Профилей пока нет"
    static let noProfilesDescription = "Создайте профиль, чтобы подбирать планы тренировок."
    static let deleteProfile = "Удалить профиль"
    static let deleteProfileTitle = "Удалить профиль?"
    static let deleteProfileMessage = "Профиль, его 1ПМ и планы будут удалены."
    static let selectProfile = "Сделать текущим"
    static let currentProfile = "Текущий профиль"
    static let oneRepMaxManagement = "Управление 1ПМ"

    static let mainSectionTitle = "Основное"
    static let bodySectionTitle = "Параметры тела"
    static let trainingSectionTitle = "Подготовка"
    static let equipmentSectionTitle = "Доступное оборудование"
    static let healthSectionTitle = "Ограничения здоровья"
    static let additionalSectionTitle = "Дополнительно"
    static let actionsSectionTitle = "Действия"

    static let specifyBodyFat = "Указать процент жира"
    static let limitSession = "Ограничить время сессии"
    static let sessionLimitLabel = "Лимит сессии"
    static let bodyFatUnknown = "не указано"
    static let maxSessionNotSet = "не задан"
    static let bmiLabel = "ИМТ"
    static let bmrLabel = "Базовый метаболизм"
    static let tdeeLabel = "Суточный расход энергии"
    static let ffmiLabel = "FFMI"
    static let targetCaloriesLabel = "Целевые калории"

    static let cancel = "Отмена"
    static let save = "Сохранить"
    static let delete = "Удалить"
    static let ok = "OK"

    static let oneRepMaxTitle = "1ПМ"
    static let oneRepMaxSectionTitle = "Рабочий вес"
    static let exerciseField = "Упражнение"
    static let addOneRepMax = "Добавить 1ПМ"
    static let newOneRepMaxTitle = "Новый 1ПМ"
    static let editOneRepMaxTitle = "Изменить 1ПМ"
    static let noOneRepMaxesTitle = "1ПМ пока не заданы"
    static let noOneRepMaxesDescription =
        "Добавьте максимальный вес на одно повторение, чтобы план рассчитывал примерные рабочие веса."
    static let deleteOneRepMaxTitle = "Удалить 1ПМ?"
    static let oneRepMaxInvalidWeight = "Вес должен быть больше 0 кг."
    static let allExercisesHaveOneRepMax = "Для всех упражнений уже задан 1ПМ."

    static let planActive = "активен"
    static let planInactive = "неактивен"
    static let approximateWeightPreviewNote =
        "Вес рассчитан по 1ПМ и является примерным ориентиром. Придерживаться его не обязательно."
    static let approximateWeightPlanNote =
        "Примечание: вес указан примерно. Придерживаться его не обязательно."

    static let avoidAxialLoadingLabel = "избегать осевой нагрузки"
    static let avoidSpinalFlexionLabel = "избегать сгибания позвоночника"
    static let avoidOverheadMotionLabel = "избегать движений над головой"
    static let avoidDeepKneeFlexionLabel = "избегать глубокого сгибания коленей"
    static let preferUnilateralLabel = "предпочитать односторонние упражнения"

    private static let equipmentLabels: [(Equipment, String)] = [
        (.barbell, "штанга"),
        (.dumbbells, "гантели"),
        (.powerRack, "силовая рама"),
        (.cableMachine, "блочный тренажёр"),
        (.machines, "тренажёры"),
        (.pullUpBar, "турник"),
        (.dipStation, "брусья"),
        (.bands, "резинки"),
        (.kettlebells, "гири"),
        (.cardioMachines, "кардиотренажёры"),
        (.bench, "скамья"),
    ]

    private static let healthConstraintLabels: [(HealthConstraint, String)] = [
        (.lowerBackPain, "нижняя часть спины"),
        (.kneePain, "колени"),
        (.shoulderImpingement, "плечи"),
        (.elbowTendinopathy, "локти"),
        (.wristPain, "запястья"),
        (.hipImpingement, "тазобедренные суставы"),
        (.cardiovascularIssue, "сердечно-сосудистые"),
        (.hernia, "грыжа"),
        (.custom, "другое"),
    ]

    private static let muscleGroupLabels = [
        "верх груди",
        "низ груди",
        "широчайшие",
        "трапеции",
        "ромбовидные",
        "квадрицепсы",
        "ягодицы",
        "бицепс бедра",
        "икры",
        "передние дельты",
        "средние дельты",
        "задние дельты",
        "бицепс",
        "трицепс",
        "предплечья",
        "пресс",
        "косые мышцы",
        "поясница",
    ]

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

    static func genderLabel(_ gender: Gender) -> String {
        switch gender {
        case .male: return "мужской"
        case .female: return "женский"
        case .other: return "другой"
        }
    }

    static func levelLabel(_ level: ExperienceLevel) -> String {
        switch level {
        case .novice: return "новичок"
        case .intermediate: return "средний"
        case .advanced: return "продвинутый"
        }
    }

    static func goalLabel(_ goal: TrainingGoal) -> String {
        switch goal {
        case .strength: return "сила"
        case .hypertrophy: return "гипертрофия"
        case .weightLoss: return "похудение"
        case .maintenance: return "поддержание"
        }
    }

    static func frequencyLabel(_ frequency: TrainingFrequency) -> String {
        let days = frequency.days
        let suffix = (2...4).contains(days) ? "раза в неделю" : "раз в неделю"
        return "\(days) \(suffix)"
    }

    static func equipmentLabel(_ equipment: Equipment) -> String {
        if equipment.isEmpty {
            return "без оборудования"
        }
        return equipmentLabels.first { equipment.contains($0.0) }?.1 ?? "оборудование"
    }

    static func equipmentListLabel(_ equipment: Equipment) -> String {
        guard !equipment.isEmpty else {
            return equipmentLabel(equipment)
        }
        return equipmentLabels
            .filter { equipment.contains($0.0) }
            .map(\.1)
            .joined(separator: ", ")
    }

    static func healthConstraintLabel(_ constraint: HealthConstraint) -> String {
        if constraint.isEmpty {
            return "нет"
        }
        return healthConstraintLabels.first { constraint.contains($0.0) }?.1 ?? "неизвестно"
    }

    static func healthConstraintListLabel(_ constraints: HealthConstraint) -> String {
        guard !constraints.isEmpty else {
            return healthConstraintLabel(constraints)
        }
        return healthConstraintLabels
            .filter { constraints.contains($0.0) }
            .map(\.1)
            .joined(separator: ", ")
    }

    static func muscleGroupLabel(_ muscle: MuscleGroup) -> String {
        guard muscleGroupLabels.indices.contains(muscle.rawValue) else {
            return "неизвестно"
        }
        return muscleGroupLabels[muscle.rawValue]
    }

    static func structureLabel(_ structure: ExerciseStructure) -> String {
        switch structure {
        case .compound: return "многосуставное"
        case .isolation: return "изолирующее"
        }
    }

    static func kindLabel(_ kind: ExerciseKind) -> String {
        switch kind {
        case .resistance: return "силовое"
        case .olympic: return "олимпийское"
        case .cardio: return "кардио"
        case .mobility: return "мобильность"
        }
    }

    static func purposeLabel(_ purpose: PurposeType) -> String {
        switch purpose {
        case .main: return "основное"
        case .accessory: return "вспомогательное"
        case .corrective: return "корректирующее"
        case .conditioning: return "кондиционное"
        case .warmup: return "разминочное"
        }
    }

    static func movementPatternLabel(_ pattern: MovementPattern) -> String {
        switch pattern {
        case .squat: return "приседание"
        case .hinge: return "наклон"
        case .lunge: return "выпад"
        case .pushHorizontal: return "горизонтальный жим"
        case .pushVertical: return "вертикальный жим"
        case .pullHorizontal: return "горизонтальная тяга"
        case .pullVertical: return "вертикальная тяга"
        case .carry: return "переноска"
        case .rotation: return "вращение"
        case .other: return "другое"
        }
    }

    static func focusLabel(_ focus: SpecializationFocus) -> String {
        switch focus {
        case .none: return "без специализации"
        case .chest: return "грудь"
        case .back: return "спина"
        case .legs: return "ноги"
        case .shoulders: return "плечи"
        case .arms: return "руки"
        case .core: return "пресс"
        }
    }

    static func planStatusLabel(_ isActive: Bool) -> String {
        isActive ? planActive : planInactive
    }

    static func ageLabel(_ years: Int) -> String {
        let mod100 = years % 100
        let mod10 = years % 10
        if (11...14).contains(mod100) {
            return "\(years) лет"
        }
        switch mod10 {
        case 1: return "\(years) год"
        case 2...4: return "\(years) года"
        default: return "\(years) лет"
        }
    }

    static func profileHealthLabel(for profile: UserProfile) -> String {
        var values = healthConstraintLabels
            .filter { profile.healthConstraints.contains($0.0) }
            .map(\.1)
        if profile.avoidAxialLoading {
            values.append(avoidAxialLoadingLabel)
        }
        if profile.avoidSpinalFlexion {
            values.append(avoidSpinalFlexionLabel)
        }
        if profile.avoidOverheadMotion {
            values.append(avoidOverheadMotionLabel)
        }
        if profile.avoidDeepKneeFlexion {
            values.append(avoidDeepKneeFlexionLabel)
        }
        if profile.preferUnilateral {
            values.append(preferUnilateralLabel)
        }
        return values.isEmpty ? "нет" : values.joined(separator: ", ")
    }
}
