import SwiftUI

struct DailyProtocolView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var protocolService = DailyProtocolService.shared
    @ObservedObject private var contentService = ModuleContentService.shared
    @ObservedObject private var moduleService = ModuleService.shared

    let onStartSession: (ModuleSessionRecord, WellnessModule) -> Void

    private var activeModule: WellnessModule { moduleService.activeModule }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header

            protocolRow(
                number: 1,
                title: "Sesión de hoy",
                icon: "calendar.badge.clock",
                isDone: protocolService.sessionCompletedToday,
                color: activeModule.color
            ) {
                sessionContent
            }

            protocolRow(
                number: 2,
                title: "Micro-hábito",
                icon: "leaf.fill",
                isDone: protocolService.habitCompletedToday,
                color: WellnessModule.habits.color
            ) {
                habitContent
            }

            protocolRow(
                number: 3,
                title: "Check-in rápido",
                icon: "hand.thumbsup.fill",
                isDone: protocolService.checkInToday != nil,
                color: AppTheme.accent
            ) {
                checkInContent
            }

            if protocolService.allCompletedToday {
                Label("¡Hoy hiciste lo importante!", systemImage: "star.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(AppTheme.primary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
            }
        }
        .cardStyle()
        .task(priority: .utility) {
            await protocolService.loadSugarProfile()
            await contentService.loadPlan(module: activeModule)
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Tu día con Camilia")
                    .font(.headline)
                Text("3 acciones · ~10 minutos")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            Spacer()
            if protocolService.protocolDaysCompleted > 0 {
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(protocolService.protocolDaysCompleted)")
                        .font(.title3.bold())
                        .foregroundStyle(AppTheme.primary)
                    Text("días completos")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
    }

    private func protocolRow<Content: View>(
        number: Int,
        title: String,
        icon: String,
        isDone: Bool,
        color: Color,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(isDone ? color : color.opacity(0.15))
                        .frame(width: 28, height: 28)
                    if isDone {
                        Image(systemName: "checkmark")
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                    } else {
                        Text("\(number)")
                            .font(.caption.bold())
                            .foregroundStyle(color)
                    }
                }
                Label(title, systemImage: icon)
                    .font(.subheadline.bold())
                    .foregroundStyle(isDone ? AppTheme.textSecondary : AppTheme.textPrimary)
                Spacer()
            }

            if !isDone {
                content()
            } else {
                Text("Completado hoy ✓")
                    .font(.caption)
                    .foregroundStyle(color)
            }
        }
        .padding(12)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    @ViewBuilder
    private var sessionContent: some View {
        let module = activeModule
        let plan = contentService.plan(for: module) ?? ModuleStaticPlans.plan(for: module)
        let session = contentService.todaySession(for: module)
            ?? plan.moduleSessions?.sorted { $0.sortOrder < $1.sortOrder }.first

        if let session {
            Text(session.title)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
            Button {
                onStartSession(session, module)
            } label: {
                Text(module == .fitness ? "Empezar entreno" : "Empezar sesión")
                    .font(.caption.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(module.color)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)
        } else if contentService.plan(for: module) != nil {
            Text("Plan completado. Regenera para continuar.")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
            Button { appState.moduleHub = module } label: {
                Text("Ver plan")
                    .font(.caption.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(module.color.opacity(0.15))
                    .foregroundStyle(module.color)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)
        } else {
            Text("Cargando sesión…")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
    }

    @ViewBuilder
    private var habitContent: some View {
        if let habit = protocolService.todayHabit(module: activeModule) {
            Text(habit)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
            Button {
                protocolService.markHabitCompleted()
            } label: {
                Text("Marcar hecho")
                    .font(.caption.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(WellnessModule.habits.color)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private var checkInContent: some View {
        Text("¿Cómo va tu \(activeModule.title.lowercased()) hoy?")
            .font(.caption)
            .foregroundStyle(AppTheme.textSecondary)
        HStack(spacing: 8) {
            ForEach(DailyCheckIn.allCases) { checkIn in
                Button {
                    protocolService.saveCheckIn(checkIn)
                    if checkIn == .hard {
                        appState.openCoach(
                            module: activeModule,
                            initialMessage: "Hoy me siento con dificultad en \(activeModule.title.lowercased()). Necesito ayuda práctica."
                        )
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: checkIn.icon)
                        Text(checkIn.label)
                            .font(.caption2.bold())
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(AppTheme.accent.opacity(0.1))
                    .foregroundStyle(AppTheme.accent)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
            }
        }
    }
}
