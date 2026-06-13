import SwiftUI

struct ValidationChecklistView: View {
    @State private var answers: [Bool?] = [nil, nil, nil]

    private let questions = [
        "¿Te dijo qué hacer en los primeros 30 segundos?",
        "¿Hiciste algo tangible (no solo leer)?",
        "Si tuvieras un mal momento, ¿volverías a abrirla?"
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Checklist de ayuda real")
                .font(.headline)
            Text("Después de 3 días usando Camilia, responde con alguien de confianza:")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)

            ForEach(questions.indices, id: \.self) { index in
                VStack(alignment: .leading, spacing: 8) {
                    Text(questions[index])
                        .font(.subheadline)
                    HStack(spacing: 12) {
                        answerButton(index: index, value: true, label: "Sí")
                        answerButton(index: index, value: false, label: "No")
                    }
                }
                .padding(.vertical, 4)
            }

            if answers.allSatisfy({ $0 != nil }) {
                let yesCount = answers.compactMap { $0 }.filter { $0 }.count
                Text(yesCount >= 2
                     ? "Camilia está ayudando. Sigue con tu protocolo diario."
                     : "Cuéntanos qué falta: usa Ajustes → Contactar soporte.")
                    .font(.subheadline.bold())
                    .foregroundStyle(yesCount >= 2 ? AppTheme.primary : AppTheme.accent)
            }
        }
        .cardStyle()
    }

    private func answerButton(index: Int, value: Bool, label: String) -> some View {
        Button {
            answers[index] = value
        } label: {
            Text(label)
                .font(.caption.bold())
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(answers[index] == value ? AppTheme.primary : Color.white)
                .foregroundStyle(answers[index] == value ? .white : AppTheme.textPrimary)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(AppTheme.primary.opacity(0.3), lineWidth: 1))
        }
    }
}
