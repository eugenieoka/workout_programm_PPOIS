import Foundation

enum DayLocalization {
    private struct DayEntry {
        let canonical: String
        let russian: String
    }

    private enum DayFocus {
        case fullBody
        case upper
        case lower
        case push
        case pull
        case legs
        case general
    }

    private static let days: [DayEntry] = [
        DayEntry(canonical: "Full Body", russian: "Всё тело"),
        DayEntry(canonical: "Upper", russian: "Верх тела"),
        DayEntry(canonical: "Lower", russian: "Низ тела"),
        DayEntry(canonical: "Push", russian: "Жим"),
        DayEntry(canonical: "Pull", russian: "Тяга"),
        DayEntry(canonical: "Legs", russian: "Ноги"),
    ]

    static let warmupTitle = "Разминка (рекомендация)"
    static let cooldownTitle = "Заминка (рекомендация)"

    static func localizedName(_ canonicalName: String) -> String {
        for day in days {
            if canonicalName == day.canonical {
                return day.russian
            }
            let prefix = day.canonical + " "
            if canonicalName.hasPrefix(prefix) {
                let suffix = String(canonicalName.dropFirst(prefix.count))
                return day.russian + " " + localizedSuffix(suffix)
            }
        }
        return canonicalName
    }

    static func warmupItems(for canonicalDayName: String) -> [String] {
        let focus = dayFocus(for: canonicalDayName)
        return [
            "5–10 минут лёгкого кардио.",
            "Динамическая мобилизация: \(mobilityAreas(for: focus)).",
            "1–2 подхода первого упражнения с лёгкой нагрузкой.",
        ]
    }

    static func cooldownItems(for canonicalDayName: String) -> [String] {
        let focus = dayFocus(for: canonicalDayName)
        return [
            "5–10 минут лёгкого кардио.",
            "Статическая растяжка: \(stretchAreas(for: focus)).",
        ]
    }

    static func mobilityAreas(for canonicalDayName: String) -> String {
        mobilityAreas(for: dayFocus(for: canonicalDayName))
    }

    static func stretchAreas(for canonicalDayName: String) -> String {
        stretchAreas(for: dayFocus(for: canonicalDayName))
    }

    private static func localizedSuffix(_ suffix: String) -> String {
        String(suffix.map { character in
            switch character {
            case "A": return "А"
            case "B": return "Б"
            case "C": return "В"
            default: return character
            }
        })
    }

    private static func dayFocus(for canonicalDayName: String) -> DayFocus {
        if hasDayPrefix(canonicalDayName, "Full Body") {
            return .fullBody
        }
        if hasDayPrefix(canonicalDayName, "Upper") {
            return .upper
        }
        if hasDayPrefix(canonicalDayName, "Lower") {
            return .lower
        }
        if hasDayPrefix(canonicalDayName, "Push") {
            return .push
        }
        if hasDayPrefix(canonicalDayName, "Pull") {
            return .pull
        }
        if hasDayPrefix(canonicalDayName, "Legs") {
            return .legs
        }
        return .general
    }

    private static func hasDayPrefix(_ name: String, _ prefix: String) -> Bool {
        name == prefix || name.hasPrefix(prefix + " ")
    }

    private static func mobilityAreas(for focus: DayFocus) -> String {
        switch focus {
        case .fullBody: return "плечи, грудь, спина, бёдра и голеностопы"
        case .upper: return "плечи, грудь, спина и локти"
        case .lower: return "бёдра, колени и голеностопы"
        case .push: return "плечи, грудь, локти и запястья"
        case .pull: return "плечи, спина, локти и запястья"
        case .legs: return "бёдра, колени и голеностопы"
        case .general: return "плечи, спина, бёдра и голеностопы"
        }
    }

    private static func stretchAreas(for focus: DayFocus) -> String {
        switch focus {
        case .fullBody: return "грудь, спина, плечи, бёдра и икры"
        case .upper: return "грудь, спина, плечи и руки"
        case .lower: return "бёдра, икры и поясница"
        case .push: return "грудь, плечи и трицепсы"
        case .pull: return "спина, широчайшие, бицепсы и предплечья"
        case .legs: return "бёдра, икры и поясница"
        case .general: return "основные группы мышц"
        }
    }
}
