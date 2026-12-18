import Foundation
import Observation

@MainActor
@Observable
final class OneRepMaxViewModel {
    private let client: WorkoutClientProtocol

    let profileId: Int64
    private(set) var maxes: [OneRepMax] = []
    private(set) var exercises: [Exercise] = []
    private(set) var isLoading = false
    var errorMessage: String?

    var usedExerciseIds: Set<Int64> {
        Set(maxes.map(\.exerciseId))
    }

    init(profileId: Int64, client: WorkoutClientProtocol) {
        self.profileId = profileId
        self.client = client
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            exercises = try await client.listExercises(filter: nil)
            maxes = try await client.listOneRepMaxes(profileId: profileId)
            errorMessage = nil
        } catch {
            errorMessage = WorkoutError.message(for: error)
        }
    }

    func remove(exerciseId: Int64) async {
        do {
            try await client.removeOneRepMax(profileId: profileId, exerciseId: exerciseId)
            maxes.removeAll { $0.exerciseId == exerciseId }
            errorMessage = nil
        } catch {
            errorMessage = WorkoutError.message(for: error)
        }
    }
}
