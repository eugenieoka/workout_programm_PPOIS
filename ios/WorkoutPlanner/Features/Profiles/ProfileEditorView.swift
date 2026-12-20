import SwiftUI

struct ProfileEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ProfileEditorViewModel

    init(profile: UserProfile?, client: WorkoutClientProtocol, session: SessionStore) {
        _viewModel = State(
            initialValue: ProfileEditorViewModel(
                profile: profile,
                client: client,
                session: session
            )
        )
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        Form {
            Section(WorkoutStrings.mainSectionTitle) {
                TextField(WorkoutStrings.nameField, text: $viewModel.form.name)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                Stepper(value: $viewModel.form.ageYears, in: 13...100) {
                    LabeledContent(WorkoutStrings.ageField) {
                        Text(WorkoutStrings.ageLabel(viewModel.form.ageYears))
                    }
                }
                Picker(WorkoutStrings.genderField, selection: $viewModel.form.gender) {
                    ForEach(Gender.allCases) { gender in
                        Text(WorkoutStrings.genderLabel(gender)).tag(gender)
                    }
                }
                .pickerStyle(.menu)
            }
            Section(WorkoutStrings.bodySectionTitle) {
                LabeledContent(WorkoutStrings.heightField) {
                    TextField(
                        WorkoutStrings.heightField,
                        value: $viewModel.form.heightCm,
                        format: .number
                    )
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .labelsHidden()
                }
                LabeledContent(WorkoutStrings.weightField) {
                    TextField(
                        WorkoutStrings.weightField,
                        value: $viewModel.form.weightKg,
                        format: .number
                    )
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .labelsHidden()
                }
                Toggle(WorkoutStrings.specifyBodyFat, isOn: hasBodyFatBinding)
                if viewModel.form.bodyFatPct >= 0 {
                    LabeledContent(WorkoutStrings.bodyFatField) {
                        TextField(
                            WorkoutStrings.bodyFatField,
                            value: $viewModel.form.bodyFatPct,
                            format: .number
                        )
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .labelsHidden()
                    }
                }
            }
            Section(WorkoutStrings.trainingSectionTitle) {
                LabeledContent(WorkoutStrings.trainingAgeField) {
                    TextField(
                        WorkoutStrings.trainingAgeField,
                        value: $viewModel.form.trainingAgeMonths,
                        format: .number
                    )
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .labelsHidden()
                }
                Picker(WorkoutStrings.levelField, selection: $viewModel.form.level) {
                    ForEach(ExperienceLevel.allCases) { level in
                        Text(WorkoutStrings.levelLabel(level)).tag(level)
                    }
                }
                .pickerStyle(.menu)
                Picker(WorkoutStrings.goalField, selection: $viewModel.form.goal) {
                    ForEach(TrainingGoal.allCases) { goal in
                        Text(WorkoutStrings.goalLabel(goal)).tag(goal)
                    }
                }
                .pickerStyle(.menu)
                Picker(WorkoutStrings.frequencyField, selection: $viewModel.form.frequency) {
                    ForEach(TrainingFrequency.allCases) { frequency in
                        Text(WorkoutStrings.frequencyLabel(frequency)).tag(frequency)
                    }
                }
                .pickerStyle(.menu)
            }
            Section(WorkoutStrings.equipmentSectionTitle) {
                ForEach(Equipment.allCases, id: \.self) { equipment in
                    Toggle(
                        WorkoutStrings.equipmentLabel(equipment),
                        isOn: equipmentBinding(equipment)
                    )
                }
            }
            Section(WorkoutStrings.healthSectionTitle) {
                ForEach(HealthConstraint.all, id: \.self) { constraint in
                    Toggle(
                        WorkoutStrings.healthConstraintLabel(constraint),
                        isOn: healthConstraintBinding(constraint)
                    )
                }
                Toggle(
                    capitalizeFirst(WorkoutStrings.avoidAxialLoadingLabel),
                    isOn: $viewModel.form.avoidAxialLoading
                )
                Toggle(
                    capitalizeFirst(WorkoutStrings.avoidSpinalFlexionLabel),
                    isOn: $viewModel.form.avoidSpinalFlexion
                )
                Toggle(
                    capitalizeFirst(WorkoutStrings.avoidOverheadMotionLabel),
                    isOn: $viewModel.form.avoidOverheadMotion
                )
                Toggle(
                    capitalizeFirst(WorkoutStrings.avoidDeepKneeFlexionLabel),
                    isOn: $viewModel.form.avoidDeepKneeFlexion
                )
                Toggle(
                    capitalizeFirst(WorkoutStrings.preferUnilateralLabel),
                    isOn: $viewModel.form.preferUnilateral
                )
            }
            Section(WorkoutStrings.additionalSectionTitle) {
                Toggle(WorkoutStrings.limitSession, isOn: isSessionLimitedBinding)
                if let maxSessionMinutes = viewModel.form.maxSessionMinutes {
                    Stepper(
                        value: Binding(
                            get: { viewModel.form.maxSessionMinutes ?? 60 },
                            set: { viewModel.form.maxSessionMinutes = $0 }
                        ),
                        in: 10...300,
                        step: 5
                    ) {
                        LabeledContent(WorkoutStrings.sessionLimitLabel) {
                            Text(WorkoutFormat.minutes(maxSessionMinutes))
                        }
                    }
                }
                TextField(
                    WorkoutStrings.notesField,
                    text: $viewModel.form.customNotes,
                    axis: .vertical
                )
                .lineLimit(3...6)
            }
        }
        .navigationTitle(
            viewModel.isEditing ? WorkoutStrings.editProfileTitle : WorkoutStrings.newProfileTitle
        )
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(WorkoutStrings.cancel) {
                    dismiss()
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(WorkoutStrings.save) {
                    Task {
                        if await viewModel.save() {
                            dismiss()
                        }
                    }
                }
                .disabled(viewModel.isSaving)
            }
        }
        .errorAlert($viewModel.errorMessage)
    }

    private var hasBodyFatBinding: Binding<Bool> {
        Binding(
            get: { viewModel.form.bodyFatPct >= 0 },
            set: { isOn in
                viewModel.form.bodyFatPct = isOn ? 15 : -1
            }
        )
    }

    private var isSessionLimitedBinding: Binding<Bool> {
        Binding(
            get: { viewModel.form.maxSessionMinutes != nil },
            set: { isOn in
                viewModel.form.maxSessionMinutes = isOn ? 60 : nil
            }
        )
    }

    private func equipmentBinding(_ equipment: Equipment) -> Binding<Bool> {
        Binding(
            get: { viewModel.form.availableEquipment.contains(equipment) },
            set: { isOn in
                if isOn {
                    viewModel.form.availableEquipment.insert(equipment)
                } else {
                    viewModel.form.availableEquipment.remove(equipment)
                }
            }
        )
    }

    private func healthConstraintBinding(_ constraint: HealthConstraint) -> Binding<Bool> {
        Binding(
            get: { viewModel.form.healthConstraints.contains(constraint) },
            set: { isOn in
                if isOn {
                    viewModel.form.healthConstraints.insert(constraint)
                } else {
                    viewModel.form.healthConstraints.remove(constraint)
                }
            }
        )
    }

    private func capitalizeFirst(_ text: String) -> String {
        guard let first = text.first else {
            return text
        }
        return String(first).uppercased() + text.dropFirst()
    }
}
