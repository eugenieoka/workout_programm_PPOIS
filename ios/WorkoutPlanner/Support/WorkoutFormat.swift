import Foundation

enum WorkoutFormat {
    static func number(_ value: Double, fractionDigits: ClosedRange<Int> = 0...1) -> String {
        value.formatted(.number.precision(.fractionLength(fractionDigits)))
    }

    static func weightKg(_ value: Double) -> String {
        "\(number(value)) кг"
    }

    static func heightCm(_ value: Double) -> String {
        "\(number(value)) см"
    }

    static func percent(_ value: Double) -> String {
        "\(number(value))%"
    }

    static func kcal(_ value: Double) -> String {
        "\(number(value, fractionDigits: 0...0)) ккал"
    }

    static func months(_ value: Int) -> String {
        "\(value) мес"
    }

    static func minutes(_ value: Int) -> String {
        "\(value) мин"
    }

    static func seconds(_ value: Int) -> String {
        "\(value) сек"
    }

    static func difficulty(_ value: Int) -> String {
        "\(value)/5"
    }

    static func prescription(sets: Int, reps: Int, restSec: Int) -> String {
        "\(sets) × \(reps) · отдых \(seconds(restSec))"
    }

    static func prescription(sets: Int, durationSec: Int, restSec: Int) -> String {
        "\(sets) × \(seconds(durationSec)) · отдых \(seconds(restSec))"
    }

    static func approximateWeight(_ valueKg: Double) -> String {
        "вес ≈ \(weightKg(valueKg))"
    }

    static func daysPerWeek(_ days: Int) -> String {
        let mod100 = days % 100
        let mod10 = days % 10
        if (11...14).contains(mod100) {
            return "\(days) дней в неделю"
        }
        switch mod10 {
        case 1: return "\(days) день в неделю"
        case 2...4: return "\(days) дня в неделю"
        default: return "\(days) дней в неделю"
        }
    }
}
