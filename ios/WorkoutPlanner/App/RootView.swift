import SwiftUI

struct RootView: View {
    @Environment(AppContainer.self) private var container

    var body: some View {
        if let session = container.session, container.client != nil {
            MainTabView()
                .environment(session)
                .task { await session.loadProfiles() }
        } else {
            StartupErrorView(message: container.startupErrorMessage ?? WorkoutStrings.errorUnknown)
        }
    }
}

private struct MainTabView: View {
    var body: some View {
        TabView {
            Tab(WorkoutStrings.tabProfiles, systemImage: "person.2") {
                NavigationStack {
                    PlaceholderScreen(
                        title: WorkoutStrings.tabProfiles,
                        systemImage: "person.2",
                        message: WorkoutStrings.placeholderProfiles
                    )
                }
            }
            Tab(WorkoutStrings.tabCatalog, systemImage: "dumbbell") {
                NavigationStack {
                    PlaceholderScreen(
                        title: WorkoutStrings.tabCatalog,
                        systemImage: "dumbbell",
                        message: WorkoutStrings.placeholderCatalog
                    )
                }
            }
            Tab(WorkoutStrings.tabGenerator, systemImage: "wand.and.stars") {
                NavigationStack {
                    PlaceholderScreen(
                        title: WorkoutStrings.tabGenerator,
                        systemImage: "wand.and.stars",
                        message: WorkoutStrings.placeholderGenerator
                    )
                }
            }
            Tab(WorkoutStrings.tabPlans, systemImage: "list.bullet.rectangle.portrait") {
                NavigationStack {
                    PlaceholderScreen(
                        title: WorkoutStrings.tabPlans,
                        systemImage: "list.bullet.rectangle.portrait",
                        message: WorkoutStrings.placeholderPlans
                    )
                }
            }
        }
    }
}

private struct PlaceholderScreen: View {
    let title: String
    let systemImage: String
    let message: String

    var body: some View {
        ContentUnavailableView(
            title,
            systemImage: systemImage,
            description: Text(message)
        )
        .navigationTitle(title)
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
