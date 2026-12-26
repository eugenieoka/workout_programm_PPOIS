import SwiftUI

struct PlanDetailView: View {
    @Environment(\.dismiss) private var dismiss
    private let client: WorkoutClientProtocol
    private let onPlanChanged: () -> Void
    @State private var viewModel: PlanDetailViewModel
    @State private var editorRoute: PlanExerciseEditorRoute?
    @State private var isConfirmingDelete = false

    init(
        planId: Int64,
        client: WorkoutClientProtocol,
        onPlanChanged: @escaping () -> Void = {}
    ) {
        self.client = client
        self.onPlanChanged = onPlanChanged
        _viewModel = State(
            initialValue: PlanDetailViewModel(planId: planId, client: client)
        )
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        Group {
            if let plan = viewModel.plan {
                planForm(plan)
            } else if viewModel.isLoading || !viewModel.hasLoaded {
                ProgressView()
            } else {
                ContentUnavailableView {
                    Label(
                        WorkoutStrings.errorPlanNotFound,
                        systemImage: "list.bullet.rectangle.portrait"
                    )
                } description: {
                    Text(WorkoutStrings.planMissingDescription)
                } actions: {
                    Button(WorkoutStrings.retry) {
                        Task { await viewModel.load() }
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .navigationTitle(viewModel.plan?.name ?? WorkoutStrings.tabPlans)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        .sheet(item: $editorRoute) { route in
            PlanExerciseEditorView(
                planId: viewModel.planId,
                dayIndex: route.dayIndex,
                exercise: route.exercise,
                client: client
            ) {
                Task {
                    await viewModel.load()
                    onPlanChanged()
                }
            }
        }
        .confirmationDialog(
            WorkoutStrings.deletePlanTitle,
            isPresented: $isConfirmingDelete,
            titleVisibility: .visible
        ) {
            Button(WorkoutStrings.delete, role: .destructive) {
                Task {
                    if await viewModel.delete() {
                        onPlanChanged()
                        dismiss()
                    }
                }
            }
            Button(WorkoutStrings.cancel, role: .cancel) {}
        } message: {
            Text(WorkoutStrings.deletePlanMessage)
        }
        .errorAlert($viewModel.errorMessage)
    }

    private func planForm(_ plan: PlanInfo) -> some View {
        Form {
            summarySection(plan)
            ForEach(plan.days) { day in
                daySection(day)
            }
            actionsSection(plan)
        }
        .refreshable { await viewModel.load() }
    }

    private func summarySection(_ plan: PlanInfo) -> some View {
        Section {
            InfoRow(
                label: WorkoutStrings.goalField,
                value: WorkoutStrings.goalLabel(plan.goal)
            )
            InfoRow(
                label: WorkoutStrings.planStatusField,
                value: WorkoutStrings.planStatusLabel(plan.isActive)
            )
            InfoRow(
                label: WorkoutStrings.daysPerWeekField,
                value: WorkoutFormat.daysPerWeek(plan.daysPerWeek)
            )
            if !plan.notes.isEmpty {
                InfoRow(label: WorkoutStrings.notesField, value: plan.notes)
            }
        } footer: {
            if plan.hasWorkingWeight {
                Text(WorkoutStrings.approximateWeightPlanNote)
            }
        }
    }

    private func daySection(_ day: PlanDayInfo) -> some View {
        Section {
            if day.exercises.isEmpty {
                Text(WorkoutStrings.emptyPlanDay)
                    .foregroundStyle(.secondary)
            } else {
                PlanRecommendationView(
                    title: DayLocalization.warmupTitle,
                    items: DayLocalization.warmupItems(for: day.name)
                )
                ForEach(day.exercises) { exercise in
                    exerciseButton(dayIndex: day.dayIndex, exercise: exercise)
                }
                PlanRecommendationView(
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

    private func exerciseButton(
        dayIndex: Int,
        exercise: PlanExerciseInfo
    ) -> some View {
        Button {
            editorRoute = PlanExerciseEditorRoute(
                dayIndex: dayIndex,
                exercise: exercise
            )
        } label: {
            HStack(alignment: .center, spacing: 12) {
                exerciseSummary(exercise)
                Spacer(minLength: 0)
                Image(systemName: "pencil")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func exerciseSummary(_ exercise: PlanExerciseInfo) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(ExerciseCatalog.localizedName(for: exercise.exerciseName))
                .font(.headline)
            if exercise.isDurationBased {
                Text(
                    WorkoutFormat.prescription(
                        sets: exercise.sets,
                        durationSec: exercise.durationSec ?? 0,
                        restSec: exercise.restSec
                    )
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
            } else {
                Text(
                    WorkoutFormat.prescription(
                        sets: exercise.sets,
                        reps: exercise.reps,
                        restSec: exercise.restSec
                    )
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            if let weightKg = exercise.weightKg {
                Text(WorkoutFormat.approximateWeight(weightKg))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if !exercise.notes.isEmpty {
                Text(exercise.notes)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
        .multilineTextAlignment(.leading)
    }

    private func actionsSection(_ plan: PlanInfo) -> some View {
        Section(WorkoutStrings.actionsSectionTitle) {
            if !plan.isActive {
                Button {
                    Task {
                        if await viewModel.activate() {
                            onPlanChanged()
                        }
                    }
                } label: {
                    if viewModel.isActivating {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text(WorkoutStrings.activatePlan)
                        }
                    } else {
                        Label(
                            WorkoutStrings.activatePlan,
                            systemImage: "checkmark.circle"
                        )
                    }
                }
                .disabled(viewModel.isActivating || viewModel.isDeleting)
            }
            Button(role: .destructive) {
                isConfirmingDelete = true
            } label: {
                Label(WorkoutStrings.deletePlan, systemImage: "trash")
            }
            .disabled(viewModel.isActivating || viewModel.isDeleting)
        }
    }
}

private struct PlanExerciseEditorRoute: Identifiable {
    let id = UUID()
    let dayIndex: Int
    let exercise: PlanExerciseInfo
}
