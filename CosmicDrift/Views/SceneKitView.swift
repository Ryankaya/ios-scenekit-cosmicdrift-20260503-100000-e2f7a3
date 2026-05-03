import SwiftUI
import SceneKit

// MARK: - SceneKitView

struct SceneKitView: UIViewRepresentable {

    @ObservedObject var viewModel: CosmicViewModel
    let cosmicScene: CosmicScene

    func makeUIView(context: Context) -> SCNView {
        let scnView = SCNView()
        scnView.scene = cosmicScene.scene
        scnView.delegate = cosmicScene
        scnView.backgroundColor = .black
        scnView.antialiasingMode = .multisampling4X
        scnView.allowsCameraControl = true
        scnView.autoenablesDefaultLighting = false
        scnView.showsStatistics = false

        // Tap: add body or select existing
        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        tap.numberOfTapsRequired = 1
        scnView.addGestureRecognizer(tap)

        // Long press: delete selected body
        let longPress = UILongPressGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleLongPress(_:)))
        longPress.minimumPressDuration = 0.55
        scnView.addGestureRecognizer(longPress)

        context.coordinator.scnView = scnView
        return scnView
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.viewModel = viewModel
        uiView.scene?.isPaused = viewModel.isSimulationPaused
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(viewModel: viewModel)
    }

    // MARK: - Coordinator

    @MainActor
    final class Coordinator: NSObject {
        var viewModel: CosmicViewModel
        weak var scnView: SCNView?

        init(viewModel: CosmicViewModel) {
            self.viewModel = viewModel
        }

        @objc func handleTap(_ recognizer: UITapGestureRecognizer) {
            guard let scnView, recognizer.state == .ended else { return }
            let location = recognizer.location(in: scnView)
            let hits = scnView.hitTest(location, options: [
                SCNHitTestOption.searchMode: SCNHitTestSearchMode.closest.rawValue,
                SCNHitTestOption.ignoreHiddenNodes: true
            ])

            if let hit = hits.first(where: { node(from: $0.node) != nil }),
               let bodyNode = node(from: hit.node) {
                // Tap on existing body: select it
                bodyNode.pulseSelection()
                viewModel.selectBody(id: bodyNode.bodyID)
            } else {
                // Tap on empty space: spawn new body at world position
                let worldPos = tapWorldPosition(scnView: scnView, location: location)
                viewModel.addBody(type: viewModel.selectedBodyType, at: worldPos)
            }
        }

        @objc func handleLongPress(_ recognizer: UILongPressGestureRecognizer) {
            guard recognizer.state == .began else { return }
            if let id = viewModel.selectedBodyID {
                viewModel.removeBody(id: id)
            }
        }

        // Walk up to find a CelestialBodyNode in the hit hierarchy
        private func node(from node: SCNNode) -> CelestialBodyNode? {
            var current: SCNNode? = node
            while let n = current {
                if let body = n as? CelestialBodyNode { return body }
                current = n.parent
            }
            return nil
        }

        // Project tap onto the xz plane (y=0) in world space
        private func tapWorldPosition(scnView: SCNView, location: CGPoint) -> SCNVector3? {
            // Cast a ray and intersect with y=0 plane
            let near = scnView.unprojectPoint(SCNVector3(Float(location.x), Float(location.y), 0))
            let far  = scnView.unprojectPoint(SCNVector3(Float(location.x), Float(location.y), 1))
            let dir  = SCNVector3(far.x - near.x, far.y - near.y, far.z - near.z)
            guard abs(dir.y) > 0.001 else { return nil }
            let t = -near.y / dir.y
            return SCNVector3(near.x + dir.x * t, 0, near.z + dir.z * t)
        }
    }
}
