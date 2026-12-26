import UIKit
import XCTest
@testable import WorkoutPlanner

@MainActor
final class ExerciseMediaCatalogTests: XCTestCase {
    func testManifestCoversAllCatalogExercises() throws {
        let catalog = ExerciseMediaCatalog(bundle: .main)
        let manifest = try XCTUnwrap(catalog.manifest)
        let canonicalNames = Set(ExerciseCatalog.entries.map(\.canonicalName))

        XCTAssertEqual(canonicalNames.count, 58)
        XCTAssertEqual(Set(manifest.exercises.keys), canonicalNames)
        XCTAssertEqual(manifest.exercises.count, 58)
        XCTAssertEqual(manifest.source, "RepDB")
        XCTAssertEqual(manifest.sourceURL, "https://repdb.co")
        XCTAssertEqual(
            manifest.attribution,
            "Exercise data by RepDB (repdb.co)"
        )
        XCTAssertEqual(
            manifest.datasetURL,
            "https://github.com/RepDB/exercise-dataset"
        )

        for localization in ExerciseCatalog.entries {
            let record = try XCTUnwrap(
                manifest.exercises[localization.canonicalName],
                localization.canonicalName
            )
            switch localization.canonicalName {
            case "Plank", "Treadmill Run", "Side Plank", "Stationary Bike",
                 "90/90 Hold", "Cat-Cow":
                XCTAssertNotNil(record.main, localization.canonicalName)
                XCTAssertNil(record.start, localization.canonicalName)
                XCTAssertNil(record.peak, localization.canonicalName)
            default:
                XCTAssertNotNil(record.start, localization.canonicalName)
                XCTAssertNotNil(record.peak, localization.canonicalName)
                XCTAssertNil(record.main, localization.canonicalName)
            }
        }
    }

    func testAllManifestImagesExistAndDecodeAsSquareImages() throws {
        let catalog = ExerciseMediaCatalog(bundle: .main)
        let manifest = try XCTUnwrap(catalog.manifest)
        let resourceDirectory = try XCTUnwrap(
            Bundle.main.url(
                forResource: ExerciseMediaCatalog.resourceDirectoryName,
                withExtension: nil
            )
        )
        var referencedFileNames = Set<String>()
        var frameCount = 0

        for localization in ExerciseCatalog.entries {
            let name = localization.canonicalName
            let record = try XCTUnwrap(manifest.exercises[name], name)
            let media = try XCTUnwrap(catalog.media(for: name), name)
            XCTAssertEqual(media.canonicalName, name)
            XCTAssertEqual(media.frames.map(\.phase), expectedPhases(for: name), name)

            for filename in record.filenames {
                referencedFileNames.insert(filename)
                frameCount += 1
                let fileURL = resourceDirectory.appendingPathComponent(filename)
                XCTAssertTrue(
                    FileManager.default.fileExists(atPath: fileURL.path),
                    "Missing file \(filename) for \(name)"
                )
                let image = try XCTUnwrap(
                    UIImage(contentsOfFile: fileURL.path),
                    "Cannot decode \(filename) for \(name)"
                )
                let cgImage = try XCTUnwrap(image.cgImage, filename)
                XCTAssertEqual(cgImage.width, cgImage.height, filename)
                XCTAssertEqual(cgImage.width, 512, filename)
                XCTAssertEqual(cgImage.height, 512, filename)
            }
        }

        XCTAssertEqual(frameCount, 110)
        XCTAssertEqual(referencedFileNames.count, 110)

        let filesInDirectory = try FileManager.default.contentsOfDirectory(
            at: resourceDirectory,
            includingPropertiesForKeys: nil
        )
        let webpFileNames = Set(
            filesInDirectory
                .filter { $0.pathExtension.lowercased() == "webp" }
                .map(\.lastPathComponent)
        )
        XCTAssertEqual(webpFileNames, referencedFileNames)
    }

    func testMissingOrCorruptManifestDoesNotCrash() throws {
        let missingDirectory = try makeTemporaryDirectory()
        let missingCatalog = ExerciseMediaCatalog(resourceDirectory: missingDirectory)
        XCTAssertNil(missingCatalog.manifest)
        XCTAssertNil(missingCatalog.media(for: "Bench Press"))

        let corruptDirectory = try makeTemporaryDirectory()
        try Data("{ not valid json".utf8).write(
            to: corruptDirectory.appendingPathComponent(ExerciseMediaCatalog.manifestFileName)
        )
        let corruptCatalog = ExerciseMediaCatalog(resourceDirectory: corruptDirectory)
        XCTAssertNil(corruptCatalog.manifest)
        XCTAssertNil(corruptCatalog.media(for: "Bench Press"))

        let emptyCatalog = ExerciseMediaCatalog(resourceDirectory: nil)
        XCTAssertNil(emptyCatalog.manifest)
        XCTAssertNil(emptyCatalog.media(for: "Bench Press"))
    }

    func testMissingOrCorruptImageDoesNotCrash() throws {
        let missingFileDirectory = try makeTemporaryDirectory()
        try writeManifest(
            referencing: ("missing-start.webp", "missing-peak.webp"),
            to: missingFileDirectory
        )
        let missingFileCatalog = ExerciseMediaCatalog(resourceDirectory: missingFileDirectory)
        XCTAssertNotNil(missingFileCatalog.manifest)
        XCTAssertNil(missingFileCatalog.media(for: "Bench Press"))

        let corruptFileDirectory = try makeTemporaryDirectory()
        try writeManifest(
            referencing: ("corrupt-start.webp", "corrupt-peak.webp"),
            to: corruptFileDirectory
        )
        try Data("not an image".utf8).write(
            to: corruptFileDirectory.appendingPathComponent("corrupt-start.webp")
        )
        let corruptFileCatalog = ExerciseMediaCatalog(resourceDirectory: corruptFileDirectory)
        XCTAssertNotNil(corruptFileCatalog.manifest)
        XCTAssertNil(corruptFileCatalog.media(for: "Bench Press"))
    }

    func testViewModelFindsMediaForAll58Exercises() async throws {
        let resourceURL = try XCTUnwrap(Bundle.main.resourceURL)
        let dataDirectory = resourceURL.appendingPathComponent("data", isDirectory: true).path
        let client = try WorkoutClient(databasePath: ":memory:", dataDir: dataDirectory)
        let exercises = try await client.listExercises(filter: nil)
        XCTAssertEqual(exercises.count, 58)

        let catalog = ExerciseMediaCatalog(bundle: .main)
        for localization in ExerciseCatalog.entries {
            let name = localization.canonicalName
            let exercise = try XCTUnwrap(exercises.first { $0.name == name }, name)
            let viewModel = ExerciseDetailViewModel(
                exercise: exercise,
                profileId: nil,
                client: client,
                mediaCatalog: catalog
            )
            let media = try XCTUnwrap(viewModel.media, name)
            XCTAssertEqual(media.canonicalName, name)
            XCTAssertEqual(media.frames.map(\.phase), expectedPhases(for: name), name)
            XCTAssertFalse(media.frames.isEmpty)
        }
    }

    func testViewModelHasNoMediaForUnknownExerciseOrUnavailableCatalog() async throws {
        let resourceURL = try XCTUnwrap(Bundle.main.resourceURL)
        let dataDirectory = resourceURL.appendingPathComponent("data", isDirectory: true).path
        let client = try WorkoutClient(databasePath: ":memory:", dataDir: dataDirectory)
        let exercises = try await client.listExercises(filter: nil)
        let bench = try XCTUnwrap(exercises.first { $0.name == "Bench Press" })

        let unknownExercise = makeExercise(name: "Unknown Exercise")
        let unknownViewModel = ExerciseDetailViewModel(
            exercise: unknownExercise,
            profileId: nil,
            client: client
        )
        XCTAssertNil(unknownViewModel.media)

        let unavailableCatalog = ExerciseMediaCatalog(resourceDirectory: nil)
        let unavailableViewModel = ExerciseDetailViewModel(
            exercise: bench,
            profileId: nil,
            client: client,
            mediaCatalog: unavailableCatalog
        )
        XCTAssertNil(unavailableViewModel.media)
        await unavailableViewModel.load()
        XCTAssertNil(unavailableViewModel.media)
        XCTAssertEqual(unavailableViewModel.exercise.name, "Bench Press")
    }

    private func expectedPhases(for canonicalName: String) -> [ExerciseMediaPhase] {
        switch canonicalName {
        case "Plank", "Treadmill Run", "Side Plank", "Stationary Bike",
             "90/90 Hold", "Cat-Cow":
            return [.main]
        default:
            return [.start, .peak]
        }
    }

    private func makeTemporaryDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("ExerciseMediaTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        addTeardownBlock {
            try? FileManager.default.removeItem(at: directory)
        }
        return directory
    }

    private func writeManifest(
        referencing files: (String, String),
        to directory: URL
    ) throws {
        let manifest = """
        {
          "exercises": {
            "Bench Press": {
              "start": "\(files.0)",
              "peak": "\(files.1)"
            }
          }
        }
        """
        try Data(manifest.utf8).write(
            to: directory.appendingPathComponent(ExerciseMediaCatalog.manifestFileName)
        )
    }

    private func makeExercise(name: String) -> Exercise {
        Exercise(
            id: 999_999,
            name: name,
            exerciseDescription: "",
            primaryMuscle: .chestUpper,
            secondaryMuscles: [],
            structure: .compound,
            kind: .resistance,
            measurement: .reps,
            purposeType: .main,
            movementPattern: .pushHorizontal,
            requiredEquipment: .barbell,
            optionalEquipment: [],
            difficulty: 3,
            met: 5.0,
            estimatedSetDurationSec: 60,
            instructions: "",
            videoUrl: "",
            isPowerliftingLift: false,
            hasAxialLoading: false,
            hasSpinalFlexion: false,
            hasOverheadMotion: false,
            hasDeepKneeFlexion: false,
            isUnilateral: false,
            regressionId: nil,
            progressionId: nil,
            selectionPriority: 0
        )
    }
}
