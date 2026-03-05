import SwiftUI

struct FeatureTreeView: View {
    let features: [any Feature]
    @Binding var selectedFeatureID: UUID?
    var onDelete: (UUID) -> Void
    var onSuppress: (UUID) -> Void
    var rollbackIndex: Int?
    var onRollback: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Features")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(features.count)")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            Divider()

            ScrollView {
                LazyVStack(spacing: 1) {
                    ForEach(Array(features.enumerated()), id: \.element.id) { index, feature in
                        FeatureRow(
                            feature: feature,
                            index: index,
                            isSelected: feature.id == selectedFeatureID,
                            isRolledBack: rollbackIndex != nil && index >= rollbackIndex!,
                            onTap: { selectedFeatureID = feature.id },
                            onDelete: { onDelete(feature.id) },
                            onSuppress: { onSuppress(feature.id) },
                            onRollbackHere: { onRollback(index) }
                        )
                    }
                }
            }
        }
        .frame(width: 240)
        .background(.ultraThinMaterial)
    }
}

private struct FeatureRow: View {
    let feature: any Feature
    let index: Int
    let isSelected: Bool
    let isRolledBack: Bool
    var onTap: () -> Void
    var onDelete: () -> Void
    var onSuppress: () -> Void
    var onRollbackHere: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: iconName)
                .foregroundStyle(isRolledBack ? .tertiary : .secondary)
                .frame(width: 20)

            Text(feature.name)
                .font(.system(.body, design: .monospaced))
                .foregroundStyle(isRolledBack ? .tertiary : .primary)
                .strikethrough(feature.isSuppressed)

            Spacer()

            if feature.isSuppressed {
                Image(systemName: "eye.slash")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(isSelected ? Color.accentColor.opacity(0.15) : .clear)
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
        .contextMenu {
            Button("Rollback Here", action: onRollbackHere)
            Button(feature.isSuppressed ? "Unsuppress" : "Suppress", action: onSuppress)
            Divider()
            Button("Delete", role: .destructive, action: onDelete)
        }
    }

    private var iconName: String {
        switch feature {
        case is SketchFeature: return "pencil.and.ruler"
        case is ExtrudeFeature: return "arrow.up.square"
        case is RevolveFeature: return "arrow.triangle.2.circlepath"
        case is FilletFeature: return "circle.bottomhalf.filled"
        case is ChamferFeature: return "triangle.bottomhalf.filled"
        case is BooleanFeature: return "square.on.square"
        case is ShellFeature: return "rectangle.inset.filled"
        default: return "cube"
        }
    }
}
