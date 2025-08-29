import Foundation
import CoreLocation

enum GameKind: String, Hashable {
    case battleRoyal = "Battle Royal"
    case domination = "Domination"
}

enum GameDetails: Hashable {
    case battleRoyal(speed: Int, spawnTime: Int, gameTimeMinutes: Int, map: GameMap?)
    case domination(locations: Int, spawnTime: Int, gameTimeMinutes: Int, map: GameMap?, redSpawn: GameMap?, blueSpawn: GameMap?, sites: [GameMap?])
}

struct Game: Identifiable, Hashable {
    let id = UUID()
    let kind: GameKind
    let details: GameDetails
}

struct GameMap: Hashable, Equatable {
    let center: CLLocationCoordinate2D
    let perimeter: CLLocationCoordinate2D

    static func == (lhs: GameMap, rhs: GameMap) -> Bool {
        lhs.center.latitude == rhs.center.latitude &&
        lhs.center.longitude == rhs.center.longitude &&
        lhs.perimeter.latitude == rhs.perimeter.latitude &&
        lhs.perimeter.longitude == rhs.perimeter.longitude
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(center.latitude)
        hasher.combine(center.longitude)
        hasher.combine(perimeter.latitude)
        hasher.combine(perimeter.longitude)
    }
}


