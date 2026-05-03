import UIKit

// MARK: - BodyType

enum BodyType: String, CaseIterable, Codable, Hashable {
    case star, planet, moon, comet, blackHole

    var displayName: String {
        switch self {
        case .star:      return "Star"
        case .planet:    return "Planet"
        case .moon:      return "Moon"
        case .comet:     return "Comet"
        case .blackHole: return "Black Hole"
        }
    }

    var baseMass: Float {
        switch self {
        case .star:      return 500
        case .planet:    return 15
        case .moon:      return 3
        case .comet:     return 1
        case .blackHole: return 2000
        }
    }

    var baseRadius: CGFloat {
        switch self {
        case .star:      return 1.4
        case .planet:    return 0.5
        case .moon:      return 0.22
        case .comet:     return 0.14
        case .blackHole: return 0.9
        }
    }

    var diffuseColor: UIColor {
        switch self {
        case .star:
            return UIColor(red: 1.0, green: 0.88, blue: 0.3, alpha: 1)
        case .planet:
            let hues: [UIColor] = [
                UIColor(red: 0.25, green: 0.55, blue: 1.0, alpha: 1),
                UIColor(red: 0.3, green: 0.85, blue: 0.5, alpha: 1),
                UIColor(red: 0.9, green: 0.45, blue: 0.2, alpha: 1),
                UIColor(red: 0.6, green: 0.3, blue: 0.9, alpha: 1)
            ]
            return hues[Int.random(in: 0..<hues.count)]
        case .moon:
            return UIColor(red: 0.72, green: 0.72, blue: 0.72, alpha: 1)
        case .comet:
            return UIColor(red: 0.82, green: 0.96, blue: 1.0, alpha: 1)
        case .blackHole:
            return UIColor(red: 0.04, green: 0.0, blue: 0.12, alpha: 1)
        }
    }

    var emissionColor: UIColor {
        switch self {
        case .star:
            return UIColor(red: 1.0, green: 0.55, blue: 0.0, alpha: 0.9)
        case .blackHole:
            return UIColor(red: 0.55, green: 0.0, blue: 1.0, alpha: 0.6)
        case .comet:
            return UIColor(red: 0.3, green: 0.7, blue: 1.0, alpha: 0.3)
        default:
            return .clear
        }
    }

    var sfSymbol: String {
        switch self {
        case .star:      return "star.fill"
        case .planet:    return "circle.fill"
        case .moon:      return "moon.fill"
        case .comet:     return "sparkles"
        case .blackHole: return "circle.dotted"
        }
    }

    var roughness: Float {
        switch self {
        case .star:      return 0.15
        case .planet:    return 0.65
        case .moon:      return 0.88
        case .comet:     return 0.9
        case .blackHole: return 0.02
        }
    }

    var metalness: Float {
        switch self {
        case .star:      return 0.05
        case .planet:    return 0.0
        case .moon:      return 0.1
        case .comet:     return 0.2
        case .blackHole: return 0.95
        }
    }
}

// MARK: - CelestialBody

struct CelestialBody: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var type: BodyType
    var mass: Float
    var radius: CGFloat
    var color: CodableColor

    init(id: UUID = UUID(), type: BodyType, name: String? = nil, mass: Float? = nil) {
        self.id = id
        self.type = type
        self.mass = mass ?? type.baseMass
        self.radius = type.baseRadius
        self.name = name ?? "\(type.displayName)-\(Int.random(in: 100...999))"
        self.color = CodableColor(type.diffuseColor)
    }

    var uiColor: UIColor { color.uiColor }
}

// MARK: - CodableColor

struct CodableColor: Codable, Hashable {
    var r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat

    init(_ color: UIColor) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        self.r = r; self.g = g; self.b = b; self.a = a
    }

    var uiColor: UIColor { UIColor(red: r, green: g, blue: b, alpha: a) }
}
