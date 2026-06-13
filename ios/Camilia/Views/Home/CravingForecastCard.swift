import SwiftUI

struct CravingForecastCard: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var forecastService = CravingForecastService.shared

    private var riskColor: Color {
        switch forecastService.forecast?.riskLevel {
        case "high": return AppTheme.sosRed
        case "medium": return Color.orange
        default: return WellnessModule.habits.color
        }
    }

    var body: some View {
        Group {
            if let forecast = forecastService.forecast {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Label("Pronóstico de hoy", systemImage: forecast.icon)
                            .font(.caption.bold())
                            .foregroundStyle(riskColor)
                        Spacer()
                        Text("\(forecast.riskPercent)%")
                            .font(.title3.bold())
                            .foregroundStyle(riskColor)
                    }

                    Text(forecast.headline)
                        .font(.subheadline.bold())

                    if let window = forecast.peakWindow {
                        Label("Ventana de riesgo: \(window)", systemImage: "clock.fill")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    Text(forecast.reason)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)

                    Button {
                        appState.openCoach(
                            module: ModuleService.shared.activeModule,
                            initialMessage: "El pronóstico dice riesgo de antojo hoy (\(forecast.peakWindow ?? "tarde")). Quiero prepararme: \(forecast.suggestedAction)"
                        )
                    } label: {
                        Text(forecast.suggestedAction)
                            .font(.caption.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(riskColor.opacity(0.12))
                            .foregroundStyle(riskColor)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
                .cardStyle()
            }
        }
        .task { await forecastService.load() }
    }
}
