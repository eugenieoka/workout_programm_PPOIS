import SwiftUI

struct CatalogFilterView: View {
    @Environment(\.dismiss) private var dismiss
    private let viewModel: CatalogViewModel

    init(viewModel: CatalogViewModel) {
        self.viewModel = viewModel
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        NavigationStack {
            Form {
                Section {
                    Picker(
                        WorkoutStrings.catalogFilterMuscleTitle,
                        selection: $viewModel.primaryMuscle
                    ) {
                        Text(WorkoutStrings.catalogFilterAny).tag(nil as MuscleGroup?)
                        ForEach(MuscleGroup.allCases) { muscle in
                            Text(WorkoutStrings.muscleGroupLabel(muscle)).tag(Optional(muscle))
                        }
                    }
                    .pickerStyle(.menu)
                    Picker(
                        WorkoutStrings.catalogFilterEquipmentTitle,
                        selection: $viewModel.equipment
                    ) {
                        Text(WorkoutStrings.catalogFilterAny).tag(nil as Equipment?)
                        Text(WorkoutStrings.catalogFilterNoEquipment)
                            .tag(Optional(Equipment(rawValue: 0)))
                        ForEach(Equipment.allCases, id: \.self) { equipment in
                            Text(WorkoutStrings.equipmentLabel(equipment))
                                .tag(Optional(equipment))
                        }
                    }
                    .pickerStyle(.menu)
                    Picker(
                        WorkoutStrings.catalogFilterKindTitle,
                        selection: $viewModel.kind
                    ) {
                        Text(WorkoutStrings.catalogFilterAny).tag(nil as ExerciseKind?)
                        ForEach(ExerciseKind.allCases) { kind in
                            Text(WorkoutStrings.kindLabel(kind)).tag(Optional(kind))
                        }
                    }
                    .pickerStyle(.menu)
                    Picker(
                        WorkoutStrings.catalogFilterStructureTitle,
                        selection: $viewModel.structure
                    ) {
                        Text(WorkoutStrings.catalogFilterAny).tag(nil as ExerciseStructure?)
                        ForEach(ExerciseStructure.allCases) { structure in
                            Text(WorkoutStrings.structureLabel(structure)).tag(Optional(structure))
                        }
                    }
                    .pickerStyle(.menu)
                    Picker(
                        WorkoutStrings.catalogFilterDifficultyTitle,
                        selection: $viewModel.maxDifficulty
                    ) {
                        Text(WorkoutStrings.catalogFilterAny).tag(nil as Int?)
                        ForEach(1...5, id: \.self) { value in
                            Text("\(value)").tag(Optional(value))
                        }
                    }
                    .pickerStyle(.menu)
                }
                if viewModel.hasActiveFilters {
                    Section {
                        Button(WorkoutStrings.catalogResetFilters, role: .destructive) {
                            viewModel.resetFilters()
                        }
                    }
                }
            }
            .navigationTitle(WorkoutStrings.filtersTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(WorkoutStrings.done) {
                        dismiss()
                    }
                }
            }
        }
    }
}
