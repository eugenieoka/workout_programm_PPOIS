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
}
