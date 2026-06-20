import SwiftUI
import SwiftData

@main
struct StorediOSApp: App {
    let sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Card.self,
            Merchant.self,
            Barcode.self,
            ImageAsset.self,
            Reminder.self,
            BalanceEvent.self
        ])
        let isUITesting = CommandLine.arguments.contains("UI_TESTING") ||
                          CommandLine.arguments.contains("UI_TESTING_WITH_CARDS") ||
                          CommandLine.arguments.contains("UI_TESTING_MOCK_SCAN") ||
                          CommandLine.arguments.contains("UI_TESTING_CAMERA_DENIED")
        if isUITesting {
            // Clean in-memory store for each UI test run
            return try! ModelContainer(for: schema,
                                       configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        }
        // Enable CloudKit capability in Xcode (iCloud + CloudKit) to activate sync.
        // Falls back to local store if CloudKit is not yet configured.
        do {
            let config = ModelConfiguration(schema: schema, cloudKitDatabase: .automatic)
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            return try! ModelContainer(for: schema, configurations: [config])
        }
    }()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .onAppear { seedIfNeeded() }
        }
        .modelContainer(sharedModelContainer)
    }

    private func seedIfNeeded() {
        guard CommandLine.arguments.contains("UI_TESTING_WITH_CARDS") else { return }
        DummyDataSeeder.seed(into: sharedModelContainer.mainContext)
    }
}
