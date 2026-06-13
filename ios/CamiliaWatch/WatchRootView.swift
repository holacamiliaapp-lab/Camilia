import SwiftUI

struct WatchRootView: View {
    @EnvironmentObject var connectivity: WatchConnectivityManager
    @State private var selectedTab = 0
    @State private var breathing = false

    var body: some View {
        TabView(selection: $selectedTab) {
            homeTab.tag(0)
            checkInTab.tag(1)
            sosTab.tag(2)
        }
    }

    private var homeTab: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: "leaf.fill")
                    .foregroundStyle(.green)
                Text("Camilia")
                    .font(.caption.bold())
                Spacer()
                Text("\(connectivity.streak)d")
                    .font(.title3.bold())
                    .foregroundStyle(.green)
            }
            Text(connectivity.insight)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.leading)
                .lineLimit(3)
        }
        .padding(.horizontal, 4)
    }

    private var checkInTab: some View {
        VStack(spacing: 6) {
            Text("¿Cómo vas?")
                .font(.caption.bold())
            ForEach(DailyCheckIn.allCases) { checkIn in
                Button(checkIn.label) {
                    connectivity.sendCheckIn(checkIn.rawValue)
                }
                .buttonStyle(.borderedProminent)
                .tint(checkIn == .good ? .green : checkIn == .regular ? .orange : .red)
            }
        }
    }

    private var sosTab: some View {
        VStack(spacing: 10) {
            if breathing {
                Text("Respira…")
                    .font(.caption)
                ProgressView()
                Button("Parar") { breathing = false }
            } else {
                Button {
                    connectivity.sendSOS()
                    breathing = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 60) {
                        breathing = false
                    }
                } label: {
                    Label("SOS", systemImage: "exclamationmark.triangle.fill")
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                Text("Abre SOS en el iPhone")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

enum DailyCheckIn: String, CaseIterable, Identifiable {
    case good = "bien"
    case regular = "regular"
    case hard = "difícil"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .good: return "Bien"
        case .regular: return "Regular"
        case .hard: return "Difícil"
        }
    }
}
