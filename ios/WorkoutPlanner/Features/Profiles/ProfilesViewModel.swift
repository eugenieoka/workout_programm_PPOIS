import Foundation
import Observation

@MainActor
@Observable
final class ProfilesViewModel {
    private let client: WorkoutClientProtocol
    private let session: SessionStore

    var errorMessage: String?
    private(set) var isDeleting = false

    var profiles: [UserProfile] {
        session.profiles
    }

    var selectedProfileId: Int64? {
        session.selectedProfileId
    }

    init(client: WorkoutClientProtocol, session: SessionStore) {
        self.client = client
        self.session = session
    }

    func loadIfNeeded() async {
        if session.profiles.isEmpty {
            await loadProfiles()
        }
    }

    func loadProfiles() async {
        await session.loadProfiles()
        errorMessage = session.errorMessage
    }

    func select(_ profile: UserProfile) {
        session.selectProfile(profile.id)
    }

    func delete(_ profile: UserProfile) async -> Bool {
        guard !isDeleting else {
            return false
        }
        isDeleting = true
        defer { isDeleting = false }
        do {
            let deleted = try await client.deleteProfile(id: profile.id)
            if deleted {
                session.profileDidDelete(id: profile.id)
            } else {
                await session.loadProfiles()
            }
            errorMessage = nil
            return deleted
        } catch {
            errorMessage = WorkoutError.message(for: error)
            return false
        }
    }
}
