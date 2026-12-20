import Foundation
import Observation

@MainActor
@Observable
final class SessionStore {
    private static let selectedProfileKey = "WorkoutPlanner.selectedProfileId"

    private let client: WorkoutClientProtocol
    private let defaults: UserDefaults

    private(set) var profiles: [UserProfile] = []
    private(set) var selectedProfileId: Int64?
    private(set) var isLoading = false
    var errorMessage: String?

    var selectedProfile: UserProfile? {
        guard let selectedProfileId else {
            return nil
        }
        return profiles.first { $0.id == selectedProfileId }
    }

    init(client: WorkoutClientProtocol, defaults: UserDefaults = .standard) {
        self.client = client
        self.defaults = defaults
        if defaults.object(forKey: Self.selectedProfileKey) != nil {
            let storedId = Int64(defaults.integer(forKey: Self.selectedProfileKey))
            if storedId > 0 {
                selectedProfileId = storedId
            }
        }
    }

    func loadProfiles() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let loaded = try await client.listProfiles()
            profiles = loaded
            if let selectedProfileId,
               !loaded.contains(where: { $0.id == selectedProfileId }) {
                selectProfile(nil)
            }
            errorMessage = nil
        } catch {
            errorMessage = WorkoutError.message(for: error)
        }
    }

    func selectProfile(_ id: Int64?) {
        selectedProfileId = id
        if let id {
            defaults.set(id, forKey: Self.selectedProfileKey)
        } else {
            defaults.removeObject(forKey: Self.selectedProfileKey)
        }
    }

    func profileDidChange(_ profile: UserProfile) {
        if let index = profiles.firstIndex(where: { $0.id == profile.id }) {
            profiles[index] = profile
        } else {
            profiles.append(profile)
            profiles.sort { $0.id < $1.id }
        }
        if selectedProfileId == nil {
            selectProfile(profile.id)
        }
    }

    func profileDidDelete(id: Int64) {
        profiles.removeAll { $0.id == id }
        if selectedProfileId == id {
            selectProfile(nil)
        }
    }
}
