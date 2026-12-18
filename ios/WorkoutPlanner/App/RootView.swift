import SwiftUI

struct RootView: View {
    @Environment(AppContainer.self) private var container

    var body: some View {
        if let session = container.session, let client = container.client {
            MainTabView(client: client, session: session)
                .environment(session)
                .task { await session.loadProfiles() }
        } else {
            StartupErrorView(message: container.startupErrorMessage ?? WorkoutStrings.errorUnknown)
        }
    }
}

private struct MainTabView: View {
    let client: WorkoutClientProtocol
    let session: SessionStore

    var body: some View {
        TabView {
            Tab(WorkoutStrings.tabProfiles, systemImage: "person.2") {
                NavigationStack {
                    ProfilesView(client: client, session: session)
                }
            }
            Tab(WorkoutStrings.tabCatalog, systemImage: "dumbbell") {
                NavigationStack {
                    CatalogView(client: client, session: session)
                }
            }
            Tab(WorkoutStrings.tabGenerator, systemImage: "wand.and.stars") {
                NavigationStack {
                    PlanGeneratorView(client: client, session: session)
                }
            }
            Tab(WorkoutStrings.tabPlans, systemImage: "list.bullet.rectangle.portrait") {
                NavigationStack {
                    PlansView(client: client, session: session)
                }
            }
        }
    }
}

private struct StartupErrorView: View {
    let message: String

    var body: some View {
        ContentUnavailableView(
            WorkoutStrings.startupErrorTitle,
            systemImage: "exclamationmark.triangle",
            description: Text(message)
        )
    }
}
