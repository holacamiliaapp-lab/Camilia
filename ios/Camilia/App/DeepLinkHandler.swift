import SwiftUI

struct DeepLinkHandler: ViewModifier {
    @EnvironmentObject var appState: AppState

    func body(content: Content) -> some View {
        content
            .onOpenURL { url in
                if url.scheme == "camilia" && url.host == "sos" {
                    appState.showSOS = true
                }
            }
    }
}

extension View {
    func handleDeepLinks() -> some View {
        modifier(DeepLinkHandler())
    }
}
