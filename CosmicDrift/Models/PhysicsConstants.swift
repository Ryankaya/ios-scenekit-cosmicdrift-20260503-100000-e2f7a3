import Foundation

enum PhysicsConstants {
    // Gravitational constant — tuned so inner orbit ≈ 6s, outer ≈ 33s
    static let G: Float = 0.3

    // Softening prevents force singularity when bodies are very close
    static let softening: Float = 0.6

    // Merge when distance < (r_i + r_j) * this factor
    static let mergeDistanceFactor: Float = 0.65

    // Cap simulation step to avoid instability at low framerates
    static let maxDt: Float = 0.033

    static let maxBodyCount: Int = 20

    static let spawnRadius: Float = 7.0

    // Orbital velocity helper: v = sqrt(G * centralMass / r)
    static func circularOrbitVelocity(centralMass: Float, radius: Float) -> Float {
        sqrt(G * centralMass / radius)
    }
}
