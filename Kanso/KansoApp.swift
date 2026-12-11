import KansoCore
import SwiftUI

@main
struct KansoApp: App {
    @State private var store = HabitStore(persistence: JSONFileHabitPersistence.standard)
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            HabitListView()
                .environment(store)
                .preferredColorScheme(.dark)
                // Coming back to the app on a new day (e.g. the next morning) moves "today" forward.
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { store.refreshToday() }
                }
                // If the app stays open past midnight, roll over to the new day right away.
                .task {
                    while !Task.isCancelled {
                        try? await Task.sleep(for: .seconds(LocalDate.secondsUntilNextDay() + 1))
                        store.refreshToday()
                    }
                }
        }
    }
}
