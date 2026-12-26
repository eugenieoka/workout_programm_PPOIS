import SwiftUI

struct PlanExerciseEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: PlanExerciseEditorViewModel
    private let onSaved: () -> Void

    init(
        planId: Int64,
        dayIndex: Int,
        exercise: PlanExerciseInfo,
        client: WorkoutClientProtocol,
        onSaved: @escaping () -> Void
    ) {
        self.onSaved = onSaved
        _viewModel = State(
            initialValue: PlanExerciseEditorViewModel(
                planId: planId,
                dayIndex: dayIndex,
                exercise: exercise,
                client: client
            )
        )
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        NavigationStack {
            Form {
                Section(WorkoutStrings.planExerciseParametersSectionTitle) {
                    InfoRow(
                        label: WorkoutStrings.exerciseField,
                        value: viewModel.exerciseName
                    )
                    InfoRow(
                        label: WorkoutStrings.measurementField,
                        value: WorkoutStrings.measurementLabel(viewModel.measurement)
                    )
                    Stepper(value: $viewModel.sets, in: 1...20) {
                        LabeledContent(WorkoutStrings.setsField) {
                            Text("\(viewModel.sets)")
                        }
                    }
                    if viewModel.isDurationBased {
                        Stepper(value: $viewModel.durationSec, in: 1...3600, step: 5) {
                            LabeledContent(WorkoutStrings.durationField) {
                                Text(WorkoutFormat.seconds(viewModel.durationSec))
                            }
                        }
                    } else {
                        Stepper(value: $viewModel.reps, in: 1...100) {
                            LabeledContent(WorkoutStrings.repsField) {
                                Text("\(viewModel.reps)")
                            }
                        }
                    }
                    Stepper(value: $viewModel.restSec, in: 0...3600, step: 15) {
                        LabeledContent(WorkoutStrings.restField) {
                            Text(WorkoutFormat.seconds(viewModel.restSec))
                        }
                    }
                    if !viewModel.isDurationBased {
                        Toggle(WorkoutStrings.specifyWeight, isOn: $viewModel.usesWeight)
                        if viewModel.usesWeight {
                            LabeledContent(WorkoutStrings.weightField) {
                                TextField(
                                    WorkoutStrings.weightField,
                                    value: $viewModel.weightKg,
                                    format: .number
                                )
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .labelsHidden()
                            }
                        }
                    }
                }
            }
            .navigationTitle(WorkoutStrings.editPlanExerciseTitle)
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
                                onSaved()
                                dismiss()
                            }
                        }
                    }
                    .disabled(viewModel.isSaving)
                }
            }
            .errorAlert($viewModel.errorMessage)
        }
    }
}
