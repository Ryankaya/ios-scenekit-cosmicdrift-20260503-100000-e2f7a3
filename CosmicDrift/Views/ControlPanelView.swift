import SwiftUI

struct ControlPanelView: View {

    @ObservedObject var viewModel: CosmicViewModel

    var body: some View {
        VStack(spacing: 12) {
            bodyTypePicker
            actionRow
            gravitySlider
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
        .padding(.horizontal, 12)
        .padding(.bottom, 20)
    }

    // MARK: - Body Type Picker

    private var bodyTypePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(BodyType.allCases, id: \.self) { type in
                    BodyTypeChip(type: type, isSelected: viewModel.selectedBodyType == type) {
                        viewModel.selectedBodyType = type
                    }
                }
            }
            .padding(.horizontal, 4)
        }
    }

    // MARK: - Action Buttons

    private var actionRow: some View {
        HStack(spacing: 10) {
            // Add body
            Button {
                viewModel.addBody(type: viewModel.selectedBodyType)
            } label: {
                Label("Spawn", systemImage: "plus.circle.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(CosmicButtonStyle(color: .blue))
            .disabled(viewModel.bodies.count >= PhysicsConstants.maxBodyCount)

            // Pause / Resume
            Button { viewModel.togglePause() } label: {
                Label(
                    viewModel.isSimulationPaused ? "Resume" : "Pause",
                    systemImage: viewModel.isSimulationPaused ? "play.fill" : "pause.fill"
                )
                .font(.system(size: 13, weight: .semibold))
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(CosmicButtonStyle(color: viewModel.isSimulationPaused ? .green : .yellow))

            // Solar System preset
            Button { viewModel.spawnSolarSystem() } label: {
                Label("Solar", systemImage: "sparkles")
                    .font(.system(size: 13, weight: .semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(CosmicButtonStyle(color: .orange))

            // Body list
            Button { viewModel.showBodyList = true } label: {
                Image(systemName: "list.bullet")
                    .font(.system(size: 15))
            }
            .buttonStyle(CosmicButtonStyle(color: .gray))

            // Clear
            Button(role: .destructive) { viewModel.clearScene() } label: {
                Image(systemName: "trash")
                    .font(.system(size: 15))
            }
            .buttonStyle(CosmicButtonStyle(color: .red))
        }
    }

    // MARK: - Gravity Multiplier

    private var gravitySlider: some View {
        HStack(spacing: 10) {
            Image(systemName: "arrow.down.to.line")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
            Slider(value: $viewModel.gravityMultiplier, in: 0.1...4.0) {
                Text("Gravity")
            } onEditingChanged: { _ in
                viewModel.cosmicScene?.gravityMultiplier = viewModel.currentGravity
            }
            .onChange(of: viewModel.gravityMultiplier) { _ in
                viewModel.cosmicScene?.gravityMultiplier = viewModel.currentGravity
            }
            .tint(.purple)
            Text(String(format: "%.1f×", viewModel.gravityMultiplier))
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.secondary)
                .frame(width: 36, alignment: .trailing)
        }
    }
}

// MARK: - BodyTypeChip

struct BodyTypeChip: View {
    let type: BodyType
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: type.sfSymbol)
                    .font(.system(size: 12))
                Text(type.displayName)
                    .font(.system(size: 12, weight: .medium))
            }
            .foregroundColor(isSelected ? .white : .secondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background {
                if isSelected { chipBackground } else { Color.white.opacity(0.06) }
            }
            .clipShape(Capsule())
            .overlay(Capsule().stroke(isSelected ? Color.white.opacity(0.25) : .clear, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.18), value: isSelected)
    }

    @ViewBuilder
    private var chipBackground: some View {
        switch type {
        case .star:      Color.yellow.opacity(0.7)
        case .planet:    Color.blue.opacity(0.55)
        case .moon:      Color.gray.opacity(0.55)
        case .comet:     Color.cyan.opacity(0.55)
        case .blackHole: Color.purple.opacity(0.65)
        }
    }
}

// MARK: - CosmicButtonStyle

struct CosmicButtonStyle: ButtonStyle {
    let color: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(.white)
            .padding(.vertical, 8)
            .padding(.horizontal, 6)
            .background(color.opacity(configuration.isPressed ? 0.35 : 0.22))
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}
