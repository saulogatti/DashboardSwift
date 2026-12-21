import SwiftUI

@main struct MyApp: App {
    private let container = AppContainer(useInMemoryStorage: true)

    var body: some Scene {
        WindowGroup {
            ContentView(container: container)
                .foregroundStyle(.red)
                .backgroundStyle(.red)
        }
        
    }
    
}


