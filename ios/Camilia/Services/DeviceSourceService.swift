import Foundation

enum HealthDeviceKey: String, CaseIterable, Identifiable, Codable {
    case whoop
    case oura
    case garmin
    case dexcom
    case libre
    case appleWatch = "apple_watch"
    case fitbit
    case appleHealth = "apple_health"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .whoop: return "Whoop"
        case .oura: return "Oura Ring"
        case .garmin: return "Garmin"
        case .dexcom: return "Dexcom CGM"
        case .libre: return "FreeStyle Libre"
        case .appleWatch: return "Apple Watch"
        case .fitbit: return "Fitbit"
        case .appleHealth: return "Apple Health"
        }
    }

    var icon: String {
        switch self {
        case .whoop: return "bolt.heart.fill"
        case .oura: return "circle.circle.fill"
        case .garmin: return "figure.run"
        case .dexcom, .libre: return "drop.fill"
        case .appleWatch: return "applewatch"
        case .fitbit: return "heart.fill"
        case .appleHealth: return "heart.text.square.fill"
        }
    }

    var setupSteps: [String] {
        switch self {
        case .whoop:
            return [
                "Abre la app Whoop → Menú → Integraciones",
                "Activa Apple Health",
                "Habilita Sueño, Frecuencia cardíaca y Entrenamientos",
                "Vuelve a Camilia y pulsa Verificar conexión"
            ]
        case .oura:
            return [
                "Abre Oura → Perfil → Configuración → Compartir datos",
                "Activa Apple Health",
                "Habilita Sueño, Actividad y Frecuencia cardíaca",
                "Pulsa Verificar conexión en Camilia"
            ]
        case .garmin:
            return [
                "Abre Garmin Connect → Configuración → Salud de Apple",
                "Activa todas las categorías relevantes",
                "Espera unos minutos a que sincronice",
                "Pulsa Verificar conexión en Camilia"
            ]
        case .dexcom:
            return [
                "Abre Dexcom → Configuración → Apple Health",
                "Activa Glucosa en sangre",
                "Asegúrate de que el sensor esté activo",
                "Pulsa Verificar conexión en Camilia"
            ]
        case .libre:
            return [
                "Abre LibreLink → Menú → Conexiones → Apple Health",
                "Activa Glucosa en sangre",
                "Escanea tu sensor como de costumbre",
                "Pulsa Verificar conexión en Camilia"
            ]
        case .appleWatch:
            return [
                "Usa tu Apple Watch con Salud activada",
                "Camilia lee los datos desde Apple Health en tu iPhone",
                "Instala Camilia en el Watch para check-in y SOS en muñeca"
            ]
        case .fitbit:
            return [
                "Abre Fitbit → Perfil → Configuración avanzada",
                "Activa Apple Health Sync",
                "Habilita Sueño y Actividad",
                "Pulsa Verificar conexión en Camilia"
            ]
        case .appleHealth:
            return [
                "Camilia usa Apple Health como centro de datos",
                "Conecta tus apps de wearables a Salud",
                "Camilia detectará automáticamente las fuentes activas"
            ]
        }
    }

    static func match(bundleId: String, sourceName: String) -> HealthDeviceKey? {
        let bundle = bundleId.lowercased()
        let name = sourceName.lowercased()
        if bundle.contains("whoop") || name.contains("whoop") { return .whoop }
        if bundle.contains("ouraring") || bundle.contains("oura") || name.contains("oura") { return .oura }
        if bundle.contains("garmin") || name.contains("garmin") { return .garmin }
        if bundle.contains("dexcom") || name.contains("dexcom") { return .dexcom }
        if bundle.contains("libre") || bundle.contains("freestyle") || name.contains("libre") { return .libre }
        if bundle.contains("fitbit") || name.contains("fitbit") { return .fitbit }
        if bundle.contains("watch") || name.contains("apple watch") { return .appleWatch }
        return nil
    }
}

struct DetectedHealthSource: Identifiable, Codable, Equatable {
    let id: String
    let sourceKey: String
    let displayName: String
    var bundleId: String?
    var lastSeenAt: Date
    var metricsAvailable: [String]

    var deviceKey: HealthDeviceKey? {
        HealthDeviceKey(rawValue: sourceKey)
    }

    var isConnected: Bool {
        lastSeenAt.timeIntervalSinceNow > -48 * 3600
    }

    var statusLabel: String {
        isConnected ? "Conectado" : "Sin datos recientes"
    }
}

@MainActor
final class DeviceSourceService: ObservableObject {
    static let shared = DeviceSourceService()

    @Published private(set) var detectedSources: [DetectedHealthSource] = []
    @Published private(set) var isSyncing = false
    @Published private(set) var lastSyncError: String?

    private init() {}

    func updateFromSamples(bundleId: String, sourceName: String, metric: String, date: Date) {
        guard let key = HealthDeviceKey.match(bundleId: bundleId, sourceName: sourceName) else { return }
        upsertLocal(key: key, bundleId: bundleId.isEmpty ? nil : bundleId, metric: metric, date: date)
    }

    func upsertFromHealthKit(sources: [DetectedHealthSource]) {
        for incoming in sources {
            if let index = detectedSources.firstIndex(where: { $0.sourceKey == incoming.sourceKey }) {
                var existing = detectedSources[index]
                if incoming.lastSeenAt > existing.lastSeenAt {
                    existing.lastSeenAt = incoming.lastSeenAt
                }
                let merged = Set(existing.metricsAvailable + incoming.metricsAvailable)
                existing.metricsAvailable = Array(merged).sorted()
                detectedSources[index] = existing
            } else {
                detectedSources.append(incoming)
            }
        }
        detectedSources.sort { $0.displayName < $1.displayName }
        persistLocal()
    }

    func connectionStatus(for key: HealthDeviceKey) -> ConnectionStatus {
        if let source = detectedSources.first(where: { $0.sourceKey == key.rawValue }) {
            return source.isConnected ? .connected : .stale
        }
        return .pending
    }

    var connectedDeviceNames: String {
        let names = detectedSources.filter(\.isConnected).map(\.displayName)
        if names.isEmpty { return "Sin dispositivos detectados" }
        return names.joined(separator: " + ")
    }

    var primaryCGMSource: DetectedHealthSource? {
        detectedSources.first { ($0.sourceKey == HealthDeviceKey.dexcom.rawValue || $0.sourceKey == HealthDeviceKey.libre.rawValue) && $0.isConnected }
            ?? detectedSources.first { $0.sourceKey == HealthDeviceKey.dexcom.rawValue || $0.sourceKey == HealthDeviceKey.libre.rawValue }
    }

    var cgmDisconnectedOver48h: Bool {
        let cgmKeys = [HealthDeviceKey.dexcom.rawValue, HealthDeviceKey.libre.rawValue]
        guard detectedSources.contains(where: { cgmKeys.contains($0.sourceKey) }) else { return false }
        return primaryCGMSource == nil || !(primaryCGMSource?.isConnected ?? false)
    }

    func syncToSupabase() async {
        guard let userId = AuthService.shared.currentProfile?.id,
              let token = await AuthService.shared.accessToken else { return }
        isSyncing = true
        lastSyncError = nil
        defer { isSyncing = false }

        let payload: [[String: Any]] = detectedSources.map { source in
            [
                "user_id": userId.uuidString,
                "source_key": source.sourceKey,
                "display_name": source.displayName,
                "bundle_id": source.bundleId as Any,
                "last_seen_at": ISO8601DateFormatter().string(from: source.lastSeenAt),
                "metrics_available": source.metricsAvailable
            ]
        }

        guard !payload.isEmpty else { return }

        var components = URLComponents(url: SupabaseConfig.url.appendingPathComponent("rest/v1/health_device_sources"), resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "on_conflict", value: "user_id,source_key")]
        var request = URLRequest(url: components.url!)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("resolution=merge-duplicates", forHTTPHeaderField: "Prefer")
        request.httpBody = try? JSONSerialization.data(withJSONObject: payload)

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
                lastSyncError = "Error al guardar dispositivos (\(http.statusCode))"
            }
        } catch {
            lastSyncError = error.localizedDescription
        }
    }

    func loadFromSupabase() async {
        guard let token = await AuthService.shared.accessToken else { return }
        var components = URLComponents(url: SupabaseConfig.url.appendingPathComponent("rest/v1/health_device_sources"), resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "select", value: "source_key,display_name,bundle_id,last_seen_at,metrics_available"),
            URLQueryItem(name: "order", value: "last_seen_at.desc")
        ]
        var request = URLRequest(url: components.url!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")

        guard let (data, _) = try? await URLSession.shared.data(for: request),
              let rows = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return }

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let fallback = ISO8601DateFormatter()

        for row in rows {
            guard let key = row["source_key"] as? String,
                  let name = row["display_name"] as? String else { continue }
            let seenRaw = row["last_seen_at"] as? String ?? ""
            let seen = formatter.date(from: seenRaw) ?? fallback.date(from: seenRaw) ?? Date.distantPast
            let metrics = row["metrics_available"] as? [String] ?? []
            let bundle = row["bundle_id"] as? String
            upsertLocal(key: HealthDeviceKey(rawValue: key) ?? .appleHealth, bundleId: bundle, metrics: metrics, date: seen)
        }
    }

    private func upsertLocal(key: HealthDeviceKey, bundleId: String?, metric: String, date: Date) {
        upsertLocal(key: key, bundleId: bundleId, metrics: [metric], date: date)
    }

    private func upsertLocal(key: HealthDeviceKey, bundleId: String?, metrics: [String], date: Date) {
        if let index = detectedSources.firstIndex(where: { $0.sourceKey == key.rawValue }) {
            var existing = detectedSources[index]
            if date > existing.lastSeenAt { existing.lastSeenAt = date }
            existing.metricsAvailable = Array(Set(existing.metricsAvailable + metrics)).sorted()
            if let bundleId, !bundleId.isEmpty { existing.bundleId = bundleId }
            detectedSources[index] = existing
        } else {
            detectedSources.append(DetectedHealthSource(
                id: key.rawValue,
                sourceKey: key.rawValue,
                displayName: key.displayName,
                bundleId: bundleId,
                lastSeenAt: date,
                metricsAvailable: metrics
            ))
        }
        persistLocal()
    }

    private func persistLocal() {
        if let data = try? JSONEncoder().encode(detectedSources) {
            UserDefaults.standard.set(data, forKey: "detected_health_sources")
        }
    }

    func restoreLocal() {
        guard let data = UserDefaults.standard.data(forKey: "detected_health_sources"),
              let saved = try? JSONDecoder().decode([DetectedHealthSource].self, from: data) else { return }
        detectedSources = saved
    }

    #if DEBUG
    /// Inyecta Whoop ficticio para probar waitlist en Simulador (sin Apple Health real).
    func injectWhoopForQA() {
        upsertFromHealthKit(sources: [
            DetectedHealthSource(
                id: HealthDeviceKey.whoop.rawValue,
                sourceKey: HealthDeviceKey.whoop.rawValue,
                displayName: HealthDeviceKey.whoop.displayName,
                bundleId: "com.whoop.iphone",
                lastSeenAt: Date(),
                metricsAvailable: ["sleep", "hrv", "workout"]
            )
        ])
    }
    #endif

    enum ConnectionStatus {
        case connected
        case stale
        case pending

        var label: String {
            switch self {
            case .connected: return "Conectado"
            case .stale: return "Sin datos recientes"
            case .pending: return "Pendiente"
            }
        }
    }
}
