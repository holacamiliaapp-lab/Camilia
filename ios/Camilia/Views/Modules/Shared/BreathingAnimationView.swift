import SwiftUI

struct BreathingAnimationView: View {
    let color: Color
    @State private var phase: BreathingPhase = .inhale
    @State private var scale: CGFloat = 0.6
    @State private var label = "Inhala"

    enum BreathingPhase {
        case inhale, hold, exhale, pause

        var duration: TimeInterval {
            switch self {
            case .inhale: return 4
            case .hold: return 7
            case .exhale: return 8
            case .pause: return 1
            }
        }

        var next: BreathingPhase {
            switch self {
            case .inhale: return .hold
            case .hold: return .exhale
            case .exhale: return .pause
            case .pause: return .inhale
            }
        }

        var instruction: String {
            switch self {
            case .inhale: return "Inhala"
            case .hold: return "Mantén"
            case .exhale: return "Exhala"
            case .pause: return "Pausa"
            }
        }

        var targetScale: CGFloat {
            switch self {
            case .inhale, .hold: return 1.0
            case .exhale, .pause: return 0.6
            }
        }
    }

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 160, height: 160)
                    .scaleEffect(scale)
                Circle()
                    .stroke(color, lineWidth: 3)
                    .frame(width: 120, height: 120)
                    .scaleEffect(scale)
            }
            Text(label)
                .font(.title3.bold())
                .foregroundStyle(color)
            Text("Respiración 4-7-8")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .onAppear { advancePhase() }
    }

    private func advancePhase() {
        label = phase.instruction
        withAnimation(.easeInOut(duration: phase.duration)) {
            scale = phase.targetScale
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + phase.duration) {
            phase = phase.next
            advancePhase()
        }
    }
}
