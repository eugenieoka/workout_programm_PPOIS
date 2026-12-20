import Foundation
import UIKit

enum ExerciseMediaPhase: String, CaseIterable {
    case start
    case peak
    case main
}

struct ExerciseMediaFrame {
    let phase: ExerciseMediaPhase
    let image: UIImage
}

struct ExerciseMedia {
    let canonicalName: String
    let frames: [ExerciseMediaFrame]
}

struct ExerciseMediaManifest: Decodable {
    let schemaVersion: Int?
    let source: String?
    let sourceURL: String?
    let datasetURL: String?
    let license: String?
    let attribution: String?
    let exercises: [String: ExerciseMediaRecord]
}

struct ExerciseMediaRecord: Decodable {
    let start: String?
    let peak: String?
    let main: String?

    func filename(for phase: ExerciseMediaPhase) -> String? {
        switch phase {
        case .start: return start
        case .peak: return peak
        case .main: return main
        }
    }

    var filenames: [String] {
        ExerciseMediaPhase.allCases.compactMap { filename(for: $0) }
    }
}
