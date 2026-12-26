import Foundation
import Observation

@MainActor
@Observable
final class ExerciseDetailViewModel {
    private let client: WorkoutClientProtocol
    private let mediaCatalog: ExerciseMediaCatalog

    let exerciseId: Int64
    let profileId: Int64?
    private(set) var exercise: Exercise
    private(set) var media: ExerciseMedia?
    private(set) var oneRepMaxKg: Double?
    private(set) var isLoading = false
    var errorMessage: String?

    var hasProfile: Bool {
        profileId != nil
    }

    var oneRepMaxLabel: String {
        guard let oneRepMaxKg else {
            return WorkoutStrings.oneRepMaxNotSet
        }
        return WorkoutFormat.weightKg(oneRepMaxKg)
    }

    init(
        exercise: Exercise,
        profileId: Int64?,
        client: WorkoutClientProtocol,
        mediaCatalog: ExerciseMediaCatalog = .shared
    ) {
        self.exercise = exercise
        exerciseId = exercise.id
        self.profileId = profileId
        self.client = client
        self.mediaCatalog = mediaCatalog
        media = mediaCatalog.media(for: exercise.name)
    }

    func load() async {
        guard !isLoading else {
            return
        }
        isLoading = true
        defer { isLoading = false }
        do {
            guard let loaded = try await client.getExercise(id: exerciseId) else {
                errorMessage = WorkoutStrings.errorExerciseNotFound
                return
            }
            exercise = loaded
            media = mediaCatalog.media(for: loaded.name)
            if let profileId, loaded.supportsOneRepMax {
                let maxes = try await client.listOneRepMaxes(profileId: profileId)
                oneRepMaxKg = maxes.first { $0.exerciseId == exerciseId }?.weightKg
            } else {
                oneRepMaxKg = nil
            }
            errorMessage = nil
        } catch {
            errorMessage = WorkoutError.message(for: error)
        }
    }
}
