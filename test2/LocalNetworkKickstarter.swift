import Foundation
import Network

final class LocalNetworkKickstarter {
    static let shared = LocalNetworkKickstarter()
    private var browser: NWBrowser?

    func start() {
        // Match the Bonjour type declared in Info.plist (NSBonjourServices)
        let descriptor = NWBrowser.Descriptor.bonjour(type: "_t2-game._tcp", domain: nil)
        let params = NWParameters.tcp
        let browser = NWBrowser(for: descriptor, using: params)
        browser.stateUpdateHandler = { _ in }
        browser.browseResultsChangedHandler = { _, _ in }
        browser.start(queue: .main)
        self.browser = browser
    }

    func stop() {
        browser?.cancel()
        browser = nil
    }
}


