import Foundation
import SwiftUI

enum GameEndReason: String, Hashable, Codable {
    case timeUp
    case dead
    case left
}

struct GameStats: Identifiable, Hashable, Codable {
    let id = UUID()
    let kind: GameKind
    let endReason: GameEndReason
    let elapsedSeconds: Int
    let livesRemaining: Int
    let dateEnded: Date
}


