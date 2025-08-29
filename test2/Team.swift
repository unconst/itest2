import SwiftUI

enum Team: String, CaseIterable, Hashable {
    case red = "Red"
    case blue = "Blue"

    var color: Color {
        switch self {
        case .red: return .red
        case .blue: return .blue
        }
    }
}


