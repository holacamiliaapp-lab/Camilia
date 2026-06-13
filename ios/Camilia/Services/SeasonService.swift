import Foundation
import SwiftUI

struct ContentSeason: Decodable {
    let month: Int
    let theme: String
    let tagline: String
    let featuredModule: String?

    enum CodingKeys: String, CodingKey {
        case month, theme, tagline
        case featuredModule = "featured_module"
    }

    var module: WellnessModule? {
        featuredModule.flatMap { WellnessModule(rawValue: $0) }
    }
}

@MainActor
final class SeasonService: ObservableObject {
    static let shared = SeasonService()

    @Published var currentSeason: ContentSeason?

    private init() {
        currentSeason = Self.fallbackSeason()
    }

    func load() async {
        let month = Calendar.current.component(.month, from: Date())
        if let row: ContentSeason = try? await AuthService.shared.client
            .from("content_seasons")
            .select("month, theme, tagline, featured_module")
            .eq("month", value: month)
            .eq("is_active", value: true)
            .limit(1)
            .single()
            .execute()
            .value {
            currentSeason = row
        }
    }

    /// Fallback offline: mismas temporadas que los seeds de la migración.
    private static func fallbackSeason() -> ContentSeason {
        let month = Calendar.current.component(.month, from: Date())
        let seeds: [Int: (String, String, String)] = [
            1: ("Reinicio sin azúcar", "Enero: deja atrás el azúcar navideño, sin culpa", "sugar"),
            2: ("Energía estable", "Febrero: comidas que sostienen tu energía todo el día", "glucose"),
            3: ("Primavera en calma", "Marzo: menos ansiedad, más presencia", "anxiety"),
            4: ("Dormir mejor", "Abril: tu rutina de sueño, noche a noche", "sleep"),
            5: ("Hábitos que se quedan", "Mayo: micro-hábitos imposibles de fallar", "habits"),
            6: ("Verano ligero", "Junio: hidratación y opciones frescas sin azúcar", "nutrition"),
            7: ("Fuerte por dentro", "Julio: movimiento que te cuida", "fitness"),
            8: ("Vacaciones sin recaída", "Agosto: disfruta sin perder tu progreso", "sugar"),
            9: ("Vuelta a la rutina", "Septiembre: tu reset de otoño", "habits"),
            10: ("Mente clara", "Octubre: cuida tu diálogo interno", "mental"),
            11: ("Calma antes de fiestas", "Noviembre: prepárate para diciembre sin estrés", "anxiety"),
            12: ("Diciembre consciente", "Diciembre: celebra sin que el azúcar decida por ti", "sugar"),
        ]
        let seed = seeds[month] ?? ("Tu mes Camilia", "Un paso pequeño cada día", "habits")
        return ContentSeason(month: month, theme: seed.0, tagline: seed.1, featuredModule: seed.2)
    }
}

/// Banner reutilizable de la temporada del mes (Home y hubs).
struct SeasonBanner: View {
    @ObservedObject private var seasonService = SeasonService.shared

    var body: some View {
        if let season = seasonService.currentSeason {
            HStack(spacing: 10) {
                Image(systemName: season.module?.icon ?? "sparkles")
                    .foregroundStyle(season.module?.color ?? AppTheme.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text(season.theme)
                        .font(.caption.bold())
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(season.tagline)
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                Text("TEMPORADA")
                    .font(.system(size: 9, weight: .heavy))
                    .foregroundStyle(season.module?.color ?? AppTheme.accent)
            }
            .padding(12)
            .background((season.module?.color ?? AppTheme.accent).opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .task { await seasonService.load() }
        }
    }
}
