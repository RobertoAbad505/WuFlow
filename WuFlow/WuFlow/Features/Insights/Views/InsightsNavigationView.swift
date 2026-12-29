import SwiftUI

struct InsightsNavigationView: View {
    @EnvironmentObject private var router: Router

    var body: some View {
        NavigationStack(path: $router.insightsPath) {
            InsightsView()
                .navigationDestination(for: ActivitiesRoute.self) { route in
                    switch route {
                    case .detail(let activity):
                        ActivityDetailView(activity: activity)
                    default:
                        EmptyView()
                    }
                }
        }
    }
}
