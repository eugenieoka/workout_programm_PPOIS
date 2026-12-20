import SwiftUI
import UIKit
import XCTest
@testable import WorkoutPlanner

@MainActor
final class ViewSmokeTests: XCTestCase {
    func testRootViewRendersWithSeededContainer() async throws {
        let defaults = try makeDefaults()
        let seeded = try await makeSeededClient()
        let container = AppContainer.make(client: seeded.client, defaults: defaults)
        let session = try XCTUnwrap(container.session)
        await session.loadProfiles()
        session.selectProfile(seeded.profile.id)

        XCTAssertNotNil(container.client)
        XCTAssertNil(container.startupErrorMessage)
        XCTAssertEqual(session.selectedProfileId, seeded.profile.id)
        XCTAssertFalse(session.profiles.isEmpty)

        let controller = host(RootView().environment(container))
        XCTAssertNotNil(controller.view)
    }

    func testFeatureViewsRenderWithSeededData() async throws {
        let defaults = try makeDefaults()
        let seeded = try await makeSeededClient()
        let session = SessionStore(client: seeded.client, defaults: defaults)
        await session.loadProfiles()
        session.selectProfile(seeded.profile.id)

        let profile = try XCTUnwrap(session.selectedProfile)
        let day = try XCTUnwrap(seeded.plan.days.first)
        let planExercise = try XCTUnwrap(day.exercises.first)
        let exercise = try XCTUnwrap(seeded.exercises.first)
        let catalogViewModel = CatalogViewModel(client: seeded.client)

        let controllers: [UIViewController] = [
            host(NavigationStack {
                ProfilesView(client: seeded.client, session: session)
            }),
            host(NavigationStack {
                CatalogView(client: seeded.client, session: session)
            }),
            host(NavigationStack {
                PlanGeneratorView(client: seeded.client, session: session)
            }),
            host(NavigationStack {
                PlansView(client: seeded.client, session: session)
            }),
            host(NavigationStack {
                PlanDetailView(planId: seeded.plan.id, client: seeded.client)
            }),
            host(PlanExerciseEditorView(
                planId: seeded.plan.id,
                dayIndex: day.dayIndex,
                exercise: planExercise,
                client: seeded.client
            ) {}),
            host(NavigationStack {
                ProfileDetailView(
                    profileId: profile.id,
                    client: seeded.client,
                    session: session
                )
            }),
            host(NavigationStack {
                ProfileEditorView(
                    profile: profile,
                    client: seeded.client,
                    session: session
                )
            }),
            host(NavigationStack {
                OneRepMaxListView(profile: profile, client: seeded.client)
            }),
            host(OneRepMaxEditorView(
                profileId: profile.id,
                existing: nil,
                exercises: seeded.exercises,
                usedExerciseIds: [],
                client: seeded.client
            ) {}),
            host(NavigationStack {
                ExerciseDetailView(
                    exercise: exercise,
                    profileId: profile.id,
                    client: seeded.client
                )
            }),
            host(CatalogFilterView(viewModel: catalogViewModel)),
        ]

        XCTAssertEqual(controllers.count, 12)
        for controller in controllers {
            XCTAssertNotNil(controller.view)
        }
    }

    func testExerciseDetailRendersMediaSectionWithAndWithoutCatalog() async throws {
        let seeded = try await makeSeededClient()
        let pairExercise = try XCTUnwrap(
            seeded.exercises.first { $0.name == "Barbell Back Squat" }
        )
        let singleFrameExercise = try XCTUnwrap(
            seeded.exercises.first { $0.name == "Plank" }
        )
        let missingCatalog = ExerciseMediaCatalog(resourceDirectory: nil)

        let controllers: [UIViewController] = [
            host(NavigationStack {
                ExerciseDetailView(
                    exercise: pairExercise,
                    profileId: nil,
                    client: seeded.client
                )
            }),
            host(NavigationStack {
                ExerciseDetailView(
                    exercise: singleFrameExercise,
                    profileId: nil,
                    client: seeded.client
                )
            }),
            host(NavigationStack {
                ExerciseDetailView(
                    exercise: pairExercise,
                    profileId: nil,
                    client: seeded.client,
                    mediaCatalog: missingCatalog
                )
            }),
        ]

        XCTAssertEqual(controllers.count, 3)
        for controller in controllers {
            XCTAssertNotNil(controller.view)
        }
    }

    private func host<V: View>(_ view: V) -> UIViewController {
        let controller = UIHostingController(rootView: view)
        controller.view.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
        controller.loadViewIfNeeded()
        controller.view.layoutIfNeeded()
        return controller
    }

    private func makeSeededClient() async throws -> (
        client: WorkoutClient,
        profile: UserProfile,
        plan: PlanInfo,
        exercises: [Exercise]
    ) {
        let resourceURL = try XCTUnwrap(Bundle.main.resourceURL)
        let dataDir = resourceURL.appendingPathComponent("data", isDirectory: true).path
        let client = try WorkoutClient(databasePath: ":memory:", dataDir: dataDir)

        var form = ProfileFormData()
        form.name = "Смоук"
        form.goal = .strength
        form.frequency = .days4
        form.maxSessionMinutes = 90
        let profileId = try await client.saveProfile(form)
        try await client.setOneRepMax(profileId: profileId, exerciseId: 1, weightKg: 100)

        let generated = try await client.generatePlan(profileId: profileId, focus: .legs)
        let planId = try await client.saveGeneratedPlan(
            generated,
            profileId: profileId,
            name: "Смоук-план",
            isActive: true,
            notes: "Специализация: ноги"
        )
        let loadedProfile = try await client.getProfile(id: profileId)
        let profile = try XCTUnwrap(loadedProfile)
        let loadedPlan = try await client.getPlan(id: planId)
        let plan = try XCTUnwrap(loadedPlan)
        let exercises = try await client.listExercises(filter: nil)
        return (client, profile, plan, exercises)
    }

    private func makeDefaults() throws -> UserDefaults {
        let suiteName = "WorkoutPlannerSmokeTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        addTeardownBlock {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return defaults
    }
}
