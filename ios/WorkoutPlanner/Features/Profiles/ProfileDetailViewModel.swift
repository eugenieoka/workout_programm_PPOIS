import Foundation
import Observation

@MainActor
@Observable
final class ProfileDetailViewModel {
    private let client: WorkoutClientProtocol
    private let session: SessionStore
    let profileId: Int64

    private(set) var isDeleting = false
    var errorMessage: String?

    var profile: UserProfile? {
        session.profiles.first { $0.id == profileId }
    }

    var selectedProfileId: Int64? {
        session.selectedProfileId
    }

    init(profileId: Int64, client: WorkoutClientProtocol, session: SessionStore) {
        self.profileId = profileId
        self.client = client
        self.session = session
    }

    func refresh() async {
        do {
            if let loaded = try await client.getProfile(id: profileId) {
                session.profileDidChange(loaded)
            } else {
                session.profileDidDelete(id: profileId)
            }
            errorMessage = nil
        } catch {
            errorMessage = WorkoutError.message(for: error)
        }
    }

    func selectCurrent() {
        session.selectProfile(profileId)
    }

    func delete() async -> Bool {
        guard !isDeleting else {
            return false
        }
        isDeleting = true
        defer { isDeleting = false }
        do {
            let deleted = try await client.deleteProfile(id: profileId)
            if deleted {
                session.profileDidDelete(id: profileId)
                errorMessage = nil
            } else {
                errorMessage = WorkoutStrings.errorProfileNotFound
            }
            return deleted
        } catch {
            errorMessage = WorkoutError.message(for: error)
            return false
        }
    }
}
