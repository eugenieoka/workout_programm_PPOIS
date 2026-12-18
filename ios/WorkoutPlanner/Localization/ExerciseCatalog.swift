import Foundation

struct ExerciseLocalization: Hashable {
    let canonicalName: String
    let russianName: String
    let aliases: String
}

enum ExerciseCatalog {
    static let entries: [ExerciseLocalization] = [
        ExerciseLocalization(
            canonicalName: "Barbell Back Squat",
            russianName: "Приседания со штангой",
            aliases: "присед приседания штанга квадрицепсы"
        ),
        ExerciseLocalization(
            canonicalName: "Overhead Press",
            russianName: "Жим над головой",
            aliases: "жим стоя жим над головой плечи дельты"
        ),
        ExerciseLocalization(
            canonicalName: "Bench Press",
            russianName: "Жим лёжа",
            aliases: "жим лежа грудь"
        ),
        ExerciseLocalization(
            canonicalName: "Pull-up",
            russianName: "Подтягивания",
            aliases: "подтягивание турник спина"
        ),
        ExerciseLocalization(
            canonicalName: "Deadlift",
            russianName: "Становая тяга",
            aliases: "становая тяга спина"
        ),
        ExerciseLocalization(
            canonicalName: "Romanian Deadlift",
            russianName: "Румынская становая тяга",
            aliases: "румынская тяга бицепс бедра"
        ),
        ExerciseLocalization(
            canonicalName: "Front Squat",
            russianName: "Фронтальные приседания",
            aliases: "фронтальный присед штанга"
        ),
        ExerciseLocalization(
            canonicalName: "Bulgarian Split Squat",
            russianName: "Болгарские выпады",
            aliases: "болгарский выпад ноги"
        ),
        ExerciseLocalization(
            canonicalName: "Walking Lunge",
            russianName: "Выпады с ходьбой",
            aliases: "выпад ходьба ноги"
        ),
        ExerciseLocalization(
            canonicalName: "Leg Press",
            russianName: "Жим ногами",
            aliases: "жим ногами квадрицепсы"
        ),
        ExerciseLocalization(
            canonicalName: "Leg Curl",
            russianName: "Сгибание ног",
            aliases: "бицепс бедра сгибание ног"
        ),
        ExerciseLocalization(
            canonicalName: "Leg Extension",
            russianName: "Разгибание ног",
            aliases: "квадрицепсы разгибание ног"
        ),
        ExerciseLocalization(
            canonicalName: "Standing Calf Raise",
            russianName: "Подъём на носки стоя",
            aliases: "икры носки"
        ),
        ExerciseLocalization(
            canonicalName: "Barbell Row",
            russianName: "Тяга штанги в наклоне",
            aliases: "тяга штанга спина"
        ),
        ExerciseLocalization(
            canonicalName: "Dumbbell Row",
            russianName: "Тяга гантели в наклоне",
            aliases: "тяга гантель спина"
        ),
        ExerciseLocalization(
            canonicalName: "Lat Pulldown",
            russianName: "Тяга верхнего блока",
            aliases: "верхний блок широчайшие спина"
        ),
        ExerciseLocalization(
            canonicalName: "Seated Cable Row",
            russianName: "Тяга горизонтального блока",
            aliases: "нижний блок тяга сидя спина"
        ),
        ExerciseLocalization(
            canonicalName: "Dips",
            russianName: "Отжимания на брусьях",
            aliases: "брусья отжимания грудь трицепс"
        ),
        ExerciseLocalization(
            canonicalName: "Push-up",
            russianName: "Отжимания от пола",
            aliases: "отжимания пол грудь трицепс"
        ),
        ExerciseLocalization(
            canonicalName: "Plank",
            russianName: "Планка",
            aliases: "планка пресс кор"
        ),
        ExerciseLocalization(
            canonicalName: "Hanging Leg Raise",
            russianName: "Подъём ног в висе",
            aliases: "подъем ног пресс турник"
        ),
        ExerciseLocalization(
            canonicalName: "Face Pull",
            russianName: "Тяга к лицу",
            aliases: "тяга к лицу задние дельты плечи"
        ),
        ExerciseLocalization(
            canonicalName: "Lateral Raise",
            russianName: "Махи гантелями в стороны",
            aliases: "махи гантели средние дельты плечи"
        ),
        ExerciseLocalization(
            canonicalName: "Dumbbell Bicep Curl",
            russianName: "Сгибание рук с гантелями",
            aliases: "бицепс сгибание рук гантели"
        ),
        ExerciseLocalization(
            canonicalName: "Triceps Pushdown",
            russianName: "Разгибание рук на блоке",
            aliases: "трицепс разгибание рук блок"
        ),
        ExerciseLocalization(
            canonicalName: "Treadmill Run",
            russianName: "Бег на дорожке",
            aliases: "бег дорожка кардио"
        ),
        ExerciseLocalization(
            canonicalName: "Rowing Machine",
            russianName: "Гребной тренажёр",
            aliases: "гребля тренажер кардио"
        ),
        ExerciseLocalization(
            canonicalName: "Dumbbell Bench Press",
            russianName: "Жим гантелей лёжа",
            aliases: "жим гантели лежа грудь"
        ),
        ExerciseLocalization(
            canonicalName: "Incline Dumbbell Press",
            russianName: "Жим гантелей на наклонной скамье",
            aliases: "жим гантели наклонная скамья грудь"
        ),
        ExerciseLocalization(
            canonicalName: "Dumbbell Shoulder Press",
            russianName: "Жим гантелей стоя",
            aliases: "жим гантели плечи дельты"
        ),
        ExerciseLocalization(
            canonicalName: "Machine Chest Press",
            russianName: "Жим в тренажёре на грудь",
            aliases: "жим тренажер грудь"
        ),
        ExerciseLocalization(
            canonicalName: "Cable Fly",
            russianName: "Сведения в кроссовере",
            aliases: "сведения блок кроссовер грудь"
        ),
        ExerciseLocalization(
            canonicalName: "Chin-up",
            russianName: "Подтягивания обратным хватом",
            aliases: "подтягивание обратный хват бицепс спина"
        ),
        ExerciseLocalization(
            canonicalName: "Goblet Squat",
            russianName: "Приседания гоблет",
            aliases: "гоблет присед гантель квадрицепсы"
        ),
        ExerciseLocalization(
            canonicalName: "Barbell Hip Thrust",
            russianName: "Ягодичный мост со штангой",
            aliases: "ягодичный мост штанга ягодицы"
        ),
        ExerciseLocalization(
            canonicalName: "Incline Barbell Bench Press",
            russianName: "Жим штанги лёжа на наклонной скамье",
            aliases: "жим штанга наклонная скамья грудь"
        ),
    ]

    private static let entriesByCanonicalName: [String: ExerciseLocalization] = Dictionary(
        uniqueKeysWithValues: entries.map { ($0.canonicalName, $0) }
    )

    static func localizedName(for canonicalName: String) -> String {
        entriesByCanonicalName[canonicalName]?.russianName ?? canonicalName
    }

    static func localizedName(for exercise: Exercise) -> String {
        localizedName(for: exercise.name)
    }

    static func aliases(for canonicalName: String) -> String {
        entriesByCanonicalName[canonicalName]?.aliases ?? ""
    }

    static func matches(canonicalName: String, query: String) -> Bool {
        let needle = normalize(query)
        guard !needle.isEmpty else {
            return true
        }
        let entry = entriesByCanonicalName[canonicalName]
        let candidates = [
            canonicalName,
            entry?.russianName ?? "",
            entry?.aliases ?? "",
        ]
        return candidates.contains { normalize($0).contains(needle) }
    }

    private static func normalize(_ text: String) -> String {
        text.lowercased().replacingOccurrences(of: "ё", with: "е")
    }
}
