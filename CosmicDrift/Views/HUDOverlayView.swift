import SwiftUI

struct HUDOverlayView: View {

    @ObservedObject var viewModel: CosmicViewModel

    var body: some View {
        VStack(spacing: 0) {
            topBar
            Spacer()
            selectedBodyBadge
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack(spacing: 16) {
            statPill(icon: "circle.fill",   label: "\(viewModel.bodies.count)", tint: .white)
            statPill(icon: "bolt.fill",     label: collisionLabel,              tint: .orange)
            statPill(icon: "clock.fill",    label: timeLabel,                   tint: .cyan)
            Spacer()
            if viewModel.isSimulationPaused {
                Label("PAUSED", systemImage: "pause.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.yellow)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Color.yellow.opacity(0.18))
                    .clipShape(Capsule())
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .background(.ultraThinMaterial)
    }

    // MARK: - Selected Body Badge

    @ViewBuilder
    private var selectedBodyBadge: some View {
        if let body = viewModel.selectedBody {
            HStack(spacing: 10) {
                Image(systemName: body.type.sfSymbol)
                    .foregroundColor(Color(body.uiColor))
                    .font(.title3)

                VStack(alignment: .leading, spacing: 2) {
                    Text(body.name)
                        .font(.system(size: 13, weight: .semibold))
                    Text("\(body.type.displayName)  ·  mass \(Int(body.mass))")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }

                Spacer()

                Button(role: .destructive) {
                    viewModel.removeBody(id: body.id)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 14))
                        .foregroundColor(.red.opacity(0.8))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color(body.uiColor).opacity(0.4), lineWidth: 1)
            )
            .padding(.horizontal, 12)
            .padding(.bottom, 120)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    // MARK: - Helpers

    private func statPill(icon: String, label: String, tint: Color) -> some View {
        Label(label, systemImage: icon)
            .font(.system(size: 12, weight: .medium))
            .foregroundColor(tint)
    }

    private var collisionLabel: String {
        viewModel.collisionCount > 0 ? "\(viewModel.collisionCount) merges" : "0 merges"
    }

    private var timeLabel: String {
        let t = Int(viewModel.simulatedTime)
        return String(format: "%02d:%02d", t / 60, t % 60)
    }
}
