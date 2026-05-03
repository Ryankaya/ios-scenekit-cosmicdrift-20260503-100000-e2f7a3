import SwiftUI
import SceneKit
import Combine

@MainActor
final class CosmicViewModel: ObservableObject {

    // MARK: - Published State

    @Published var bodies: [CelestialBody] = []
    @Published var selectedBodyType: BodyType = .planet
    @Published var gravityMultiplier: Double = 1.0
    @Published var isSimulationPaused: Bool = false
    @Published var simulatedTime: Double = 0
    @Published var collisionCount: Int = 0
    @Published var selectedBodyID: UUID? = nil
    @Published var showBodyList: Bool = false
    @Published var showInfoAlert: Bool = false

    // MARK: - Scene Reference

    weak var cosmicScene: CosmicScene?

    // MARK: - Computed

    var selectedBody: CelestialBody? {
        guard let id = selectedBodyID else { return nil }
        return bodies.first { $0.id == id }
    }

    var totalMass: Float { bodies.reduce(0) { $0 + $1.mass } }

    var bodyCountByType: [(BodyType, Int)] {
        BodyType.allCases.compactMap { type in
            let count = bodies.filter { $0.type == type }.count
            return count > 0 ? (type, count) : nil
        }
    }

    // MARK: - Body Management

    func addBody(type: BodyType, at position: SCNVector3? = nil) {
        guard bodies.count < PhysicsConstants.maxBodyCount else { return }
        let body = CelestialBody(type: type)
        bodies.append(body)
        cosmicScene?.spawnBody(body, at: position)
    }

    func removeBody(id: UUID) {
        bodies.removeAll { $0.id == id }
        cosmicScene?.despawnBody(id: id, animated: true)
        if selectedBodyID == id { selectedBodyID = nil }
    }

    /// Called by CosmicScene on the rendering thread—dispatches to main.
    func mergeBody(absorbed: UUID, into winner: UUID, newMass: Float) {
        bodies.removeAll { $0.id == absorbed }
        if let idx = bodies.firstIndex(where: { $0.id == winner }) {
            bodies[idx].mass = newMass
        }
        collisionCount += 1
        if selectedBodyID == absorbed { selectedBodyID = nil }
    }

    func clearScene() {
        bodies.removeAll()
        simulatedTime = 0
        collisionCount = 0
        selectedBodyID = nil
        cosmicScene?.clearAll()
    }

    func spawnSolarSystem() {
        clearScene()
        cosmicScene?.buildSolarSystem(viewModel: self)
    }

    func togglePause() {
        isSimulationPaused.toggle()
        cosmicScene?.isPaused = isSimulationPaused
    }

    func selectBody(id: UUID?) {
        selectedBodyID = id
    }

    // MARK: - Simulation Tick (called each frame from CosmicScene)

    func tick(dt: Double) {
        simulatedTime += dt
    }

    // MARK: - Gravity

    var currentGravity: Float { Float(gravityMultiplier) }
}
