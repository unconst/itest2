import Foundation

enum StartingLocation: Hashable {
    case map
    case redSpawn
    case blueSpawn
    case site(index: Int)
}

extension StartingLocation {
    var displayName: String {
        switch self {
        case .map: return "Map"
        case .redSpawn: return "Red Spawn"
        case .blueSpawn: return "Blue Spawn"
        case .site(let index): return "Location \(index + 1)"
        }
    }
}


