import SwiftUI

struct ContentView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var state = appState

        VStack(spacing: 0) {
            ToolbarView(
                selectedTool: $state.selectedTool,
                showWireframe: $state.showWireframe,
                isOrthographic: $state.isOrthographic,
                onUndo: { try? appState.document.undo() },
                onRedo: { try? appState.document.redo() },
                canUndo: appState.document.commandStack.canUndo,
                canRedo: appState.document.commandStack.canRedo
            )
            .onChange(of: appState.showWireframe) { _, newValue in
                appState.renderer?.showWireframe = newValue
            }
            .onChange(of: appState.isOrthographic) { _, newValue in
                appState.renderer?.camera.isOrthographic = newValue
            }
            .onChange(of: appState.selectedTool) { _, newValue in
                handleToolSelection(newValue)
            }

            HStack(spacing: 0) {
                FeatureTreeView(
                    features: appState.document.features,
                    selectedFeatureID: $state.selectedFeatureID,
                    onDelete: { id in
                        appState.document.removeFeature(id: id)
                    },
                    onSuppress: { id in
                        let feature = appState.document.featureTree.feature(withID: id)
                        if feature?.isSuppressed == true {
                            appState.document.featureTree.unsuppress(id: id)
                        } else {
                            appState.document.featureTree.suppress(id: id)
                        }
                    },
                    rollbackIndex: appState.document.featureTree.rollbackIndex,
                    onRollback: { index in
                        appState.document.featureTree.rollback(to: index)
                    }
                )

                ZStack {
                    if let renderer = appState.renderer {
                        MetalView(renderer: renderer)
                            .ignoresSafeArea()
                    }

                    viewCubeOverlay
                }

                PropertiesPanel(
                    selectedNode: appState.renderer?.sceneNodes.first { $0.id == appState.selectedNodeID },
                    selectedFeature: appState.document.featureTree.feature(withID: appState.selectedFeatureID ?? UUID()),
                    onPropertyChanged: {}
                )
            }

            statusBar
        }
        .preferredColorScheme(.dark)
    }

    private var viewCubeOverlay: some View {
        VStack {
            HStack {
                Spacer()
                VStack(spacing: 4) {
                    viewCubeButton("Front", action: { appState.renderer?.camera.setFrontView() })
                    viewCubeButton("Top", action: { appState.renderer?.camera.setTopView() })
                    viewCubeButton("Right", action: { appState.renderer?.camera.setRightView() })
                    viewCubeButton("Iso", action: { appState.renderer?.camera.setIsometricView() })
                }
                .padding(8)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .padding(12)
            }
            Spacer()
        }
    }

    private func viewCubeButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .font(.caption2)
            .buttonStyle(.bordered)
            .controlSize(.mini)
    }

    private var statusBar: some View {
        HStack {
            Text(appState.document.name)
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer()

            Text("Objects: \(appState.renderer?.sceneNodes.count ?? 0)")
                .font(.caption)
                .foregroundStyle(.tertiary)

            Text(appState.isOrthographic ? "Ortho" : "Persp")
                .font(.caption)
                .foregroundStyle(.tertiary)

            if appState.document.isDirty {
                Circle()
                    .fill(.orange)
                    .frame(width: 6, height: 6)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .background(.ultraThinMaterial)
    }

    private func handleToolSelection(_ tool: Tool) {
        switch tool {
        case .box, .cylinder, .sphere:
            appState.addPrimitive(tool)
            appState.selectedTool = .select
        default:
            break
        }
    }
}
