import Foundation
import Observation

enum AppPaths {
    static func live(
        bundle: Bundle = .main,
        fileManager: FileManager = .default
    ) throws -> (databasePath: String, dataDir: String) {
        guard let resourceURL = bundle.resourceURL else {
            throw WorkoutError.database
        }
        let dataURL = resourceURL.appendingPathComponent("data", isDirectory: true)
        guard fileManager.fileExists(
            atPath: dataURL.appendingPathComponent("schema.sql").path
        ) else {
            throw WorkoutError.database
        }
        let supportURL = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let databaseURL = supportURL
            .appendingPathComponent("Workout", isDirectory: true)
            .appendingPathComponent("workout.db")
        return (databaseURL.path, dataURL.path)
    }
}

@MainActor
@Observable
final class AppContainer {
    let client: WorkoutClientProtocol?
    let session: SessionStore?
    let startupErrorMessage: String?

    private init(client: WorkoutClientProtocol, session: SessionStore) {
        self.client = client
        self.session = session
        startupErrorMessage = nil
    }

    private init(startupErrorMessage: String) {
        client = nil
        session = nil
        self.startupErrorMessage = startupErrorMessage
    }

    static func live() -> AppContainer {
        do {
            let paths = try AppPaths.live()
            let client = try WorkoutClient(
                databasePath: paths.databasePath,
                dataDir: paths.dataDir
            )
            return AppContainer(client: client, session: SessionStore(client: client))
        } catch {
            return AppContainer(startupErrorMessage: WorkoutError.message(for: error))
        }
    }

    static func make(
        client: WorkoutClientProtocol,
        defaults: UserDefaults = .standard
    ) -> AppContainer {
        AppContainer(client: client, session: SessionStore(client: client, defaults: defaults))
    }
}
