import Foundation

@MainActor
final class ClaudeService: ObservableObject {
    static let shared = ClaudeService()

    @Published var isLoading = false
    @Published var errorMessage: String?

    private init() {}

    func sendMessage(
        _ message: String,
        conversationId: String? = nil,
        sessionType: String = "coach",
        module: WellnessModule? = nil
    ) async throws -> ChatResponse {
        isLoading = true
        defer { isLoading = false }

        guard let token = await AuthService.shared.accessToken else {
            throw ClaudeError.notAuthenticated
        }

        var request = URLRequest(url: SupabaseConfig.functionsURL.appendingPathComponent("claude-chat"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        var body: [String: Any] = ["message": message, "sessionType": sessionType]
        if let conversationId { body["conversationId"] = conversationId }
        if let module { body["module"] = module.rawValue }

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw ClaudeError.invalidResponse
        }

        if http.statusCode == 429 {
            throw ClaudeError.limitReached
        }

        if http.statusCode != 200 {
            let errorBody = try? JSONDecoder().decode([String: String].self, from: data)
            throw ClaudeError.apiError(errorBody?["error"] ?? "Error desconocido")
        }

        return try JSONDecoder().decode(ChatResponse.self, from: data)
    }

    func generateFingerprint(
        answers: OnboardingAnswers,
        healthConditions: [String] = []
    ) async throws -> FingerprintData {
        isLoading = true
        defer { isLoading = false }

        guard let token = await AuthService.shared.accessToken else {
            throw ClaudeError.notAuthenticated
        }

        var request = URLRequest(url: SupabaseConfig.functionsURL.appendingPathComponent("generate-fingerprint"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let answersDict = try JSONSerialization.jsonObject(with: encoder.encode(answers)) as? [String: Any]

        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "answers": answersDict ?? [:],
            "preferredTone": answers.supportStyle,
            "healthConditions": healthConditions
        ])

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw ClaudeError.apiError("Error generando perfil")
        }

        let result = try JSONDecoder().decode(SugarFingerprintResponse.self, from: data)
        return result.fingerprint
    }

    func generateHealthProfile(conditions: [String], details: [String: String]) async throws -> HealthProfile {
        guard let token = await AuthService.shared.accessToken else {
            throw ClaudeError.notAuthenticated
        }

        var request = URLRequest(url: SupabaseConfig.functionsURL.appendingPathComponent("generate-health-profile"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "conditions": conditions,
            "details": details
        ])

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw ClaudeError.apiError("Error generando perfil de salud")
        }

        let result = try JSONDecoder().decode(HealthProfileResponse.self, from: data)
        return HealthProfile(
            conditions: result.profile.conditions,
            details: result.profile.details,
            dietaryFlags: result.profile.dietaryFlags,
            coachDossier: result.profile.coachDossier
        )
    }

    func generateModuleProfile(
        module: WellnessModule,
        answers: OnboardingAnswers,
        healthConditions: [String]
    ) async throws -> ModuleProfileData {
        guard let token = await AuthService.shared.accessToken else {
            throw ClaudeError.notAuthenticated
        }

        var request = URLRequest(url: SupabaseConfig.functionsURL.appendingPathComponent("generate-module-profile"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let answersDict = try JSONSerialization.jsonObject(with: encoder.encode(answers)) as? [String: Any]

        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "module": module.rawValue,
            "answers": answersDict ?? [:],
            "healthConditions": healthConditions
        ])

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw ClaudeError.apiError("Error generando perfil del módulo")
        }

        let result = try JSONDecoder().decode(ModuleProfileResponse.self, from: data)
        return result.profile
    }

    func analyzeFood(text: String? = nil, barcode: String? = nil, imageBase64: String? = nil, scanType: String) async throws -> FoodAnalysis {
        isLoading = true
        defer { isLoading = false }

        guard let token = await AuthService.shared.accessToken else {
            throw ClaudeError.notAuthenticated
        }

        var request = URLRequest(url: SupabaseConfig.functionsURL.appendingPathComponent("analyze-food"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        var body: [String: Any] = ["scanType": scanType]
        if let text { body["text"] = text }
        if let barcode { body["barcode"] = barcode }
        if let imageBase64 { body["imageBase64"] = imageBase64 }

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw ClaudeError.invalidResponse
        }

        if http.statusCode == 403 {
            throw ClaudeError.premiumRequired
        }

        if http.statusCode != 200 {
            throw ClaudeError.apiError("Error analizando alimento")
        }

        let result = try JSONDecoder().decode(FoodAnalysisResponse.self, from: data)
        return result.analysis
    }

    func analyzeShelf(imageBase64: String) async throws -> ShelfAnalysis {
        isLoading = true
        defer { isLoading = false }

        guard let token = await AuthService.shared.accessToken else {
            throw ClaudeError.notAuthenticated
        }

        var request = URLRequest(url: SupabaseConfig.functionsURL.appendingPathComponent("analyze-food"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "scanType": "shelf",
            "imageBase64": imageBase64
        ])

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw ClaudeError.invalidResponse
        }
        if http.statusCode == 403 {
            throw ClaudeError.premiumRequired
        }
        if http.statusCode != 200 {
            throw ClaudeError.apiError("Error analizando la estantería")
        }

        return try JSONDecoder().decode(ShelfAnalysisResponse.self, from: data).shelf
    }

    func generateHealthInsight(
        sleepHours: Double?,
        steps: Int?,
        exerciseMinutes: Int? = nil,
        recentWorkout: String? = nil,
        cravingsCount: Int
    ) async throws -> String {
        let prompt = """
        Analiza estos datos de salud del usuario y genera UN insight breve (2 frases):
        - Sueño: \(sleepHours.map { String(format: "%.1f horas", $0) } ?? "no disponible")
        - Pasos: \(steps.map { "\($0)" } ?? "no disponible")
        - Minutos de ejercicio hoy: \(exerciseMinutes.map { "\($0)" } ?? "no disponible")
        - Último entreno: \(recentWorkout ?? "no disponible")
        - Antojos esta semana: \(cravingsCount)
        Si hay datos de gym, menciona recuperación o adherencia. Si no, correlación con antojos de azúcar.
        Responde en español, tono compasivo.
        """

        let session = recentWorkout != nil || (exerciseMinutes ?? 0) > 0 ? "fitness" : "coach"
        let response = try await sendMessage(prompt, sessionType: session)
        return response.reply
    }
}

enum ClaudeError: LocalizedError {
    case notAuthenticated
    case invalidResponse
    case limitReached
    case premiumRequired
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .notAuthenticated: return "Debes iniciar sesión"
        case .invalidResponse: return "Respuesta inválida del servidor"
        case .limitReached: return "Has alcanzado el límite diario. Actualiza a Premium."
        case .premiumRequired: return "Esta función requiere Premium"
        case .apiError(let msg): return msg
        }
    }
}
