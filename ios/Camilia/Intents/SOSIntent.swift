import AppIntents
import SwiftUI

struct OpenSOSIntent: AppIntent {
    static var title: LocalizedStringResource = "Necesito ayuda ahora"
    static var description = IntentDescription("Abre el modo SOS de Camilia para recibir ayuda inmediata.")
    static var openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        SharedDataStore.triggerSOS()
        return .result()
    }
}

struct CamiliaShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenSOSIntent(),
            phrases: [
                "Necesito ayuda ahora en \(.applicationName)",
                "Modo SOS en \(.applicationName)",
                "Ayuda con antojo en \(.applicationName)"
            ],
            shortTitle: "SOS Camilia",
            systemImageName: "exclamationmark.triangle.fill"
        )
    }
}
