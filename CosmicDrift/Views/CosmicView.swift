import SwiftUI
import SceneKit

struct CosmicView: View {

    @StateObject private var viewModel = CosmicViewModel()
    private let cosmicScene: CosmicScene

    init() {
        let vm = CosmicViewModel()
        _viewModel = StateObject(wrappedValue: vm)
        cosmicScene = CosmicScene(viewModel: vm)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            SceneKitView(viewModel: viewModel, cosmicScene: cosmicScene)
                .ignoresSafeArea()

            HUDOverlayView(viewModel: viewModel)
                .ignoresSafeArea(edges: .top)

            ControlPanelView(viewModel: viewModel)
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $viewModel.showBodyList) {
            BodyListSheet(viewModel: viewModel)
        }
        .onAppear {
            cosmicScene.linkViewModel(viewModel)
            viewModel.spawnSolarSystem()
        }
    }
}
