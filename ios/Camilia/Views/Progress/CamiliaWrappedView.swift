import SwiftUI

struct WrappedStats {
    let cravingsOvercome: Int
    let cravingsTotal: Int
    let sessionsCompleted: Int
    let currentStreak: Int
    let strongestHour: String?
    let sugarGramsAvoided: Int
}

@MainActor
final class WrappedStatsService: ObservableObject {
    static let shared = WrappedStatsService()

    @Published var stats: WrappedStats?
    @Published var isLoading = false

    private init() {}

    func loadWeeklyStats() async {
        guard let userId = AuthService.shared.currentProfile?.id else { return }
        isLoading = true
        defer { isLoading = false }

        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        let formatter = ISO8601DateFormatter()
        let since = formatter.string(from: weekAgo)

        struct CravingRow: Decodable {
            let outcome: String?
            let loggedAt: Date
            enum CodingKeys: String, CodingKey {
                case outcome
                case loggedAt = "logged_at"
            }
        }
        struct SessionRow: Decodable {
            let completedAt: Date?
            enum CodingKeys: String, CodingKey {
                case completedAt = "completed_at"
            }
        }
        struct FoodRow: Decodable {
            let sugarGrams: Double?
            enum CodingKeys: String, CodingKey {
                case sugarGrams = "sugar_grams"
            }
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        async let cravingsTask: [CravingRow] = (try? AuthService.shared.client
            .from("craving_logs")
            .select("outcome, logged_at")
            .eq("user_id", value: userId.uuidString)
            .gte("logged_at", value: since)
            .execute()
            .value) ?? []
        async let sessionsTask: [SessionRow] = (try? AuthService.shared.client
            .from("session_logs")
            .select("completed_at")
            .eq("user_id", value: userId.uuidString)
            .gte("created_at", value: since)
            .execute()
            .value) ?? []
        async let foodTask: [FoodRow] = (try? AuthService.shared.client
            .from("food_logs")
            .select("sugar_grams")
            .eq("user_id", value: userId.uuidString)
            .gte("logged_at", value: since)
            .execute()
            .value) ?? []

        let (cravings, sessions, food) = await (cravingsTask, sessionsTask, foodTask)

        let overcome = cravings.filter { $0.outcome == "overcome" }
        var hourCounts: [Int: Int] = [:]
        for c in overcome {
            let hour = Calendar.current.component(.hour, from: c.loggedAt)
            hourCounts[hour, default: 0] += 1
        }
        let topHour = hourCounts.max { $0.value < $1.value }?.key

        // ~15g de azúcar evitada por antojo superado (estimación editorial, no claim médico)
        let avoided = overcome.count * 15 + Int(food.compactMap(\.sugarGrams).filter { $0 < 5 }.count * 5)

        stats = WrappedStats(
            cravingsOvercome: overcome.count,
            cravingsTotal: cravings.count,
            sessionsCompleted: sessions.filter { $0.completedAt != nil }.count,
            currentStreak: AuthService.shared.currentProfile?.currentStreak ?? 0,
            strongestHour: topHour.map { "\($0):00" },
            sugarGramsAvoided: avoided
        )
    }
}

struct CamiliaWrappedView: View {
    @ObservedObject private var statsService = WrappedStatsService.shared
    @Environment(\.dismiss) private var dismiss
    @State private var shareImage: Image?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let stats = statsService.stats {
                        wrappedCard(stats)

                        if let shareImage {
                            ShareLink(
                                item: shareImage,
                                preview: SharePreview("Mi semana Camilia", image: shareImage)
                            ) {
                                Label("Compartir mi semana", systemImage: "square.and.arrow.up")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(AppTheme.primary)
                                    .foregroundStyle(.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                    } else if statsService.isLoading {
                        ProgressView("Preparando tu semana...")
                            .padding(.top, 80)
                    }
                }
                .padding(AppTheme.padding)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Tu semana Camilia")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .task {
                await statsService.loadWeeklyStats()
                renderShareImage()
            }
        }
    }

    private func wrappedCard(_ stats: WrappedStats) -> some View {
        WrappedCardContent(stats: stats)
    }

    private func renderShareImage() {
        guard let stats = statsService.stats else { return }
        let renderer = ImageRenderer(content: WrappedCardContent(stats: stats).frame(width: 360))
        renderer.scale = 3
        if let uiImage = renderer.uiImage {
            shareImage = Image(uiImage: uiImage)
        }
    }
}

private struct WrappedCardContent: View {
    let stats: WrappedStats

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 4) {
                Text("MI SEMANA")
                    .font(.caption.bold())
                    .tracking(3)
                    .foregroundStyle(.white.opacity(0.7))
                Text("Camilia")
                    .font(.system(size: 36, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
            }
            .padding(.top, 28)

            VStack(spacing: 18) {
                statRow(value: "\(stats.cravingsOvercome)", label: "antojos surfeados", icon: "figure.surfing")
                statRow(value: "\(stats.currentStreak)", label: "días de racha", icon: "flame.fill")
                statRow(value: "\(stats.sessionsCompleted)", label: "sesiones completadas", icon: "checkmark.seal.fill")
                if stats.sugarGramsAvoided > 0 {
                    statRow(value: "~\(stats.sugarGramsAvoided)g", label: "de azúcar evitada", icon: "leaf.fill")
                }
                if let hour = stats.strongestHour {
                    statRow(value: hour, label: "tu hora más fuerte", icon: "bolt.fill")
                }
            }
            .padding(.horizontal, 24)

            Text("camilia.app")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.5))
                .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [AppTheme.primary, Color(red: 0.45, green: 0.25, blue: 0.65)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private func statRow(value: String, label: String, icon: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.white.opacity(0.9))
                .frame(width: 32)
            Text(value)
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.85))
            Spacer()
        }
    }
}
