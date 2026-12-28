import SwiftUI
import UIKit

final class NROAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        return .landscape
    }
}

@main
struct NROGameApp: App {
    @UIApplicationDelegateAdaptor(NROAppDelegate.self) var appDelegate
    @StateObject private var store = GameStore()

    var body: some Scene {
        WindowGroup {
            Group {
                if store.character == nil {
                    CharacterCreateView(store: store)
                } else {
                    StarterHouseView(store: store)
                }
            }
            .statusBarHidden(true)
            .preferredColorScheme(.dark)
        }
    }
}
