import Foundation

enum PlayerState: Hashable {
    case spawning
    case alive
    case outOfBounds
    case dead
}

extension PlayerState {
    var displayName: String {
        switch self {
        case .spawning: return "Spawning"
        case .alive: return "Alive"
        case .outOfBounds: return "Out of Bounds"
        case .dead: return "Dead"
        }
    }
}


