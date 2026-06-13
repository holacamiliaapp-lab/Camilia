import Foundation

struct RemoteChatMessage: Codable, Identifiable {
    let id: UUID
    let role: String
    let content: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, role, content
        case createdAt = "created_at"
    }
}

@MainActor
final class CoachHistoryService {
    static let shared = CoachHistoryService()

    private init() {}

    /// Carga mensajes del coach desde Supabase para un tipo de sesión (módulo).
    func loadMessages(sessionType: String) async -> (messages: [RemoteChatMessage], conversationId: UUID?) {
        guard let userId = AuthService.shared.currentProfile?.id else {
            return ([], nil)
        }

        struct ConversationRow: Codable {
            let id: UUID
        }

        let conversations: [ConversationRow] = (try? await AuthService.shared.client
            .from("conversations")
            .select("id")
            .eq("user_id", value: userId.uuidString)
            .eq("session_type", value: sessionType)
            .order("updated_at", ascending: false)
            .limit(1)
            .execute()
            .value) ?? []

        guard let conversationId = conversations.first?.id else {
            return ([], nil)
        }

        let messages: [RemoteChatMessage] = (try? await AuthService.shared.client
            .from("messages")
            .select("id, role, content, created_at")
            .eq("conversation_id", value: conversationId.uuidString)
            .order("created_at", ascending: true)
            .limit(40)
            .execute()
            .value) ?? []

        return (messages, conversationId)
    }
}
