import SwiftUI

@main
struct SnapCalApp: App {
    @StateObject private var viewModel = SnapCalViewModel()

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                Group {
                    switch viewModel.stage {
                    case .importing:
                        ImportView(viewModel: viewModel)
                    case .processing:
                        ProcessingView(message: viewModel.processingMessage)
                    case .review:
                        ReviewView(viewModel: viewModel)
                    }
                }
                .navigationTitle("SnapCal")
                .alert(item: $viewModel.alertItem) { item in
                    Alert(
                        title: Text(item.title),
                        message: Text(item.message),
                        dismissButton: .default(Text("OK"))
                    )
                }
            }
        }
    }
}
