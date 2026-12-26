import SwiftUI

struct ExerciseDetailView: View {
    @State private var viewModel: ExerciseDetailViewModel

    init(
        exercise: Exercise,
        profileId: Int64?,
        client: WorkoutClientProtocol,
        mediaCatalog: ExerciseMediaCatalog = .shared
    ) {
        _viewModel = State(
            initialValue: ExerciseDetailViewModel(
                exercise: exercise,
                profileId: profileId,
                client: client,
                mediaCatalog: mediaCatalog
            )
        )
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        let exercise = viewModel.exercise
        Form {
            if let media = viewModel.media {
                mediaSection(media, exerciseName: exercise.name)
            }
            mainSection(exercise)
            if viewModel.hasProfile && exercise.supportsOneRepMax {
                oneRepMaxSection
            }
            if hasFeatures(exercise) {
                featuresSection(exercise)
            }
            if !exercise.instructions.isEmpty {
                instructionsSection(exercise)
            }
            if !exercise.videoUrl.isEmpty {
                videoSection(exercise)
            }
        }
        .navigationTitle(ExerciseCatalog.localizedName(for: exercise.name))
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
        .errorAlert($viewModel.errorMessage)
    }

    private func mediaSection(_ media: ExerciseMedia, exerciseName: String) -> some View {
        Section(WorkoutStrings.exerciseMediaSectionTitle) {
            HStack(alignment: .top, spacing: 12) {
                ForEach(media.frames.indices, id: \.self) { index in
                    mediaFrame(media.frames[index], exerciseName: exerciseName)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func mediaFrame(_ frame: ExerciseMediaFrame, exerciseName: String) -> some View {
        VStack(spacing: 6) {
            Color.clear
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    Image(uiImage: frame.image)
                        .resizable()
                        .scaledToFit()
                }
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(
                    WorkoutStrings.exerciseMediaAccessibilityLabel(
                        exerciseName: ExerciseCatalog.localizedName(for: exerciseName),
                        phase: frame.phase
                    )
                )
                .accessibilityAddTraits(.isImage)
            Text(WorkoutStrings.exerciseMediaCaption(for: frame.phase))
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private func mainSection(_ exercise: Exercise) -> some View {
        Section(WorkoutStrings.mainSectionTitle) {
            if !exercise.exerciseDescription.isEmpty {
                Text(exercise.exerciseDescription)
            }
            InfoRow(
                label: WorkoutStrings.primaryMuscleField,
                value: WorkoutStrings.muscleGroupLabel(exercise.primaryMuscle)
            )
            InfoRow(
                label: WorkoutStrings.secondaryMusclesField,
                value: secondaryMusclesValue(exercise)
            )
            InfoRow(
                label: WorkoutStrings.structureField,
                value: WorkoutStrings.structureLabel(exercise.structure)
            )
            InfoRow(
                label: WorkoutStrings.kindField,
                value: WorkoutStrings.kindLabel(exercise.kind)
            )
            InfoRow(
                label: WorkoutStrings.measurementField,
                value: WorkoutStrings.measurementLabel(exercise.measurement)
            )
            InfoRow(
                label: WorkoutStrings.purposeField,
                value: WorkoutStrings.purposeLabel(exercise.purposeType)
            )
            InfoRow(
                label: WorkoutStrings.movementPatternField,
                value: WorkoutStrings.movementPatternLabel(exercise.movementPattern)
            )
            InfoRow(
                label: WorkoutStrings.equipmentField,
                value: WorkoutStrings.equipmentListLabel(exercise.requiredEquipment)
            )
            if !exercise.optionalEquipment.isEmpty {
                InfoRow(
                    label: WorkoutStrings.optionalEquipmentField,
                    value: WorkoutStrings.equipmentListLabel(exercise.optionalEquipment)
                )
            }
            InfoRow(
                label: WorkoutStrings.difficultyField,
                value: WorkoutFormat.difficulty(exercise.difficulty)
            )
            InfoRow(
                label: WorkoutStrings.metField,
                value: WorkoutFormat.number(exercise.met)
            )
            InfoRow(
                label: WorkoutStrings.setDurationField,
                value: WorkoutFormat.seconds(exercise.estimatedSetDurationSec)
            )
        }
    }

    private var oneRepMaxSection: some View {
        Section(WorkoutStrings.oneRepMaxSectionTitle) {
            InfoRow(
                label: WorkoutStrings.oneRepMaxTitle,
                value: viewModel.oneRepMaxLabel
            )
        }
    }

    private func featuresSection(_ exercise: Exercise) -> some View {
        Section(WorkoutStrings.exerciseFeaturesSectionTitle) {
            Text(WorkoutStrings.exerciseFeaturesLabel(for: exercise))
        }
    }

    private func instructionsSection(_ exercise: Exercise) -> some View {
        Section(WorkoutStrings.instructionsField) {
            Text(exercise.instructions)
        }
    }

    private func videoSection(_ exercise: Exercise) -> some View {
        Section(WorkoutStrings.videoField) {
            videoRow(exercise.videoUrl)
        }
    }

    @ViewBuilder
    private func videoRow(_ urlString: String) -> some View {
        if let url = URL(string: urlString) {
            Link(urlString, destination: url)
        } else {
            Text(urlString)
        }
    }

    private func secondaryMusclesValue(_ exercise: Exercise) -> String {
        if exercise.secondaryMuscles.isEmpty {
            return WorkoutStrings.noSecondaryMuscles
        }
        return exercise.secondaryMuscles
            .map(WorkoutStrings.muscleGroupLabel)
            .joined(separator: ", ")
    }

    private func hasFeatures(_ exercise: Exercise) -> Bool {
        exercise.isPowerliftingLift || exercise.hasAxialLoading ||
            exercise.hasSpinalFlexion || exercise.hasOverheadMotion ||
            exercise.hasDeepKneeFlexion || exercise.isUnilateral
    }
}
