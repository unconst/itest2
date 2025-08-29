import Foundation

enum AppLogLevel: String {
    case info = "INFO"
    case debug = "DEBUG"
    case warn = "WARN"
    case error = "ERROR"
}

struct AppLogger {
    static var isDebugEnabled: Bool = true

    static func log(_ level: AppLogLevel = .info, _ message: @autoclosure () -> String) {
        #if DEBUG
        if level == .debug && !isDebugEnabled { return }
        let ts = ISO8601DateFormatter().string(from: Date())
        print("[\(level.rawValue)] \(ts): \(message())")
        #endif
    }
}


