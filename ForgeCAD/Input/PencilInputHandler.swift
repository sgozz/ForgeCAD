import UIKit

final class PencilInputHandler {
    var onPencilDown: ((SIMD2<Float>, PencilData) -> Void)?
    var onPencilMoved: ((SIMD2<Float>, PencilData) -> Void)?
    var onPencilUp: ((SIMD2<Float>, PencilData) -> Void)?
    var onPencilHover: ((SIMD2<Float>) -> Void)?

    private var isPencilDown = false

    func handleTouches(_ touches: Set<UITouch>, event: UIEvent?, in view: UIView, phase: TouchPhase) {
        for touch in touches {
            guard touch.type == .pencil else { continue }

            let location = touch.location(in: view)
            let point = SIMD2<Float>(Float(location.x), Float(location.y))

            let data = PencilData(
                force: touch.force,
                altitudeAngle: touch.altitudeAngle,
                azimuthAngle: touch.azimuthAngle(in: view),
                rollAngle: pencilRollAngle(from: touch),
                timestamp: touch.timestamp
            )

            switch phase {
            case .began:
                isPencilDown = true
                onPencilDown?(point, data)
            case .moved:
                if isPencilDown {
                    onPencilMoved?(point, data)

                    if let predicted = event?.predictedTouches(for: touch) {
                        for pt in predicted {
                            let pLoc = pt.location(in: view)
                            let pPoint = SIMD2<Float>(Float(pLoc.x), Float(pLoc.y))
                            onPencilMoved?(pPoint, PencilData(
                                force: pt.force,
                                altitudeAngle: pt.altitudeAngle,
                                azimuthAngle: pt.azimuthAngle(in: view),
                                rollAngle: nil,
                                timestamp: pt.timestamp
                            ))
                        }
                    }
                }
            case .ended, .cancelled:
                isPencilDown = false
                onPencilUp?(point, data)
            }
        }
    }

    private func pencilRollAngle(from touch: UITouch) -> CGFloat? {
        if #available(iOS 16.1, *) {
            return touch.rollAngle
        }
        return nil
    }

    enum TouchPhase {
        case began, moved, ended, cancelled
    }
}
