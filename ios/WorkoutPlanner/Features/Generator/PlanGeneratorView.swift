import SwiftUI

struct PlanGeneratorView: View {
    private let client: WorkoutClientProtocol
    private let session: SessionStore
    @State private var viewModel: PlanGeneratorViewModel

    init(client: WorkoutClientProtocol, session: SessionStore) {
        self.client = client
        self.session = session
        _viewModel = State(
            initialValue: PlanGeneratorViewModel(client: client, session: session)
        )
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        Group {
            if session.profiles.isEmpty {
                if session.isLoading || !viewModel.hasPrepared {
                    ProgressView()
                } else {
                    ContentUnavailableView {
                        Label(WorkoutStrings.noProfilesTitle, systemImage: "person.2")
                    } description: {
                        Text(WorkoutStrings.noProfilesDescription)
                    }
                }
            } else {
                generatorForm
            }
        }
        .navigationTitle(WorkoutStrings.tabGenerator)
        .task { await viewModel.prepare() }
        .errorAlert($viewModel.errorMessage)
        .alert(
            WorkoutStrings.planSavedTitle,
            isPresented: Binding(
                get: { viewModel.successMessage != nil },
                set: { isPresented in
                    if !isPresented {
                        viewModel.successMessage = nil
                    }
                }
            )
        ) {
            Button(WorkoutStrings.ok, role: .cancel) {}
        } message: {
            Text(viewModel.successMessage ?? "")
        }
    }

    private var generatorForm: some View {
        @Bindable var viewModel = viewModel
        return Form {
            generationSection
            if let plan = viewModel.generatedPlan {
                generatedPlanSummary(plan)
                generatedDays(plan)
                saveSection
            }
        }
    }

    private var generationSection: some View {
        @Bindable var viewModel = viewModel
        return Section(WorkoutStrings.generationSectionTitle) {
            Picker(WorkoutStrings.profileField, selection: $viewModel.selectedProfileId) {
                ForEach(session.profiles) { profile in
                    Text(profile.name).tag(Optional(profile.id))
                }
            }
            .pickerStyle(.menu)
            Picker(WorkoutStrings.specializationField, selection: $viewModel.focus) {
                ForEach(SpecializationFocus.allCases) { focus in
                    Text(WorkoutStrings.focusLabel(focus)).tag(focus)
                }
            }
            .pickerStyle(.menu)
            generateButton
        }
    }

    private var generateButton: some View {
        Button {
            Task { await viewModel.generate() }
        } label: {
            if viewModel.isGenerating {
                HStack(spacing: 8) {
                    ProgressView()
                    Text(WorkoutStrings.generatePlan)
                }
            } else {
                Label(WorkoutStrings.generatePlan, systemImage: "wand.and.stars")
            }
        }
        .disabled(!viewModel.canGenerate)
    }

    private func generatedPlanSummary(_ plan: GeneratedPlan) -> some View {
        Section {
            InfoRow(
                label: WorkoutStrings.specializationField,
                value: WorkoutStrings.focusLabel(plan.focus)
            )
            if plan.hasEmptyDay {
                Text(WorkoutStrings.emptyDaysWarning)
                    .foregroundStyle(.orange)
            }
        } header: {
            Text(WorkoutStrings.generatedPlanSectionTitle)
        } footer: {
            if plan.hasWorkingWeight {
                Text(WorkoutStrings.approximateWeightPreviewNote)
            }
        }
    }

    private func generatedDays(_ plan: GeneratedPlan) -> some View {
        ForEach(plan.days) { day in
            Section {
                if day.exercises.isEmpty {
                    Text(WorkoutStrings.emptyPlanDay)
                        .foregroundStyle(.secondary)
                } else {
                    recommendations(
                        title: DayLocalization.warmupTitle,
                        items: DayLocalization.warmupItems(for: day.name)
                    )
                    ForEach(Array(day.exercises.enumerated()), id: \.offset) { _, exercise in
                        exerciseRow(exercise)
                    }
                    recommendations(
                        title: DayLocalization.cooldownTitle,
                        items: DayLocalization.cooldownItems(for: day.name)
                    )
                }
            } header: {
                Text(
                    WorkoutStrings.planDayTitle(
                        dayIndex: day.dayIndex,
                        canonicalName: day.name
                    )
                )
            }
        }
    }

    private func exerciseRow(_ exercise: GeneratedExercise) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(ExerciseCatalog.localizedName(for: exercise.exerciseName))
                .font(.headline)
            Text(
                WorkoutFormat.prescription(
                    sets: exercise.sets,
                    reps: exercise.reps,
                    restSec: exercise.restSec
                )
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
            if let weightKg = exercise.weightKg {
                Text(WorkoutFormat.approximateWeight(weightKg))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }

    private func recommendations(title: String, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            ForEach(items, id: \.self) { item in
                Text("• \(item)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    private var saveSection: some View {
        @Bindable var viewModel = viewModel
        return Section(WorkoutStrings.savePlanSectionTitle) {
            TextField(WorkoutStrings.planNameField, text: $viewModel.planName)
                .textInputAutocapitalization(.sentences)
            Toggle(WorkoutStrings.makePlanActive, isOn: $viewModel.makeActive)
            Button {
                Task { await viewModel.save() }
            } label: {
                if viewModel.isSaving {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text(WorkoutStrings.savePlan)
                    }
                } else {
                    Label(WorkoutStrings.savePlan, systemImage: "square.and.arrow.down")
                }
            }
            .disabled(!viewModel.canSave)
        }
    }
}
