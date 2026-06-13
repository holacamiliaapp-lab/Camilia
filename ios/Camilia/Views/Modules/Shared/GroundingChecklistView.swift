import SwiftUI

struct GroundingChecklistView: View {
    let color: Color
    @Binding var checkedSteps: Set<Int>

    private let steps = [
        "5 cosas que ves",
        "4 cosas que tocas",
        "3 cosas que escuchas",
        "2 cosas que hueles",
        "1 cosa que saboreas"
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("5-4-3-2-1")
                .font(.headline)
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                Button {
                    if checkedSteps.contains(index) {
                        checkedSteps.remove(index)
                    } else {
                        checkedSteps.insert(index)
                    }
                } label: {
                    HStack {
                        Image(systemName: checkedSteps.contains(index) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(checkedSteps.contains(index) ? color : AppTheme.textSecondary)
                        Text(step)
                            .font(.subheadline)
                            .strikethrough(checkedSteps.contains(index))
                        Spacer()
                    }
                }
                .foregroundStyle(AppTheme.textPrimary)
            }
        }
        .cardStyle()
    }
}
