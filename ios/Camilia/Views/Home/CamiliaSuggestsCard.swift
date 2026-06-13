import SwiftUI

struct CamiliaSuggestsCard: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var nudgeService = CamiliaNudgeService.shared

    var onStartSession: (ModuleSessionRecord, WellnessModule) -> Void

    var body: some View {
        Group {
            if let nudge = nudgeService.currentNudge {
                VStack(alignment: .leading, spacing: 12) {
                    Label("Camilia te sugiere", systemImage: "sparkles")
                        .font(.caption.bold())
                        .foregroundStyle(nudge.module.color)

                    Text(nudge.message)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textPrimary)

                    Button {
                        perform(nudge)
                    } label: {
                        Text(nudge.actionLabel)
                            .font(.caption.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(nudge.module.color)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
                .cardStyle()
            }
        }
        .task { await nudgeService.refresh() }
    }

    private func perform(_ nudge: CamiliaNudge) {
        switch nudge.action {
        case .startSession(let session, let module):
            onStartSession(session, module)
        case .openCoach(let module, let message):
            appState.openCoach(module: module, initialMessage: message)
        case .openModule(let module):
            appState.moduleHub = module
        }
    }
}
