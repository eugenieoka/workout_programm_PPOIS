import SwiftUI

struct PlansView: View {
    private let client: WorkoutClientProtocol
    private let session: SessionStore
    @State private var viewModel: PlansViewModel

    init(client: WorkoutClientProtocol, session: SessionStore) {
        self.client = client
        self.session = session
        _viewModel = State(initialValue: PlansViewModel(client: client, session: session))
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
            } else if viewModel.isLoading && viewModel.plans.isEmpty {
                ProgressView()
            } else if viewModel.plans.isEmpty {
                ContentUnavailableView {
                    Label(
                        WorkoutStrings.noPlansTitle,
                        systemImage: "list.bullet.rectangle.portrait"
                    )
                } description: {
                    Text(WorkoutStrings.noPlansDescription)
                }
            } else {
                plansList
            }
        }
        .navigationTitle(WorkoutStrings.tabPlans)
        .toolbar {
            profileToolbarItem
        }
        .task { await viewModel.prepare() }
        .errorAlert($viewModel.errorMessage)
    }

    @ToolbarContentBuilder
    private var profileToolbarItem: some ToolbarContent {
        if !session.profiles.isEmpty {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    ForEach(session.profiles) { profile in
                        Button {
                            viewModel.selectProfile(profile.id)
                            Task { await viewModel.load() }
                        } label: {
                            if profile.id == viewModel.selectedProfileId {
                                Label(profile.name, systemImage: "checkmark")
                            } else {
                                Text(profile.name)
                            }
                        }
                    }
                } label: {
                    Label(
                        viewModel.selectedProfileName ?? WorkoutStrings.profileField,
                        systemImage: "person.crop.circle"
                    )
                }
            }
        }
    }

    private var plansList: some View {
        List {
            Section {
                ForEach(viewModel.plans) { plan in
                    NavigationLink {
                        PlanDetailView(planId: plan.id, client: client) {
                            Task { await viewModel.load() }
                        }
                    } label: {
                        planRow(plan)
                    }
                }
            } header: {
                Text(WorkoutStrings.savedPlansSectionTitle)
            } footer: {
                if viewModel.hasWorkingWeight {
                    Text(WorkoutStrings.approximateWeightPlanNote)
                }
            }
        }
        .refreshable { await viewModel.load() }
    }

    private func planRow(_ plan: PlanInfo) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(plan.name)
                    .font(.headline)
                Spacer()
                if plan.isActive {
                    Label(
                        WorkoutStrings.planStatusLabel(true),
                        systemImage: "checkmark.circle.fill"
                    )
                    .font(.caption)
                    .foregroundStyle(.tint)
                } else {
                    Text(WorkoutStrings.planStatusLabel(false))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Text(
                "\(WorkoutStrings.goalLabel(plan.goal)) · \(WorkoutFormat.daysPerWeek(plan.daysPerWeek))"
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
            if !plan.notes.isEmpty {
                Text(plan.notes)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}
