import SwiftUI

struct OneRepMaxEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: OneRepMaxEditorViewModel
    private let onSaved: () -> Void

    init(
        profileId: Int64,
        existing: OneRepMax?,
        exercises: [Exercise],
        usedExerciseIds: Set<Int64>,
        client: WorkoutClientProtocol,
        onSaved: @escaping () -> Void
    ) {
        self.onSaved = onSaved
        _viewModel = State(
            initialValue: OneRepMaxEditorViewModel(
                profileId: profileId,
                existing: existing,
                exercises: exercises,
                usedExerciseIds: usedExerciseIds,
                client: client
            )
        )
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        NavigationStack {
            Form {
                Section(WorkoutStrings.oneRepMaxSectionTitle) {
                    if viewModel.existing != nil {
                        InfoRow(
                            label: WorkoutStrings.exerciseField,
                            value: viewModel.exerciseName ?? ""
                        )
                    } else if viewModel.availableExercises.isEmpty {
                        Text(WorkoutStrings.allExercisesHaveOneRepMax)
                            .foregroundStyle(.secondary)
                    } else {
                        Picker(
                            WorkoutStrings.exerciseField,
                            selection: $viewModel.selectedExerciseId
                        ) {
                            ForEach(viewModel.availableExercises) { exercise in
                                Text(ExerciseCatalog.localizedName(for: exercise.name))
                                    .tag(Optional(exercise.id))
                            }
                        }
                    }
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
            .navigationTitle(
                viewModel.existing == nil
                    ? WorkoutStrings.newOneRepMaxTitle
                    : WorkoutStrings.editOneRepMaxTitle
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
                                onSaved()
                                dismiss()
                            }
                        }
                    }
                    .disabled(!viewModel.canSave)
                }
            }
            .errorAlert($viewModel.errorMessage)
        }
    }
}
