import SwiftUI

struct PropertiesPanel: View {
    let selectedNode: RenderNode?
    let selectedFeature: (any Feature)?
    var onPropertyChanged: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Properties")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            Divider()

            if let node = selectedNode {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        transformSection(node)
                        materialSection(node)
                    }
                    .padding(12)
                }
            } else {
                VStack {
                    Spacer()
                    Text("No selection")
                        .foregroundStyle(.tertiary)
                    Spacer()
                }
            }
        }
        .frame(width: 260)
        .background(.ultraThinMaterial)
    }

    @ViewBuilder
    private func transformSection(_ node: RenderNode) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Transform")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            LabeledVector("Position", value: node.position)
            LabeledVector("Rotation", value: node.rotation * (180 / .pi))
            LabeledVector("Scale", value: node.scale)
        }
    }

    @ViewBuilder
    private func materialSection(_ node: RenderNode) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Material")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            ColorDisplay("Color", color: node.material.baseColor)
            PropertyRow("Metallic", value: node.material.metallic)
            PropertyRow("Roughness", value: node.material.roughness)
            PropertyRow("Opacity", value: node.material.opacity)
        }
    }
}

private struct LabeledVector: View {
    let label: String
    let value: SIMD3<Float>

    init(_ label: String, value: SIMD3<Float>) {
        self.label = label
        self.value = value
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption).foregroundStyle(.tertiary)
            HStack(spacing: 8) {
                AxisValue("X", value: value.x, color: .red)
                AxisValue("Y", value: value.y, color: .green)
                AxisValue("Z", value: value.z, color: .blue)
            }
        }
    }
}

private struct AxisValue: View {
    let label: String
    let value: Float
    let color: Color

    init(_ label: String, value: Float, color: Color) {
        self.label = label
        self.value = value
        self.color = color
    }

    var body: some View {
        HStack(spacing: 2) {
            Text(label).font(.caption2).foregroundStyle(color)
            Text(String(format: "%.2f", value))
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.primary)
        }
    }
}

private struct PropertyRow: View {
    let label: String
    let value: Float

    init(_ label: String, value: Float) {
        self.label = label
        self.value = value
    }

    var body: some View {
        HStack {
            Text(label).font(.caption).foregroundStyle(.tertiary)
            Spacer()
            Text(String(format: "%.2f", value))
                .font(.system(.caption, design: .monospaced))
        }
    }
}

private struct ColorDisplay: View {
    let label: String
    let color: SIMD3<Float>

    init(_ label: String, color: SIMD3<Float>) {
        self.label = label
        self.color = color
    }

    var body: some View {
        HStack {
            Text(label).font(.caption).foregroundStyle(.tertiary)
            Spacer()
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(red: Double(color.x), green: Double(color.y), blue: Double(color.z)))
                .frame(width: 24, height: 16)
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(.quaternary, lineWidth: 0.5)
                )
        }
    }
}
