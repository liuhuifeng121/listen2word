import SwiftUI

@main
struct Listen2WordApp: App {
    @StateObject private var permissions = PermissionManager.shared
    @StateObject private var store = SessionStore.shared

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                HomeView()
            }
            .onAppear { permissions.refresh() }
        }
    }
}
