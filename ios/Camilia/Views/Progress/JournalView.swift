import SwiftUI

struct JournalEntry: Identifiable {
    let id: UUID
    let title: String
    let body: String
    let date: Date
    let module: String
}

struct JournalView: View {
    @State private var entries: [JournalEntry] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Mi diario")
                .font(.headline)

            if entries.isEmpty {
                Text("Tus reflexiones de sesiones aparecerán aquí cuando escribas en ejercicios de salud mental o completes sesiones.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            } else {
                ForEach(entries) { entry in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(entry.title)
                                .font(.subheadline.bold())
                            Spacer()
                            Text(entry.date, style: .date)
                                .font(.caption2)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        Text(entry.body)
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                            .lineLimit(4)
                    }
                    .padding(12)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
        }
        .cardStyle()
        .task { await loadEntries() }
    }

    private func loadEntries() async {
        guard let userId = AuthService.shared.currentProfile?.id else { return }

        struct SessionLogRow: Decodable {
            let id: UUID
            let progress: [String: JSONValue]?
            let createdAt: Date?

            enum CodingKeys: String, CodingKey {
                case id, progress
                case createdAt = "created_at"
            }
        }

        let logs: [SessionLogRow] = (try? await AuthService.shared.client
            .from("session_logs")
            .select()
            .eq("user_id", value: userId.uuidString)
            .order("created_at", ascending: false)
            .limit(20)
            .execute()
            .value) ?? []

        entries = logs.compactMap { log in
            guard let progress = log.progress else { return nil }
            let journal = stringValue(progress["journal"]) ?? stringValue(progress["thought"]) ?? stringValue(progress["alternative"])
            guard let body = journal, !body.isEmpty else { return nil }
            return JournalEntry(
                id: log.id,
                title: progress["thought"] != nil ? "Ejercicio CBT" : "Reflexión",
                body: body,
                date: log.createdAt ?? Date(),
                module: "mental"
            )
        }
    }

    private func stringValue(_ value: JSONValue?) -> String? {
        guard let value else { return nil }
        if case .string(let s) = value { return s }
        return nil
    }
}
