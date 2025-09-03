import SwiftUI

struct AfterGameView: View {
    let stats: GameStats
    let game: Game?

    var body: some View {
        List {
            Section("Summary") {
                HStack {
                    Text("Mode")
                    Spacer()
                    Text(stats.kind.rawValue)
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Text("Ended")
                    Spacer()
                    Text(stats.endReason.rawValue.capitalized)
                        .foregroundStyle(color(for: stats.endReason))
                }
                HStack {
                    Text("Elapsed")
                    Spacer()
                    Text(timeString(stats.elapsedSeconds))
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Text("Lives Left")
                    Spacer()
                    Text("\(stats.livesRemaining)")
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Text("Finished At")
                    Spacer()
                    Text(stats.dateEnded.formatted(date: .abbreviated, time: .shortened))
                        .foregroundStyle(.secondary)
                }
            }
            if let g = game {
                Section("Game") {
                    Text(g.kind.rawValue)
                }
            }
        }
        .navigationTitle("After Game")
    }

    private func timeString(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%02d:%02d", m, s)
    }

    private func color(for r: GameEndReason) -> Color {
        switch r {
        case .timeUp: return .orange
        case .dead: return .red
        case .left: return .gray
        }
    }
}

#Preview {
    NavigationStack {
        AfterGameView(
            stats: GameStats(kind: .battleRoyal, endReason: .timeUp, elapsedSeconds: 321, livesRemaining: 0, dateEnded: Date()),
            game: nil
        )
    }
}


