import SwiftUI

struct BodyListSheet: View {

    @ObservedObject var viewModel: CosmicViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.bodies.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .navigationTitle("Bodies (\(viewModel.bodies.count))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .destructiveAction) {
                    Button(role: .destructive) {
                        viewModel.clearScene()
                        dismiss()
                    } label: {
                        Label("Clear All", systemImage: "trash")
                    }
                    .disabled(viewModel.bodies.isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    // MARK: - List

    private var list: some View {
        List {
            summarySection
            ForEach(viewModel.bodies) { body in
                BodyRow(item: body, isSelected: viewModel.selectedBodyID == body.id) {
                    viewModel.selectBody(id: body.id)
                    dismiss()
                }
            }
            .onDelete { indexSet in
                for idx in indexSet {
                    viewModel.removeBody(id: viewModel.bodies[idx].id)
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    // MARK: - Summary

    private var summarySection: some View {
        Section {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Total Mass")
                        .font(.caption).foregroundColor(.secondary)
                    Text(String(format: "%.0f", viewModel.totalMass))
                        .font(.headline)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Merges")
                        .font(.caption).foregroundColor(.secondary)
                    Text("\(viewModel.collisionCount)")
                        .font(.headline)
                }
            }
            .padding(.vertical, 4)

            // Breakdown by type
            ForEach(viewModel.bodyCountByType, id: \.0) { type, count in
                HStack {
                    Image(systemName: type.sfSymbol)
                        .foregroundColor(.secondary)
                        .frame(width: 22)
                    Text(type.displayName)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(count)")
                        .font(.system(size: 14, weight: .semibold))
                }
                .font(.system(size: 14))
            }
        } header: {
            Text("Summary")
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "sparkles")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text("No bodies yet")
                .font(.headline)
            Text("Tap the scene to spawn celestial bodies,\nor use the Solar System preset.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

// MARK: - BodyRow

struct BodyRow: View {
    let item: CelestialBody
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Circle()
                    .fill(Color(item.uiColor))
                    .frame(width: 36, height: 36)
                    .overlay(
                        Image(systemName: item.type.sfSymbol)
                            .font(.system(size: 14))
                            .foregroundColor(.white.opacity(0.85))
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.primary)
                    Text("\(item.type.displayName)  ·  mass \(Int(item.mass))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.blue)
                        .font(.system(size: 18))
                }
            }
        }
        .buttonStyle(.plain)
    }
}
