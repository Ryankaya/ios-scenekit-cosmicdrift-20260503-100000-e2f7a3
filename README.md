# CosmicDrift

A **SceneKit** iOS sandbox that simulates real N-body Newtonian gravity between stars, planets, moons, comets, and black holes in an interactive 3D space.

## Feature: SceneKit

SceneKit is Apple's high-level 3D graphics and physics framework. CosmicDrift showcases:

| API | Usage |
|-----|-------|
| `SCNScene` | Root scene graph; background color, zero-gravity world |
| `SCNView` (via `UIViewRepresentable`) | Renders the 3D scene; `allowsCameraControl` for free orbit/zoom |
| `SCNSceneRendererDelegate` | Per-frame `renderer(_:updateAtTime:)` drives the N-body physics loop |
| `SCNNode` / subclass | `CelestialBodyNode` — each celestial object in the scene graph |
| `SCNSphere`, `SCNTorus` | Body geometry + accretion disks on black holes |
| `SCNMaterial` (PBR) | `lightingModel = .physicallyBased`; diffuse, roughness, metalness, emission |
| `SCNLight` (.omni, .ambient, .directional) | Stars emit omni lights; ambient/directional fill the scene |
| `SCNCamera` | 60° FOV camera; orbit/zoom via built-in gesture recogniser |
| `SCNPhysicsBody` (.dynamic) | Per-body mass, `isAffectedByGravity = false` (custom gravity only) |
| `SCNPhysicsShape` | `convexHull` shape for physics |
| `SCNParticleSystem` | Comet trails, star glows, merge explosions (additive blend) |
| `SCNAction` | Rotation, scale-pulse, fade-out animations |
| `SCNHitTestResult` | Tap-to-select / tap-to-place via `hitTest(_:options:)` |
| `NSLock` | Thread-safe `bodyNodes` dictionary accessed from render + main threads |

### Physics Model

The simulation implements **Newtonian N-body gravity** with softening (ε²) to prevent singularities at close range:

```
a_i = Σ_j G·m_j / (r_ij² + ε²) · r̂_ij
```

Bodies **merge** on close contact with momentum conservation:
```
v_merged = (m₁·v₁ + m₂·v₂) / (m₁ + m₂)
```

### Architecture (MVVM)

```
Models/
  CelestialBody.swift      — Identifiable struct; BodyType enum with PBR properties
  PhysicsConstants.swift   — G, softening, merge threshold, max bodies

ViewModels/
  CosmicViewModel.swift    — @MainActor ObservableObject; body list, gravity multiplier,
                             simulation time, collision counter

Scene/
  CosmicScene.swift        — SCNScene owner + SCNSceneRendererDelegate;
                             N-body gravity, merge detection, boundary enforcement
  CelestialBodyNode.swift  — SCNNode subclass; PBR geometry, particle effects,
                             physics body, mass-growth scaling

Views/
  CosmicView.swift         — Main SwiftUI view; composes the three layers
  SceneKitView.swift       — UIViewRepresentable; tap + long-press gesture coordinatior
  ControlPanelView.swift   — Body-type picker, spawn/pause/clear/preset actions, gravity slider
  HUDOverlayView.swift     — Live stats bar (body count, merges, elapsed time)
  BodyListSheet.swift      — Inspectable list of all active bodies with delete support
```

## Apple Documentation

- [SceneKit Framework Overview](https://developer.apple.com/documentation/scenekit)
- [SCNSceneRendererDelegate — updateAtTime](https://developer.apple.com/documentation/scenekit/scnscenerendererdelegate/renderer(_:updateattime:))
- [SCNPhysicsBody](https://developer.apple.com/documentation/scenekit/scnphysicsbody)
- [SCNParticleSystem](https://developer.apple.com/documentation/scenekit/scnparticlesystem)
- [SCNMaterial — Physically Based Rendering](https://developer.apple.com/documentation/scenekit/scnmaterial#2808067)

## Controls

| Gesture | Action |
|---------|--------|
| Single tap (empty space) | Spawn selected body type |
| Single tap (existing body) | Select body (shows info badge) |
| Long press | Delete selected body |
| Pinch | Zoom camera |
| Drag | Orbit camera |
| Swipe (two-finger) | Pan camera |

## Presets

- **Solar** — Spawns a full solar system: star, 4 planets, 2 moons, a comet, and a black hole drifting in from the edge — all with analytically correct initial circular-orbit velocities.
- **Manual** — Pick a body type and tap anywhere in 3D space to place it with a random velocity.

## Requirements

- iOS 16.2+
- Xcode 15+
- No additional permissions required
