import Foundation

enum Gender: Int, CaseIterable, Identifiable, Hashable {
    case male = 0
    case female = 1
    case other = 2

    var id: Int { rawValue }
}

enum ExperienceLevel: Int, CaseIterable, Identifiable, Hashable {
    case novice = 0
    case intermediate = 1
    case advanced = 2

    var id: Int { rawValue }
}

enum TrainingGoal: Int, CaseIterable, Identifiable, Hashable {
    case strength = 0
    case hypertrophy = 1
    case weightLoss = 2
    case maintenance = 3

    var id: Int { rawValue }
}

enum TrainingFrequency: Int, CaseIterable, Identifiable, Hashable {
    case days2 = 2
    case days3 = 3
    case days4 = 4
    case days5 = 5
    case days6 = 6

    var id: Int { rawValue }
    var days: Int { rawValue }
}

enum SpecializationFocus: Int, CaseIterable, Identifiable, Hashable {
    case none = 0
    case chest = 1
    case back = 2
    case legs = 3
    case shoulders = 4
    case arms = 5
    case core = 6

    var id: Int { rawValue }
}

enum MuscleGroup: Int, CaseIterable, Identifiable, Hashable {
    case chestUpper = 0
    case chestLower = 1
    case backLats = 2
    case backTraps = 3
    case backRhomboids = 4
    case legsQuads = 5
    case legsGlutes = 6
    case legsHamstrings = 7
    case legsCalves = 8
    case shouldersFront = 9
    case shouldersSide = 10
    case shouldersRear = 11
    case armsBiceps = 12
    case armsTriceps = 13
    case armsForearms = 14
    case coreAbs = 15
    case coreObliques = 16
    case coreLowerBack = 17

    var id: Int { rawValue }
}

struct Equipment: OptionSet, Hashable {
    let rawValue: UInt

    static let barbell = Equipment(rawValue: 1 << 0)
    static let dumbbells = Equipment(rawValue: 1 << 1)
    static let powerRack = Equipment(rawValue: 1 << 2)
    static let cableMachine = Equipment(rawValue: 1 << 3)
    static let machines = Equipment(rawValue: 1 << 4)
    static let pullUpBar = Equipment(rawValue: 1 << 5)
    static let dipStation = Equipment(rawValue: 1 << 6)
    static let bands = Equipment(rawValue: 1 << 7)
    static let kettlebells = Equipment(rawValue: 1 << 8)
    static let cardioMachines = Equipment(rawValue: 1 << 9)
    static let bench = Equipment(rawValue: 1 << 10)

    static let all = Equipment(rawValue: 0x7FF)

    static let allCases: [Equipment] = [
        .barbell, .dumbbells, .powerRack, .cableMachine, .machines,
        .pullUpBar, .dipStation, .bands, .kettlebells, .cardioMachines, .bench,
    ]
}

struct HealthConstraint: OptionSet, Hashable {
    let rawValue: UInt

    static let lowerBackPain = HealthConstraint(rawValue: 1 << 1)
    static let kneePain = HealthConstraint(rawValue: 1 << 2)
    static let shoulderImpingement = HealthConstraint(rawValue: 1 << 3)
    static let elbowTendinopathy = HealthConstraint(rawValue: 1 << 4)
    static let wristPain = HealthConstraint(rawValue: 1 << 5)
    static let hipImpingement = HealthConstraint(rawValue: 1 << 6)
    static let cardiovascularIssue = HealthConstraint(rawValue: 1 << 7)
    static let hernia = HealthConstraint(rawValue: 1 << 8)
    static let custom = HealthConstraint(rawValue: 1 << 9)

    static let all: [HealthConstraint] = [
        .lowerBackPain, .kneePain, .shoulderImpingement, .elbowTendinopathy,
        .wristPain, .hipImpingement, .cardiovascularIssue, .hernia, .custom,
    ]
}

enum ExerciseStructure: Int, CaseIterable, Identifiable, Hashable {
    case compound = 0
    case isolation = 1

    var id: Int { rawValue }
}

enum ExerciseKind: Int, CaseIterable, Identifiable, Hashable {
    case resistance = 0
    case olympic = 1
    case cardio = 2
    case mobility = 3

    var id: Int { rawValue }
}

enum ExerciseMeasurement: Int, CaseIterable, Identifiable, Hashable {
    case reps = 0
    case duration = 1

    var id: Int { rawValue }
}

enum PurposeType: Int, CaseIterable, Identifiable, Hashable {
    case main = 0
    case accessory = 1
    case corrective = 2
    case conditioning = 3
    case warmup = 4

    var id: Int { rawValue }
}

enum MovementPattern: Int, CaseIterable, Identifiable, Hashable {
    case squat = 0
    case hinge = 1
    case lunge = 2
    case pushHorizontal = 3
    case pushVertical = 4
    case pullHorizontal = 5
    case pullVertical = 6
    case carry = 7
    case rotation = 8
    case other = 9

    var id: Int { rawValue }
}
