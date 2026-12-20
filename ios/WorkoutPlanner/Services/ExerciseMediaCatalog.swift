import Foundation
import UIKit

final class ExerciseMediaCatalog {
    static let resourceDirectoryName = "ExerciseMedia"
    static let manifestFileName = "manifest.json"
    static let shared = ExerciseMediaCatalog(bundle: .main)

    let manifest: ExerciseMediaManifest?
    private let resourceDirectory: URL?

    convenience init(bundle: Bundle = .main) {
        let directory = bundle.url(forResource: Self.resourceDirectoryName, withExtension: nil)
            ?? bundle.resourceURL?.appendingPathComponent(Self.resourceDirectoryName, isDirectory: true)
        self.init(resourceDirectory: directory)
    }

    init(resourceDirectory: URL?) {
        self.resourceDirectory = resourceDirectory
        manifest = Self.loadManifest(from: resourceDirectory)
    }

    func media(for canonicalName: String) -> ExerciseMedia? {
        guard let record = manifest?.exercises[canonicalName],
              let resourceDirectory else {
            return nil
        }

        var frames: [ExerciseMediaFrame] = []
        for phase in ExerciseMediaPhase.allCases {
            guard let filename = record.filename(for: phase), !filename.isEmpty else {
                continue
            }
            guard let frame = Self.loadFrame(
                filename: filename,
                phase: phase,
                in: resourceDirectory
            ) else {
                return nil
            }
            frames.append(frame)
        }
        guard !frames.isEmpty else {
            return nil
        }
        return ExerciseMedia(canonicalName: canonicalName, frames: frames)
    }

    private static func loadManifest(from resourceDirectory: URL?) -> ExerciseMediaManifest? {
        guard let resourceDirectory else {
            return nil
        }
        let manifestURL = resourceDirectory.appendingPathComponent(manifestFileName)
        guard let data = try? Data(contentsOf: manifestURL) else {
            return nil
        }
        return try? JSONDecoder().decode(ExerciseMediaManifest.self, from: data)
    }

    private static func loadFrame(
        filename: String,
        phase: ExerciseMediaPhase,
        in resourceDirectory: URL
    ) -> ExerciseMediaFrame? {
        let fileURL = resourceDirectory.appendingPathComponent(filename)
        guard FileManager.default.fileExists(atPath: fileURL.path),
              let image = UIImage(contentsOfFile: fileURL.path),
              let cgImage = image.cgImage,
              cgImage.width > 0,
              cgImage.width == cgImage.height else {
            return nil
        }
        return ExerciseMediaFrame(phase: phase, image: image)
    }
}
