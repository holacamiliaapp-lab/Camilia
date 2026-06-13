import SwiftUI

struct FitnessHubCard: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var healthService = HealthKitService.shared
    @ObservedObject private var contentService = ModuleContentService.shared

    @State private var isExpanded = false

    private var latestWorkout: WorkoutSummary? {
        healthService.todayWorkout ?? healthService.recentWorkouts.first
    }

    private var summaryLine: String {
        if healthService.isAuthorized {
            let minutes = healthService.exerciseMinutesToday.map { "\($0) min" } ?? "--"
            let kcal = healthService.activeEnergy.map { "\(Int($0)) kcal" } ?? "--"
            let activity = latestWorkout?.activityName ?? "Sin entreno"
            return "\(minutes) · \(kcal) · \(activity)"
        }
        return "Conecta Salud para ver tu actividad de hoy"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack {
                    Label("Tu entreno hoy", systemImage: "dumbbell.fill")
                        .font(.headline)
                        .foregroundStyle(WellnessModule.fitness.color)
                    Spacer()
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption.bold())
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .buttonStyle(.plain)

            Text(summaryLine)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)

            HStack(spacing: 8) {
                ForEach(AppState.ContextMode.gymModes) { mode in
                    Button {
                        appState.contextMode = mode
                    } label: {
                        Text(mode.shortLabel)
                            .font(.caption2.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(WellnessModule.fitness.color.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .foregroundStyle(WellnessModule.fitness.color)
                }
            }

            Button {
                appState.moduleHub = .fitness
            } label: {
                HStack {
                    Image(systemName: "list.bullet.rectangle")
                    Text(contentService.plan(for: .fitness) != nil ? "Ver clases de hoy" : "Crear plan de entreno")
                        .font(.caption.bold())
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(WellnessModule.fitness.color.opacity(0.12))
                .foregroundStyle(WellnessModule.fitness.color)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            if isExpanded {
                expandedContent
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .cardStyle()
        .task {
            if healthService.isAuthorized {
                await healthService.fetchTodayData()
            }
        }
    }

    @ViewBuilder
    private var expandedContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            if !healthService.isAuthorized {
                Text("Conecta Apple Salud para ver entrenos, calorías y minutos de ejercicio desde tu reloj o apps de gimnasio.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)

                Button("Conectar Salud") {
                    Task { await healthService.requestAuthorization() }
                }
                .font(.subheadline.bold())
                .foregroundStyle(WellnessModule.fitness.color)
            } else {
                HStack(spacing: 12) {
                    gymStat(
                        "Ejercicio",
                        value: healthService.exerciseMinutesToday.map { "\($0) min" } ?? "--",
                        icon: "figure.strengthtraining.traditional"
                    )
                    gymStat(
                        "Calorías",
                        value: healthService.activeEnergy.map { "\(Int($0)) kcal" } ?? "--",
                        icon: "flame.fill"
                    )
                    gymStat(
                        "Entrenos",
                        value: "\(healthService.recentWorkouts.count)",
                        icon: "calendar"
                    )
                }

                if let workout = latestWorkout {
                    Text("\(workout.activityName) · \(workout.durationMinutes) min · \(workout.startDate.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                } else {
                    Text("Sin entrenos registrados esta semana. ¿Vas al gimnasio hoy?")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            Text("Modos de entreno")
                .font(.subheadline.bold())

            HStack(spacing: 8) {
                ForEach(AppState.ContextMode.gymModes) { mode in
                    Button {
                        appState.contextMode = mode
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: mode.icon)
                                .font(.body)
                            Text(mode.rawValue)
                                .font(.caption2)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(WellnessModule.fitness.color.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .foregroundStyle(WellnessModule.fitness.color)
                }
            }

            Button {
                appState.openCoach(module: .fitness)
            } label: {
                HStack {
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                    Text("Coach de gimnasio")
                        .font(.subheadline.bold())
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(WellnessModule.fitness.color)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private func gymStat(_ label: String, value: String, icon: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .foregroundStyle(WellnessModule.fitness.color)
            Text(value)
                .font(.subheadline.bold())
            Text(label)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}

extension AppState.ContextMode {
    var shortLabel: String {
        switch self {
        case .preGym: return "Antes"
        case .postGym: return "Después"
        case .restDay: return "Descanso"
        default: return rawValue
        }
    }
}
