import SwiftUI

enum AppTheme {
    static let primary = Color(red: 0.22, green: 0.62, blue: 0.45)
    static let primaryLight = Color(red: 0.85, green: 0.95, blue: 0.90)
    static let accent = Color(red: 0.95, green: 0.55, blue: 0.35)
    static let background = Color(red: 0.98, green: 0.99, blue: 0.97)
    static let cardBackground = Color.white
    static let textPrimary = Color(red: 0.15, green: 0.20, blue: 0.18)
    static let textSecondary = Color(red: 0.45, green: 0.50, blue: 0.48)
    static let sosRed = Color(red: 0.90, green: 0.35, blue: 0.30)
    static let clarityFog = Color(red: 0.75, green: 0.80, blue: 0.78)

    static let cornerRadius: CGFloat = 16
    static let padding: CGFloat = 20
}

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(AppTheme.padding)
            .background(AppTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
            .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
    }
}

extension View {
    func cardStyle() -> some View {
        modifier(CardStyle())
    }
}
