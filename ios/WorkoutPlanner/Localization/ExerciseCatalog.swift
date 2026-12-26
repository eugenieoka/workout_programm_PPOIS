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
        ExerciseLocalization(
            canonicalName: "Decline Bench Press",
            russianName: "Жим штанги лёжа на скамье с отрицательным наклоном",
            aliases: "жим лежа обратный наклон грудь"
        ),
        ExerciseLocalization(
            canonicalName: "Chest-Supported Dumbbell Row",
            russianName: "Тяга гантелей лёжа на скамье с опорой",
            aliases: "тяга гантели скамья опора спина"
        ),
        ExerciseLocalization(
            canonicalName: "Straight-Arm Pulldown",
            russianName: "Пуловер на верхнем блоке",
            aliases: "пуловер тяга прямыми руками блок широчайшие спина"
        ),
        ExerciseLocalization(
            canonicalName: "Inverted Row",
            russianName: "Австралийские подтягивания",
            aliases: "горизонтальные подтягивания инвертированная тяга спина"
        ),
        ExerciseLocalization(
            canonicalName: "Arnold Press",
            russianName: "Жим Арнольда",
            aliases: "жим арнольда гантели плечи дельты"
        ),
        ExerciseLocalization(
            canonicalName: "Rear Delt Fly",
            russianName: "Разведение гантелей в наклоне на задние дельты",
            aliases: "разведение задние дельты махи плечи"
        ),
        ExerciseLocalization(
            canonicalName: "Dumbbell Hammer Curl",
            russianName: "Молотковые сгибания рук с гантелями",
            aliases: "молоток молотковые бицепс гантели сгибание рук"
        ),
        ExerciseLocalization(
            canonicalName: "Barbell Preacher Curl",
            russianName: "Сгибание рук со штангой на скамье Скотта",
            aliases: "скамья скотта бицепс штанга сгибание рук"
        ),
        ExerciseLocalization(
            canonicalName: "Close-Grip Bench Press",
            russianName: "Жим лёжа узким хватом",
            aliases: "жим лежа узкий хват трицепс грудь"
        ),
        ExerciseLocalization(
            canonicalName: "Skull Crusher",
            russianName: "Французский жим лёжа",
            aliases: "французский жим трицепс штанга"
        ),
        ExerciseLocalization(
            canonicalName: "Bilateral Dumbbell Wrist Curl",
            russianName: "Сгибание запястий с гантелями",
            aliases: "кисти запястья предплечья сгибание гантели"
        ),
        ExerciseLocalization(
            canonicalName: "Hack Squat",
            russianName: "Гакк-приседания",
            aliases: "гакк присед тренажер квадрицепсы"
        ),
        ExerciseLocalization(
            canonicalName: "Sumo Deadlift",
            russianName: "Становая тяга сумо",
            aliases: "сумо становая тяга штанга ягодицы"
        ),
        ExerciseLocalization(
            canonicalName: "Seated Leg Curl",
            russianName: "Сгибание ног сидя",
            aliases: "бицепс бедра сгибание ног тренажер сидя"
        ),
        ExerciseLocalization(
            canonicalName: "Seated Calf Raise",
            russianName: "Подъём на носки сидя",
            aliases: "икры носки сидя тренажер"
        ),
        ExerciseLocalization(
            canonicalName: "Step Ups",
            russianName: "Зашагивания на платформу",
            aliases: "зашагивания платформа ноги"
        ),
        ExerciseLocalization(
            canonicalName: "Side Plank",
            russianName: "Боковая планка",
            aliases: "планка боковая пресс кор косые"
        ),
        ExerciseLocalization(
            canonicalName: "Machine Back Extension",
            russianName: "Разгибание спины в тренажёре",
            aliases: "разгибание спины тренажер поясница"
        ),
        ExerciseLocalization(
            canonicalName: "Stationary Bike",
            russianName: "Велотренажёр",
            aliases: "велотренажер кардио ноги"
        ),
        ExerciseLocalization(
            canonicalName: "90/90 Hold",
            russianName: "Удержание 90/90",
            aliases: "90/90 удержание мобильность бедра ягодицы"
        ),
        ExerciseLocalization(
            canonicalName: "Cat-Cow",
            russianName: "Кошка-корова",
            aliases: "кошка корова мобильность спина разминка"
        ),
        ExerciseLocalization(
            canonicalName: "World's Greatest Stretch",
            russianName: "Лучшая растяжка",
            aliases: "растяжка мобильность разминка выпад скручивание"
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
