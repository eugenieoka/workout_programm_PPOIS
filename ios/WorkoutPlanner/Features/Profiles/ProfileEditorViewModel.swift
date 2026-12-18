import Foundation
import Observation

@MainActor
@Observable
final class ProfileEditorViewModel {
    private let client: WorkoutClientProtocol
    private let session: SessionStore

    private(set) var profileId: Int64?
    var form: ProfileFormData
    private(set) var isSaving = false
    var errorMessage: String?

    var isEditing: Bool {
        profileId != nil
    }

    init(profile: UserProfile?, client: WorkoutClientProtocol, session: SessionStore) {
        self.client = client
        self.session = session
        profileId = profile?.id
        form = profile.map(ProfileFormData.init(profile:)) ?? ProfileFormData()
    }

    func save() async -> Bool {
        guard !isSaving else {
            return false
        }
        isSaving = true
        defer { isSaving = false }
        do {
            let id = try await client.saveProfile(form)
            profileId = id
            if let profile = try await client.getProfile(id: id) {
                session.profileDidChange(profile)
                form = ProfileFormData(profile: profile)
            }
            errorMessage = nil
            return true
        } catch {
            errorMessage = WorkoutError.message(for: error)
            return false
        }
    }
}
