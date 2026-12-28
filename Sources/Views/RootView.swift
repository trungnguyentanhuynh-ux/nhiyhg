import SwiftUI
import UIKit

struct RootView: View {
    @StateObject private var engine = GameEngine()

    var body: some View {
        ZStack {
            switch engine.screen {
            case .charCreate:
                CharCreateView(engine: engine)
            case .mapSelect:
                MapSelectView(engine: engine)
            case .battle:
                BattleView(engine: engine)
            }
        }
        .preferredColorScheme(.dark)
        .statusBar(hidden: true)
        .onAppear {
            enforceLandscapeOrientation()
        }
    }

    private func enforceLandscapeOrientation() {
        let scenes = UIApplication.shared.connectedScenes
        guard let windowScene = scenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene
            ?? scenes.first as? UIWindowScene else {
            return
        }
        let prefs = UIWindowScene.GeometryPreferences.iOS(interfaceOrientations: .landscape)
        windowScene.requestGeometryUpdate(prefs) { _ in }
        for window in windowScene.windows {
            window.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
        }
    }
}
