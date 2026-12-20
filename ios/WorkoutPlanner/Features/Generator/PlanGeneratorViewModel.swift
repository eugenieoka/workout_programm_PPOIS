import Foundation
import Observation

@MainActor
@Observable
final class PlanGeneratorViewModel {
    private let client: WorkoutClientProtocol
    private let session: SessionStore

    var focus: SpecializationFocus = .none {
        didSet {
            guard focus != oldValue else {
                return
            }
            clearGeneratedPlan()
            errorMessage = nil
        }
    }

    private(set) var generatedPlan: GeneratedPlan?
    private(set) var generatedProfileId: Int64?
    private(set) var savedPlanId: Int64?
    private(set) var isGenerating = false
    private(set) var isSaving = false
    private(set) var hasPrepared = false
    var planName = ""
    var makeActive = false
    var errorMessage: String?
    var successMessage: String?

    var selectedProfileId: Int64? {
        get { session.selectedProfileId }
        set { selectProfile(newValue) }
    }

    var canGenerate: Bool {
        selectedProfileId != nil && !isGenerating && !isSaving
    }

    var canSave: Bool {
        generatedPlan != nil && !isGenerating && !isSaving
    }

    init(client: WorkoutClientProtocol, session: SessionStore) {
        self.client = client
        self.session = session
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
        if generatedProfileId != nil, generatedProfileId != selectedProfileId {
            clearGeneratedPlan()
        }
        hasPrepared = true
    }

    func selectProfile(_ id: Int64?) {
        guard session.selectedProfileId != id else {
            return
        }
        session.selectProfile(id)
        clearGeneratedPlan()
        errorMessage = nil
    }

    func generate() async {
        guard !isGenerating, !isSaving else {
            return
        }
        guard let profileId = selectedProfileId,
              session.profiles.contains(where: { $0.id == profileId }) else {
            errorMessage = WorkoutStrings.errorNoSelectedProfile
            return
        }

        let requestedFocus = focus
        isGenerating = true
        successMessage = nil
        savedPlanId = nil
        defer { isGenerating = false }
        do {
            let plan = try await client.generatePlan(
                profileId: profileId,
                focus: requestedFocus
            )
            guard selectedProfileId == profileId, focus == requestedFocus else {
                return
            }
            if plan.isEmpty {
                clearGeneratedPlan()
                errorMessage = WorkoutStrings.errorEmptyPlan
            } else {
                generatedPlan = plan
                generatedProfileId = profileId
                errorMessage = nil
            }
        } catch {
            clearGeneratedPlan()
            errorMessage = WorkoutError.message(for: error)
        }
    }

    func save() async -> Bool {
        guard !isSaving, !isGenerating else {
            return false
        }
        guard let plan = generatedPlan, !plan.isEmpty else {
            errorMessage = WorkoutStrings.errorEmptyPlan
            return false
        }
        guard let profileId = generatedProfileId else {
            errorMessage = WorkoutStrings.errorNoSelectedProfile
            return false
        }
        let trimmedName = planName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            errorMessage = WorkoutStrings.validationPlanName
            return false
        }

        isSaving = true
        errorMessage = nil
        successMessage = nil
        defer { isSaving = false }
        do {
            let id = try await client.saveGeneratedPlan(
                plan,
                profileId: profileId,
                name: trimmedName,
                isActive: makeActive,
                notes: WorkoutStrings.specializationNote(for: plan.focus)
            )
            savedPlanId = id
            planName = trimmedName
            successMessage = WorkoutStrings.planSavedMessage
            errorMessage = nil
            return true
        } catch {
            errorMessage = WorkoutError.message(for: error)
            return false
        }
    }

    private func clearGeneratedPlan() {
        generatedPlan = nil
        generatedProfileId = nil
        savedPlanId = nil
        successMessage = nil
    }
}
