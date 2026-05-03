import SceneKit
import UIKit

// MARK: - CosmicScene

/// Owns the SCNScene and drives the N-body physics simulation via SCNSceneRendererDelegate.
final class CosmicScene: NSObject {

    let scene = SCNScene()

    // Protected by nodesLock — read/written from both main and render threads
    private var bodyNodes: [UUID: CelestialBodyNode] = [:]
    private let nodesLock = NSLock()

    private var lastUpdateTime: TimeInterval = 0
    private weak var viewModel: CosmicViewModel?

    var isPaused: Bool = false
    var gravityMultiplier: Float = 1.0

    // MARK: - Init

    init(viewModel: CosmicViewModel) {
        self.viewModel = viewModel
        super.init()
        setupEnvironment()
        addStarfield()
    }

    @MainActor
    func linkViewModel(_ vm: CosmicViewModel) {
        vm.cosmicScene = self
    }

    // MARK: - Environment

    private func setupEnvironment() {
        scene.background.contents = UIColor(red: 0.01, green: 0.01, blue: 0.04, alpha: 1)
        scene.physicsWorld.gravity = SCNVector3(0, 0, 0)

        let cameraNode = SCNNode()
        cameraNode.name = "_camera"
        let camera = SCNCamera()
        camera.zFar = 250
        camera.zNear = 0.1
        camera.fieldOfView = 60
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0, 18, 28)
        cameraNode.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(cameraNode)

        let ambientNode = SCNNode()
        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.color = UIColor(white: 0.04, alpha: 1)
        ambientNode.light = ambient
        scene.rootNode.addChildNode(ambientNode)

        let dirNode = SCNNode()
        let dir = SCNLight()
        dir.type = .directional
        dir.color = UIColor(red: 0.15, green: 0.1, blue: 0.3, alpha: 1)
        dir.intensity = 200
        dirNode.light = dir
        dirNode.eulerAngles = SCNVector3(-Float.pi / 5, Float.pi / 6, 0)
        scene.rootNode.addChildNode(dirNode)
    }

    // MARK: - Starfield

    private func addStarfield() {
        for _ in 0..<250 {
            let theta = Float.random(in: 0 ... 2 * Float.pi)
            let phi   = Float.random(in: 0 ... Float.pi)
            let r     = Float.random(in: 55...80)
            let starNode = SCNNode()
            starNode.position = SCNVector3(
                r * sin(phi) * cos(theta),
                r * sin(phi) * sin(theta),
                r * cos(phi)
            )
            let sphere = SCNSphere(radius: CGFloat.random(in: 0.04...0.14))
            sphere.segmentCount = 4
            let mat = SCNMaterial()
            mat.diffuse.contents = UIColor.clear
            mat.emission.contents = UIColor(white: CGFloat.random(in: 0.45...1.0), alpha: 1)
            sphere.firstMaterial = mat
            starNode.geometry = sphere
            if Bool.random() {
                starNode.runAction(.repeatForever(.sequence([
                    .fadeOpacity(to: CGFloat.random(in: 0.3...0.65), duration: Double.random(in: 0.9...2.8)),
                    .fadeOpacity(to: 1.0, duration: Double.random(in: 0.9...2.8))
                ])))
            }
            scene.rootNode.addChildNode(starNode)
        }
    }

    // MARK: - Body Spawn / Despawn  (main thread)

    func spawnBody(_ body: CelestialBody, at worldPos: SCNVector3?) {
        let node = CelestialBodyNode(body: body)
        if let pos = worldPos {
            node.position = pos
        } else {
            let angle = Float.random(in: 0 ... 2 * Float.pi)
            let dist  = Float.random(in: 2...PhysicsConstants.spawnRadius)
            node.position = SCNVector3(
                dist * cos(angle),
                Float.random(in: -1.5...1.5),
                dist * sin(angle)
            )
            let speed = Float.random(in: 0...2.5)
            let va    = Float.random(in: 0 ... 2 * Float.pi)
            node.physicsBody?.velocity = SCNVector3(speed * cos(va), 0, speed * sin(va))
        }
        scene.rootNode.addChildNode(node)
        nodesLock.withLock { bodyNodes[body.id] = node }
    }

    func despawnBody(id: UUID, animated: Bool) {
        let node: CelestialBodyNode? = nodesLock.withLock { bodyNodes.removeValue(forKey: id) }
        guard let node else { return }
        if animated { node.explode() } else { node.removeFromParentNode() }
    }

    func clearAll() {
        let snapshot: [UUID: CelestialBodyNode] = nodesLock.withLock {
            let copy = bodyNodes
            bodyNodes.removeAll()
            return copy
        }
        for node in snapshot.values { node.removeFromParentNode() }
        lastUpdateTime = 0
    }

    // MARK: - Solar System Preset  (main thread)

    @MainActor
    func buildSolarSystem(viewModel: CosmicViewModel) {
        let G: Float  = PhysicsConstants.G
        let Ms: Float = 500

        func vc(_ r: Float) -> Float { PhysicsConstants.circularOrbitVelocity(centralMass: Ms, radius: r) }

        struct BodySpec {
            var type: BodyType; var name: String; var mass: Float
            var pos: SCNVector3; var vel: SCNVector3
        }

        let specs: [BodySpec] = [
            .init(type: .star,      name: "Sol",    mass: Ms,   pos: .zero,           vel: .zero),
            .init(type: .planet,    name: "Pyrox",  mass: 8,    pos: .init(5,0,0),    vel: .init(0,0,-vc(5))),
            .init(type: .planet,    name: "Aethon", mass: 14,   pos: .init(8,0,0),    vel: .init(0,0,-vc(8))),
            .init(type: .planet,    name: "Verdis", mass: 12,   pos: .init(11,0,0),   vel: .init(0,0,-vc(11))),
            .init(type: .planet,    name: "Glaros", mass: 10,   pos: .init(15,0,0),   vel: .init(0,0,-vc(15))),
            // Moon of Pyrox: planet vel + local circular around planet
            .init(type: .moon,      name: "Nimbus", mass: 2,
                  pos: .init(5 + 1.4, 0, 0),
                  vel: .init(0, 0, -(vc(5) + sqrtf(G * 8 / 1.4)))),
            // Moon of Verdis
            .init(type: .moon,      name: "Selice", mass: 1.5,
                  pos: .init(11 + 1.3, 0, 0),
                  vel: .init(0, 0, -(vc(11) + sqrtf(G * 12 / 1.3)))),
            .init(type: .comet,     name: "Vex-7",  mass: 0.8,
                  pos: .init(-14, 3, -8),
                  vel: .init(3.5, 0, 2.8)),
            .init(type: .blackHole, name: "Maw",    mass: 80,
                  pos: .init(-18, 0, 10),
                  vel: .init(2.2, 0, 0))
        ]

        for spec in specs {
            let body = CelestialBody(id: UUID(), type: spec.type, name: spec.name, mass: spec.mass)
            let node = CelestialBodyNode(body: body)
            node.position = spec.pos
            node.physicsBody?.velocity = spec.vel
            scene.rootNode.addChildNode(node)
            nodesLock.withLock { bodyNodes[body.id] = node }
            viewModel.bodies.append(body)
        }
    }
}

// MARK: - SCNSceneRendererDelegate

extension CosmicScene: SCNSceneRendererDelegate {

    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        let dt: Float
        if lastUpdateTime == 0 {
            dt = 0
        } else {
            dt = min(Float(time - lastUpdateTime), PhysicsConstants.maxDt)
        }
        lastUpdateTime = time
        guard !isPaused, dt > 0 else { return }

        let G    = PhysicsConstants.G * gravityMultiplier
        let nodes: [CelestialBodyNode] = nodesLock.withLock { Array(bodyNodes.values) }

        applyPairwiseGravity(nodes: nodes, G: G, dt: dt)
        processMerges(nodes: nodes)
        enforceBoundary(nodes: nodes)

        DispatchQueue.main.async { [weak self] in
            self?.viewModel?.tick(dt: Double(dt))
        }
    }

    // MARK: N-body gravity

    private func applyPairwiseGravity(nodes: [CelestialBodyNode], G: Float, dt: Float) {
        let s2 = PhysicsConstants.softening * PhysicsConstants.softening
        for i in 0..<nodes.count {
            let ni = nodes[i]
            let pi = ni.presentation.worldPosition
            var ax: Float = 0, ay: Float = 0, az: Float = 0
            for j in 0..<nodes.count where i != j {
                let nj = nodes[j]
                let pj = nj.presentation.worldPosition
                let dx = pj.x - pi.x, dy = pj.y - pi.y, dz = pj.z - pi.z
                let r2 = dx*dx + dy*dy + dz*dz + s2
                let r  = sqrtf(r2)
                let mj = Float(nj.physicsBody?.mass ?? CGFloat(nj.currentMass))
                let acc = G * mj / r2
                ax += acc * dx / r
                ay += acc * dy / r
                az += acc * dz / r
            }
            let v = ni.physicsBody?.velocity ?? SCNVector3Zero
            ni.physicsBody?.velocity = SCNVector3(v.x + ax*dt, v.y + ay*dt, v.z + az*dt)
        }
    }

    // MARK: Merges

    private func processMerges(nodes: [CelestialBodyNode]) {
        var absorbed = Set<UUID>()
        for i in 0..<nodes.count {
            let ni = nodes[i]
            guard !absorbed.contains(ni.bodyID) else { continue }
            for j in (i+1)..<nodes.count {
                let nj = nodes[j]
                guard !absorbed.contains(nj.bodyID) else { continue }
                let pi = ni.presentation.worldPosition
                let pj = nj.presentation.worldPosition
                let dx = pi.x - pj.x, dy = pi.y - pj.y, dz = pi.z - pj.z
                let dist = sqrtf(dx*dx + dy*dy + dz*dz)
                let threshold = Float(ni.bodyType.baseRadius + nj.bodyType.baseRadius)
                    * max(ni.scale.x, 1) * max(nj.scale.x, 1)
                    * PhysicsConstants.mergeDistanceFactor

                if dist < threshold {
                    let mi = ni.currentMass, mj = nj.currentMass, mt = mi + mj
                    let vi = ni.physicsBody?.velocity ?? SCNVector3Zero
                    let vj = nj.physicsBody?.velocity ?? SCNVector3Zero
                    let mv = SCNVector3(
                        (mi*vi.x + mj*vj.x) / mt,
                        (mi*vi.y + mj*vj.y) / mt,
                        (mi*vi.z + mj*vj.z) / mt
                    )
                    let (winner, loser) = mi >= mj ? (ni, nj) : (nj, ni)
                    winner.physicsBody?.velocity = mv
                    winner.absorbMass(loser.currentMass)
                    loser.explode()
                    nodesLock.withLock { _ = bodyNodes.removeValue(forKey: loser.bodyID) }
                    absorbed.insert(loser.bodyID)
                    let wid = winner.bodyID, lid = loser.bodyID
                    DispatchQueue.main.async { [weak self] in
                        self?.viewModel?.mergeBody(absorbed: lid, into: wid, newMass: mt)
                    }
                }
            }
        }
    }

    // MARK: Boundary

    private func enforceBoundary(nodes: [CelestialBodyNode]) {
        let limit: Float = 42
        for node in nodes {
            var p = node.presentation.worldPosition
            var v = node.physicsBody?.velocity ?? SCNVector3Zero
            var clamped = false
            if abs(p.x) > limit { v.x = -v.x * 0.6; p.x = limit * (p.x >= 0 ? 1 : -1); clamped = true }
            if abs(p.y) > limit { v.y = -v.y * 0.6; p.y = limit * (p.y >= 0 ? 1 : -1); clamped = true }
            if abs(p.z) > limit { v.z = -v.z * 0.6; p.z = limit * (p.z >= 0 ? 1 : -1); clamped = true }
            if clamped { node.position = p; node.physicsBody?.velocity = v }
        }
    }
}

// MARK: - Convenience

private extension SCNVector3 {
    static let zero = SCNVector3(0, 0, 0)
}

private extension NSLock {
    @discardableResult
    func withLock<T>(_ body: () -> T) -> T {
        lock(); defer { unlock() }
        return body()
    }
}
