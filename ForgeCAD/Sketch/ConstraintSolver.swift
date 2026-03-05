import Foundation
import simd

enum ConstraintStatus {
    case fullyConstrained
    case underConstrained(dof: Int)
    case overConstrained
}

final class ConstraintSolver {

    private let maxIterations = 500
    private let convergenceThreshold: Float = 1e-10
    private let initialStepSize: Float = 0.5

    func solve(
        points: inout [UUID: SIMD2<Float>],
        constraints: [any SketchConstraint],
        fixedPoints: Set<UUID> = []
    ) -> Bool {
        var stepSize = initialStepSize

        for iteration in 0..<maxIterations {
            let totalLoss = constraints.reduce(Float(0)) { $0 + $1.lossValue(points: points) }

            if totalLoss < convergenceThreshold {
                return true
            }

            var combinedGradient: [UUID: SIMD2<Float>] = [:]

            for constraint in constraints {
                let grad = constraint.gradient(points: points)
                for (pid, g) in grad {
                    if fixedPoints.contains(pid) { continue }
                    combinedGradient[pid, default: .zero] += g
                }
            }

            // Adaptive step size (simple backtracking line search)
            let currentLoss = totalLoss
            var testPoints = points

            for (pid, g) in combinedGradient {
                testPoints[pid] = (testPoints[pid] ?? .zero) - stepSize * g
            }

            let newLoss = constraints.reduce(Float(0)) { $0 + $1.lossValue(points: testPoints) }

            if newLoss < currentLoss {
                points = testPoints
                stepSize = min(stepSize * 1.1, 2.0)
            } else {
                stepSize *= 0.5
                if stepSize < 1e-8 { return false }
            }

            // BFGS would go here for production — gradient descent as MVP baseline
            _ = iteration
        }

        let finalLoss = constraints.reduce(Float(0)) { $0 + $1.lossValue(points: points) }
        return finalLoss < 1e-4
    }

    func computeStatus(
        totalPoints: Int,
        fixedPointCount: Int,
        constraints: [any SketchConstraint]
    ) -> ConstraintStatus {
        // DOF = 2 * freePoints - Σ(constraint DOF removed)
        let freePoints = totalPoints - fixedPointCount
        let totalDOF = 2 * freePoints
        let constrainedDOF = constraints.reduce(0) { $0 + $1.degreesOfFreedomRemoved }
        let remainingDOF = totalDOF - constrainedDOF

        switch remainingDOF {
        case 0: return .fullyConstrained
        case 1...: return .underConstrained(dof: remainingDOF)
        default: return .overConstrained
        }
    }
}
