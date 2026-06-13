import SwiftUI

struct JournalPromptsView: View {
    let prompts: [String]
    let color: Color
    @Binding var entries: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Diario")
                .font(.headline)
            ForEach(Array(prompts.enumerated()), id: \.offset) { index, prompt in
                VStack(alignment: .leading, spacing: 6) {
                    Text(prompt)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                    TextField("Escribe aquí...", text: binding(for: index), axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(2...5)
                }
            }
        }
        .cardStyle()
        .onAppear {
            if entries.count < prompts.count {
                entries.append(contentsOf: Array(repeating: "", count: prompts.count - entries.count))
            }
        }
    }

    private func binding(for index: Int) -> Binding<String> {
        Binding(
            get: { index < entries.count ? entries[index] : "" },
            set: { newValue in
                while entries.count <= index { entries.append("") }
                entries[index] = newValue
            }
        )
    }
}
