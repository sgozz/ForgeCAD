import SwiftUI

enum Tool: String, CaseIterable {
    case select = "arrow.up.left.and.arrow.down.right"
    case sketch = "pencil.and.ruler"
    case box = "cube"
    case cylinder = "cylinder"
    case sphere = "globe"
    case extrude = "arrow.up.square"
    case revolve = "arrow.triangle.2.circlepath"
    case fillet = "circle.bottomhalf.filled"
    case chamfer = "triangle.bottomhalf.filled"
    case boolean = "square.on.square"
    case measure = "ruler"

    var label: String {
        switch self {
        case .select: return "Select"
        case .sketch: return "Sketch"
        case .box: return "Box"
        case .cylinder: return "Cylinder"
        case .sphere: return "Sphere"
        case .extrude: return "Extrude"
        case .revolve: return "Revolve"
        case .fillet: return "Fillet"
        case .chamfer: return "Chamfer"
        case .boolean: return "Boolean"
        case .measure: return "Measure"
        }
    }
}

struct ToolbarView: View {
    @Binding var selectedTool: Tool
    @Binding var showWireframe: Bool
    @Binding var isOrthographic: Bool

    var onUndo: () -> Void
    var onRedo: () -> Void
    var canUndo: Bool
    var canRedo: Bool

    var body: some View {
        HStack(spacing: 2) {
            toolGroup("Primitives", tools: [.box, .cylinder, .sphere])
            Divider().frame(height: 30).padding(.horizontal, 4)
            toolGroup("Operations", tools: [.sketch, .extrude, .revolve])
            Divider().frame(height: 30).padding(.horizontal, 4)
            toolGroup("Modify", tools: [.fillet, .chamfer, .boolean])
            Divider().frame(height: 30).padding(.horizontal, 4)
            toolGroup("Tools", tools: [.select, .measure])

            Spacer()

            HStack(spacing: 8) {
                Button(action: onUndo) {
                    Image(systemName: "arrow.uturn.backward")
                }.disabled(!canUndo)

                Button(action: onRedo) {
                    Image(systemName: "arrow.uturn.forward")
                }.disabled(!canRedo)

                Divider().frame(height: 30)

                Toggle(isOn: $showWireframe) {
                    Image(systemName: "square.grid.3x3")
                }.toggleStyle(.button)

                Button {
                    isOrthographic.toggle()
                } label: {
                    Image(systemName: isOrthographic ? "square.dashed" : "cube.transparent")
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial)
    }

    private func toolGroup(_ name: String, tools: [Tool]) -> some View {
        HStack(spacing: 2) {
            ForEach(tools, id: \.self) { tool in
                Button {
                    selectedTool = tool
                } label: {
                    Image(systemName: tool.rawValue)
                        .frame(width: 36, height: 36)
                        .background(selectedTool == tool ? Color.accentColor.opacity(0.2) : .clear)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
                .help(tool.label)
            }
        }
    }
}
