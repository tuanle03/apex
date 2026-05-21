import SwiftUI

@main
struct ApexApp: App {
    @State private var model = DashboardModel()

    var body: some Scene {
        WindowGroup {
            ContentView(model: model)
        }
    }
}
