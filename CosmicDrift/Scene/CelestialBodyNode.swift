import SceneKit
import UIKit

// MARK: - CelestialBodyNode

final class CelestialBodyNode: SCNNode {

    let bodyID: UUID
    let bodyType: BodyType

    // Tracked separately so scale can be recomputed from a known base
    private(set) var currentMass: Float
    private let baseMass: Float
    private let baseRadius: CGFloat

    // MARK: - Init

    init(body: CelestialBody) {
        bodyID = body.id
        bodyType = body.type
        currentMass = body.mass
        baseMass = body.type.baseMass
        baseRadius = body.type.baseRadius
        super.init()
        name = body.id.uuidString
        buildGeometry(color: body.uiColor)
        buildPhysics(mass: body.mass)
        buildVisualEffects(body: body)
        startRotation()
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Geometry

    private func buildGeometry(color: UIColor) {
        let sphere = SCNSphere(radius: baseRadius)
        sphere.segmentCount = 36

        let mat = SCNMaterial()
        mat.diffuse.contents = color
        mat.emission.contents = bodyType.emissionColor
        mat.roughness.contents = bodyType.roughness
        mat.metalness.contents = bodyType.metalness
        mat.lightingModel = .physicallyBased
        sphere.firstMaterial = mat
        geometry = sphere
    }

    // MARK: - Physics

    private func buildPhysics(mass: Float) {
        let shape = SCNPhysicsShape(geometry: geometry!, options: [
            SCNPhysicsShape.Option.type: SCNPhysicsShape.ShapeType.convexHull
        ])
        let body = SCNPhysicsBody(type: .dynamic, shape: shape)
        body.mass = CGFloat(mass)
        body.isAffectedByGravity = false
        body.damping = 0.0
        body.angularDamping = 0.05
        body.categoryBitMask  = 1
        body.contactTestBitMask = 1
        body.collisionBitMask = 0       // No built-in collisions; we handle merges manually
        physicsBody = body
    }

    // MARK: - Visual Effects

    private func buildVisualEffects(body: CelestialBody) {
        switch bodyType {
        case .star:
            addStarGlow(color: body.uiColor)
            addStarLight()
        case .blackHole:
            addAccretionDisk()
            addLensingRing()
        case .comet:
            addCometTrail()
        case .planet:
            addAtmosphericHalo(color: body.uiColor)
        case .moon:
            break
        }
    }

    private func addStarGlow(color: UIColor) {
        let glowSphere = SCNSphere(radius: baseRadius * 1.6)
        glowSphere.segmentCount = 18
        let mat = SCNMaterial()
        mat.diffuse.contents = UIColor.clear
        mat.emission.contents = color.withAlphaComponent(0.12)
        mat.isDoubleSided = true
        mat.blendMode = .add
        glowSphere.firstMaterial = mat

        let glowNode = SCNNode(geometry: glowSphere)
        let pulse = SCNAction.repeatForever(.sequence([
            .fadeOpacity(to: 0.5, duration: 1.6),
            .fadeOpacity(to: 0.12, duration: 1.6)
        ]))
        glowNode.runAction(pulse)
        addChildNode(glowNode)
    }

    private func addStarLight() {
        let light = SCNLight()
        light.type = .omni
        light.color = UIColor(red: 1.0, green: 0.9, blue: 0.5, alpha: 1)
        light.intensity = 1200
        light.attenuationStartDistance = 0
        light.attenuationEndDistance = 25
        let lightNode = SCNNode()
        lightNode.light = light
        addChildNode(lightNode)
    }

    private func addAccretionDisk() {
        let torus = SCNTorus(ringRadius: baseRadius * 2.4, pipeRadius: baseRadius * 0.28)
        torus.ringSegmentCount = 64
        torus.pipeSegmentCount = 16
        let mat = SCNMaterial()
        mat.diffuse.contents = UIColor(red: 1.0, green: 0.45, blue: 0.0, alpha: 0.85)
        mat.emission.contents = UIColor(red: 0.9, green: 0.25, blue: 0.0, alpha: 0.7)
        mat.isDoubleSided = true
        mat.blendMode = .add
        torus.firstMaterial = mat

        let diskNode = SCNNode(geometry: torus)
        diskNode.eulerAngles.x = Float.pi / 9
        diskNode.runAction(.repeatForever(.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 2.8)))
        addChildNode(diskNode)
    }

    private func addLensingRing() {
        let ring = SCNTorus(ringRadius: baseRadius * 1.35, pipeRadius: 0.045)
        ring.ringSegmentCount = 64
        let mat = SCNMaterial()
        mat.emission.contents = UIColor(red: 0.65, green: 0.1, blue: 1.0, alpha: 1)
        mat.diffuse.contents = UIColor.clear
        ring.firstMaterial = mat
        let ringNode = SCNNode(geometry: ring)
        ringNode.eulerAngles.x = .pi / 2
        addChildNode(ringNode)
    }

    private func addCometTrail() {
        let ps = SCNParticleSystem()
        ps.particleSize = 0.045
        ps.particleSizeVariation = 0.02
        ps.birthRate = 90
        ps.particleLifeSpan = 1.0
        ps.particleLifeSpanVariation = 0.4
        ps.emitterShape = SCNSphere(radius: baseRadius * 0.8)
        ps.particleColor = UIColor(red: 0.7, green: 0.92, blue: 1.0, alpha: 0.75)
        ps.particleColorVariation = SCNVector4(0.1, 0.1, 0.1, 0.25)
        ps.particleVelocity = 1.2
        ps.particleVelocityVariation = 0.8
        ps.spreadingAngle = 180
        ps.isAffectedByGravity = false
        ps.blendMode = .additive
        addParticleSystem(ps)
    }

    private func addAtmosphericHalo(color: UIColor) {
        let haloSphere = SCNSphere(radius: baseRadius * 1.18)
        haloSphere.segmentCount = 18
        let mat = SCNMaterial()
        mat.diffuse.contents = UIColor.clear
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        mat.emission.contents = UIColor(red: r, green: g, blue: b, alpha: 0.07)
        mat.isDoubleSided = true
        mat.blendMode = .add
        haloSphere.firstMaterial = mat
        addChildNode(SCNNode(geometry: haloSphere))
    }

    private func startRotation() {
        let speed = Double.random(in: 4...12)
        let axis: SCNVector3
        switch bodyType {
        case .blackHole: axis = SCNVector3(0, 1, 0)
        default:         axis = SCNVector3(Float.random(in: -0.3...0.3), 1, Float.random(in: -0.2...0.2))
        }
        runAction(.repeatForever(.rotate(by: .pi * 2, around: axis, duration: speed)))
    }

    // MARK: - Mass Growth (after absorbing another body)

    func absorbMass(_ additionalMass: Float) {
        currentMass += additionalMass
        physicsBody?.mass = CGFloat(currentMass)
        // Scale node so radius ∝ mass^(1/3)
        let s = Float(pow(Double(currentMass / baseMass), 1.0 / 3.0))
        scale = SCNVector3(s, s, s)
    }

    // MARK: - Selection Pulse

    func pulseSelection() {
        runAction(.sequence([
            .scale(to: 1.25, duration: 0.12),
            .scale(to: 1.0,  duration: 0.12)
        ]))
    }

    // MARK: - Explosion on Removal

    func explode() {
        let ps = SCNParticleSystem()
        ps.particleSize = 0.12
        ps.birthRate = 400
        ps.emissionDuration = 0.08
        ps.particleLifeSpan = 0.7
        ps.particleLifeSpanVariation = 0.3
        ps.particleColor = bodyType.diffuseColor
        ps.particleColorVariation = SCNVector4(0.2, 0.2, 0.2, 0.0)
        ps.particleVelocity = 5.5
        ps.particleVelocityVariation = 3.0
        ps.spreadingAngle = 180
        ps.isAffectedByGravity = false
        ps.blendMode = .additive
        ps.particleIntensity = 0.9

        // Burst at current world position then self-destruct
        let tempNode = SCNNode()
        tempNode.position = presentation.worldPosition
        parent?.addChildNode(tempNode)
        tempNode.addParticleSystem(ps)

        runAction(.sequence([
            .fadeOut(duration: 0.2),
            .removeFromParentNode()
        ])) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                tempNode.removeFromParentNode()
            }
        }
    }
}
