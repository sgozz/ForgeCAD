import UIKit

enum InputMode {
    case orbit
    case pan
    case sketch
    case select
    case extrude
}

final class GestureManager {
    weak var renderer: Renderer?
    var inputMode: InputMode = .select
    var onTap: ((CGPoint) -> Void)?
    var onPencilDraw: ((CGPoint, PencilData) -> Void)?
    var onPencilHover: ((CGPoint) -> Void)?

    func setupGestures(on view: UIView) {
        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(handlePan))
        panGesture.minimumNumberOfTouches = 1
        panGesture.maximumNumberOfTouches = 2
        panGesture.allowedScrollTypesMask = .all
        view.addGestureRecognizer(panGesture)

        let pinchGesture = UIPinchGestureRecognizer(target: self, action: #selector(handlePinch))
        view.addGestureRecognizer(pinchGesture)

        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        view.addGestureRecognizer(tapGesture)

        let rotationGesture = UIRotationGestureRecognizer(target: self, action: #selector(handleRotation))
        view.addGestureRecognizer(rotationGesture)

        panGesture.delegate = self
        pinchGesture.delegate = self
        rotationGesture.delegate = self
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: gesture.view)
        let touchCount = gesture.numberOfTouches

        if touchCount == 2 {
            renderer?.camera.pan(
                deltaX: Float(-translation.x),
                deltaY: Float(translation.y)
            )
        } else if touchCount == 1 {
            switch inputMode {
            case .orbit, .select:
                renderer?.camera.orbit(
                    deltaX: Float(translation.x),
                    deltaY: Float(translation.y)
                )
            case .sketch:
                break
            case .pan:
                renderer?.camera.pan(
                    deltaX: Float(-translation.x),
                    deltaY: Float(translation.y)
                )
            case .extrude:
                break
            }
        }

        gesture.setTranslation(.zero, in: gesture.view)
    }

    @objc private func handlePinch(_ gesture: UIPinchGestureRecognizer) {
        let delta = Float(gesture.scale - 1.0) * 50
        renderer?.camera.zoom(delta: delta)
        gesture.scale = 1.0
    }

    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        let location = gesture.location(in: gesture.view)
        onTap?(location)
    }

    @objc private func handleRotation(_ gesture: UIRotationGestureRecognizer) {
        _ = gesture.rotation
        gesture.rotation = 0
    }
}

extension GestureManager: UIGestureRecognizerDelegate {
    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
    ) -> Bool {
        true
    }
}

struct PencilData {
    let force: CGFloat
    let altitudeAngle: CGFloat
    let azimuthAngle: CGFloat
    let rollAngle: CGFloat?
    let timestamp: TimeInterval
}
