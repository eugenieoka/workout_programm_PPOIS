import Foundation
import Observation

@MainActor
@Observable
final class PlansViewModel {
    private let client: WorkoutClientProtocol
    private let session: SessionStore

    private(set) var plans: [PlanInfo] = []
    private(set) var isLoading = false
    private(set) var hasPrepared = false
    var errorMessage: String?

    var selectedProfileId: Int64? {
        get { session.selectedProfileId }
        set { selectProfile(newValue) }
    }

    var selectedProfileName: String? {
        guard let selectedProfileId else {
            return nil
        }
        return session.profiles.first { $0.id == selectedProfileId }?.name
    }

    var hasWorkingWeight: Bool {
        plans.contains { $0.hasWorkingWeight }
    }

    init(client: WorkoutClientProtocol, session: SessionStore) {
        self.client = client
        self.session = session
    }

    func selectProfile(_ id: Int64?) {
        guard session.selectedProfileId != id else {
            return
        }
        session.selectProfile(id)
        plans = []
        errorMessage = nil
    }

    func prepare() async {
        if session.profiles.isEmpty {
            await session.loadProfiles()
            if let sessionError = session.errorMessage {
                errorMessage = sessionError
                hasPrepared = true
                return
            }
        }
        let hasValidSelection = session.profiles.contains {
            $0.id == session.selectedProfileId
        }
        if !hasValidSelection {
            session.selectProfile(session.profiles.first?.id)
        }
        await load()
        hasPrepared = true
    }

    func load() async {
        guard let profileId = selectedProfileId else {
            plans = []
            isLoading = false
            errorMessage = nil
            return
        }
        isLoading = true
        do {
            let loaded = try await client.listPlans(profileId: profileId)
            if selectedProfileId == profileId {
                plans = loaded
                errorMessage = nil
            }
        } catch {
            if selectedProfileId == profileId {
                errorMessage = WorkoutError.message(for: error)
            }
        }
        if selectedProfileId == profileId {
            isLoading = false
        }
    }
}
