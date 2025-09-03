import Foundation
import CoreLocation

enum GameKind: String, Hashable, Codable {
    case battleRoyal = "Battle Royal"
    case domination = "Domination"
}

enum GameDetails: Hashable, Codable {
    case battleRoyal(speed: Int, spawnTime: Int, startTime: Int, gameTimeMinutes: Int, map: GameMap?)
    case domination(locations: Int, spawnTime: Int, startTime: Int, gameTimeMinutes: Int, map: GameMap?, redSpawn: GameMap?, blueSpawn: GameMap?, sites: [GameMap?])

    private enum CodingKeys: String, CodingKey {
        case type
        case speed, spawnTime, startTime, gameTimeMinutes, map
        case locations, redSpawn, blueSpawn, sites
    }

    private enum CaseType: String, Codable {
        case battleRoyal
        case domination
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(CaseType.self, forKey: .type)
        switch type {
        case .battleRoyal:
            let speed = try container.decode(Int.self, forKey: .speed)
            let spawnTime = try container.decode(Int.self, forKey: .spawnTime)
            let startTime = (try? container.decode(Int.self, forKey: .startTime)) ?? 0
            let gameTimeMinutes = try container.decode(Int.self, forKey: .gameTimeMinutes)
            let map = try container.decodeIfPresent(GameMap.self, forKey: .map)
            self = .battleRoyal(speed: speed, spawnTime: spawnTime, startTime: startTime, gameTimeMinutes: gameTimeMinutes, map: map)
        case .domination:
            let locations = try container.decode(Int.self, forKey: .locations)
            let spawnTime = try container.decode(Int.self, forKey: .spawnTime)
            let startTime = (try? container.decode(Int.self, forKey: .startTime)) ?? 0
            let gameTimeMinutes = try container.decode(Int.self, forKey: .gameTimeMinutes)
            let map = try container.decodeIfPresent(GameMap.self, forKey: .map)
            let redSpawn = try container.decodeIfPresent(GameMap.self, forKey: .redSpawn)
            let blueSpawn = try container.decodeIfPresent(GameMap.self, forKey: .blueSpawn)
            let sites = try container.decodeIfPresent([GameMap?].self, forKey: .sites) ?? []
            self = .domination(locations: locations, spawnTime: spawnTime, startTime: startTime, gameTimeMinutes: gameTimeMinutes, map: map, redSpawn: redSpawn, blueSpawn: blueSpawn, sites: sites)
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case let .battleRoyal(speed, spawnTime, startTime, gameTimeMinutes, map):
            try container.encode(CaseType.battleRoyal, forKey: .type)
            try container.encode(speed, forKey: .speed)
            try container.encode(spawnTime, forKey: .spawnTime)
            try container.encode(startTime, forKey: .startTime)
            try container.encode(gameTimeMinutes, forKey: .gameTimeMinutes)
            try container.encodeIfPresent(map, forKey: .map)
        case let .domination(locations, spawnTime, startTime, gameTimeMinutes, map, redSpawn, blueSpawn, sites):
            try container.encode(CaseType.domination, forKey: .type)
            try container.encode(locations, forKey: .locations)
            try container.encode(spawnTime, forKey: .spawnTime)
            try container.encode(startTime, forKey: .startTime)
            try container.encode(gameTimeMinutes, forKey: .gameTimeMinutes)
            try container.encodeIfPresent(map, forKey: .map)
            try container.encodeIfPresent(redSpawn, forKey: .redSpawn)
            try container.encodeIfPresent(blueSpawn, forKey: .blueSpawn)
            try container.encode(sites, forKey: .sites)
        }
    }
}

struct Game: Identifiable, Hashable, Codable {
    let id = UUID()
    let kind: GameKind
    let details: GameDetails
}

struct GameMap: Hashable, Equatable, Codable {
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


