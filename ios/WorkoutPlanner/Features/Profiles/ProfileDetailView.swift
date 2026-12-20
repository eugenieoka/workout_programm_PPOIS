import SwiftUI

struct ProfileDetailView: View {
    @Environment(\.dismiss) private var dismiss
    private let client: WorkoutClientProtocol
    private let session: SessionStore
    @State private var viewModel: ProfileDetailViewModel
    @State private var isEditing = false
    @State private var isConfirmingDelete = false

    init(profileId: Int64, client: WorkoutClientProtocol, session: SessionStore) {
        self.client = client
        self.session = session
        _viewModel = State(
            initialValue: ProfileDetailViewModel(
                profileId: profileId,
                client: client,
                session: session
            )
        )
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        Group {
            if let profile = viewModel.profile {
                profileForm(profile)
            } else {
                ContentUnavailableView(
                    WorkoutStrings.errorProfileNotFound,
                    systemImage: "person.crop.circle.badge.questionmark"
                )
            }
        }
        .navigationTitle(viewModel.profile?.name ?? WorkoutStrings.tabProfiles)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.refresh() }
        .confirmationDialog(
            WorkoutStrings.deleteProfileTitle,
            isPresented: $isConfirmingDelete,
            titleVisibility: .visible
        ) {
            Button(WorkoutStrings.delete, role: .destructive) {
                Task {
                    if await viewModel.delete() {
                        dismiss()
                    }
                }
            }
            Button(WorkoutStrings.cancel, role: .cancel) {}
        } message: {
            Text(WorkoutStrings.deleteProfileMessage)
        }
        .navigationDestination(isPresented: $isEditing) {
            ProfileEditorView(profile: viewModel.profile, client: client, session: session)
        }
        .errorAlert($viewModel.errorMessage)
    }

    private func profileForm(_ profile: UserProfile) -> some View {
        Form {
            mainSection(profile)
            bodySection(profile)
            trainingSection(profile)
            equipmentSection(profile)
            healthSection(profile)
            if !profile.customNotes.isEmpty {
                notesSection(profile)
            }
            actionsSection(profile)
        }
        .refreshable { await viewModel.refresh() }
    }

    private func mainSection(_ profile: UserProfile) -> some View {
        Section(WorkoutStrings.mainSectionTitle) {
            InfoRow(
                label: WorkoutStrings.ageField,
                value: WorkoutStrings.ageLabel(profile.ageYears)
            )
            InfoRow(
                label: WorkoutStrings.genderField,
                value: WorkoutStrings.genderLabel(profile.gender)
            )
            InfoRow(
                label: WorkoutStrings.levelField,
                value: WorkoutStrings.levelLabel(profile.level)
            )
            InfoRow(
                label: WorkoutStrings.goalField,
                value: WorkoutStrings.goalLabel(profile.goal)
            )
            InfoRow(
                label: WorkoutStrings.frequencyField,
                value: WorkoutStrings.frequencyLabel(profile.frequency)
            )
        }
    }

    private func bodySection(_ profile: UserProfile) -> some View {
        Section(WorkoutStrings.bodySectionTitle) {
            InfoRow(
                label: WorkoutStrings.heightField,
                value: WorkoutFormat.heightCm(profile.heightCm)
            )
            InfoRow(
                label: WorkoutStrings.weightField,
                value: WorkoutFormat.weightKg(profile.weightKg)
            )
            InfoRow(
                label: WorkoutStrings.bodyFatField,
                value: bodyFatValue(profile)
            )
            InfoRow(label: WorkoutStrings.bmiLabel, value: WorkoutFormat.number(profile.bmi))
            InfoRow(label: WorkoutStrings.bmrLabel, value: WorkoutFormat.kcal(profile.bmrKcal))
            InfoRow(label: WorkoutStrings.tdeeLabel, value: WorkoutFormat.kcal(profile.tdeeKcal))
            InfoRow(label: WorkoutStrings.ffmiLabel, value: WorkoutFormat.number(profile.ffmi))
            InfoRow(
                label: WorkoutStrings.targetCaloriesLabel,
                value: WorkoutFormat.kcal(profile.targetCalories)
            )
        }
    }

    private func trainingSection(_ profile: UserProfile) -> some View {
        Section(WorkoutStrings.trainingSectionTitle) {
            InfoRow(
                label: WorkoutStrings.trainingAgeField,
                value: WorkoutFormat.months(profile.trainingAgeMonths)
            )
            InfoRow(
                label: WorkoutStrings.sessionLimitLabel,
                value: sessionLimitValue(profile)
            )
        }
    }

    private func equipmentSection(_ profile: UserProfile) -> some View {
        Section(WorkoutStrings.equipmentSectionTitle) {
            Text(WorkoutStrings.equipmentListLabel(profile.availableEquipment))
        }
    }

    private func healthSection(_ profile: UserProfile) -> some View {
        Section(WorkoutStrings.healthSectionTitle) {
            Text(WorkoutStrings.profileHealthLabel(for: profile))
        }
    }

    private func notesSection(_ profile: UserProfile) -> some View {
        Section(WorkoutStrings.additionalSectionTitle) {
            Text(profile.customNotes)
        }
    }

    private func actionsSection(_ profile: UserProfile) -> some View {
        Section(WorkoutStrings.actionsSectionTitle) {
            NavigationLink {
                OneRepMaxListView(profile: profile, client: client)
            } label: {
                Label(WorkoutStrings.oneRepMaxManagement, systemImage: "dumbbell")
            }
            Button {
                isEditing = true
            } label: {
                Label(WorkoutStrings.editProfileTitle, systemImage: "pencil")
            }
            selectionRow(profile)
            Button(role: .destructive) {
                isConfirmingDelete = true
            } label: {
                Label(WorkoutStrings.deleteProfile, systemImage: "trash")
            }
        }
    }

    @ViewBuilder
    private func selectionRow(_ profile: UserProfile) -> some View {
        if viewModel.selectedProfileId == profile.id {
            Label(WorkoutStrings.currentProfile, systemImage: "checkmark.circle.fill")
                .foregroundStyle(.tint)
        } else {
            Button {
                viewModel.selectCurrent()
            } label: {
                Label(WorkoutStrings.selectProfile, systemImage: "checkmark.circle")
            }
        }
    }

    private func bodyFatValue(_ profile: UserProfile) -> String {
        if profile.hasKnownBodyFat {
            return WorkoutFormat.percent(profile.bodyFatPct)
        }
        return WorkoutStrings.bodyFatUnknown
    }

    private func sessionLimitValue(_ profile: UserProfile) -> String {
        guard let minutes = profile.maxSessionMinutes else {
            return WorkoutStrings.maxSessionNotSet
        }
        return WorkoutFormat.minutes(minutes)
    }
}
