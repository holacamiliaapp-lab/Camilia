import SwiftUI

struct ChecklistSessionView: View {
    let title: String
    let items: [String]
    let color: Color
    @Binding var checkedItems: Set<Int>

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                Button {
                    if checkedItems.contains(index) {
                        checkedItems.remove(index)
                    } else {
                        checkedItems.insert(index)
                    }
                } label: {
                    HStack {
                        Image(systemName: checkedItems.contains(index) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(checkedItems.contains(index) ? color : AppTheme.textSecondary)
                        Text(item)
                            .font(.subheadline)
                            .strikethrough(checkedItems.contains(index))
                        Spacer()
                    }
                }
                .foregroundStyle(AppTheme.textPrimary)
            }
        }
        .cardStyle()
    }
}
