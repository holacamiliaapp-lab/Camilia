import SwiftUI

struct NutritionSessionView: View {
    let session: ModuleSessionRecord
    let module: WellnessModule

    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Orientativo de bienestar. No sustituye consejo médico.")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if let tip = session.hydrationTip {
                    Label(tip, systemImage: "drop.fill")
                        .font(.caption)
                        .foregroundStyle(module.color)
                        .cardStyle()
                }

                ForEach(session.meals) { meal in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(meal.type.capitalized).font(.caption.bold()).foregroundStyle(module.color)
                        Text(meal.suggestion).font(.subheadline)
                        if let protein = meal.proteinGrams {
                            Text("~\(protein)g proteína").font(.caption2).foregroundStyle(AppTheme.textSecondary)
                        }
                        if let notes = meal.notes {
                            Text(notes).font(.caption).foregroundStyle(AppTheme.textSecondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardStyle()
                }

                Button {
                    dismiss()
                    appState.selectedTab = .log
                } label: {
                    Label("Registrar en Food log", systemImage: "barcode.viewfinder")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(module.color.opacity(0.15))
                        .foregroundStyle(module.color)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                completeButton
            }
            .padding(AppTheme.padding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle(session.title)
    }

    private var completeButton: some View {
        Button {
            Task {
                await ModuleContentService.shared.logSessionProgress(
                    sessionId: session.id,
                    module: module,
                    progress: SessionProgressPayload.nutrition(mealsReviewed: session.meals.count),
                    completed: true
                )
                DailyProtocolService.shared.markSessionCompleted()
                dismiss()
            }
        } label: {
            Text("Marcar como completada")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(module.color)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}
