import XCTest
import simd
@testable import ForgeCAD

final class ConstraintSolverTests: XCTestCase {
    private let solver = ConstraintSolver()

    func testCoincidentConstraintSolves() {
        var points: [UUID: SIMD2<Float>] = [:]
        let p1 = UUID()
        let p2 = UUID()
        points[p1] = SIMD2(0, 0)
        points[p2] = SIMD2(5, 3)

        let constraint = CoincidentConstraint(id: UUID(), pointA: p1, pointB: p2)
        let solved = solver.solve(points: &points, constraints: [constraint])

        XCTAssertTrue(solved)
        XCTAssertEqual(simd_distance(points[p1]!, points[p2]!), 0.0, accuracy: 1e-4)
    }

    func testHorizontalConstraintSolves() {
        var points: [UUID: SIMD2<Float>] = [:]
        let p1 = UUID()
        let p2 = UUID()
        points[p1] = SIMD2(0, 0)
        points[p2] = SIMD2(5, 3)

        let constraint = HorizontalConstraint(id: UUID(), pointA: p1, pointB: p2)
        let solved = solver.solve(points: &points, constraints: [constraint])

        XCTAssertTrue(solved)
        XCTAssertEqual(points[p1]!.y, points[p2]!.y, accuracy: 1e-4)
    }

    func testVerticalConstraintSolves() {
        var points: [UUID: SIMD2<Float>] = [:]
        let p1 = UUID()
        let p2 = UUID()
        points[p1] = SIMD2(0, 0)
        points[p2] = SIMD2(5, 3)

        let constraint = VerticalConstraint(id: UUID(), pointA: p1, pointB: p2)
        let solved = solver.solve(points: &points, constraints: [constraint])

        XCTAssertTrue(solved)
        XCTAssertEqual(points[p1]!.x, points[p2]!.x, accuracy: 1e-4)
    }

    func testDistanceConstraintSolves() {
        var points: [UUID: SIMD2<Float>] = [:]
        let p1 = UUID()
        let p2 = UUID()
        points[p1] = SIMD2(0, 0)
        points[p2] = SIMD2(1, 0)

        let constraint = DistanceConstraint(id: UUID(), pointA: p1, pointB: p2, targetDistance: 10.0)
        let solved = solver.solve(points: &points, constraints: [constraint])

        XCTAssertTrue(solved)
        let dist = simd_distance(points[p1]!, points[p2]!)
        XCTAssertEqual(dist, 10.0, accuracy: 1e-3)
    }

    func testFixedConstraintHoldsPosition() {
        var points: [UUID: SIMD2<Float>] = [:]
        let p1 = UUID()
        points[p1] = SIMD2(3, 4)
        let target = SIMD2<Float>(0, 0)

        let constraint = FixedConstraint(id: UUID(), pointID: p1, targetPosition: target)
        let solved = solver.solve(points: &points, constraints: [constraint])

        XCTAssertTrue(solved)
        XCTAssertEqual(simd_distance(points[p1]!, target), 0.0, accuracy: 1e-4)
    }

    func testMultipleConstraintsSolveSimultaneously() {
        var points: [UUID: SIMD2<Float>] = [:]
        let p1 = UUID(), p2 = UUID(), p3 = UUID()
        points[p1] = SIMD2(0, 0)
        points[p2] = SIMD2(3, 2)
        points[p3] = SIMD2(6, 1)

        let constraints: [any SketchConstraint] = [
            FixedConstraint(id: UUID(), pointID: p1, targetPosition: SIMD2(0, 0)),
            HorizontalConstraint(id: UUID(), pointA: p1, pointB: p2),
            DistanceConstraint(id: UUID(), pointA: p1, pointB: p2, targetDistance: 5.0),
        ]

        let solved = solver.solve(points: &points, constraints: constraints)

        XCTAssertTrue(solved)
        XCTAssertEqual(points[p1]!.y, points[p2]!.y, accuracy: 1e-3)
        let dist = simd_distance(points[p1]!, points[p2]!)
        XCTAssertEqual(dist, 5.0, accuracy: 1e-2)
    }

    func testDOFCalculation() {
        let constraints: [any SketchConstraint] = [
            FixedConstraint(id: UUID(), pointID: UUID(), targetPosition: .zero),
            HorizontalConstraint(id: UUID(), pointA: UUID(), pointB: UUID()),
            DistanceConstraint(id: UUID(), pointA: UUID(), pointB: UUID(), targetDistance: 5),
        ]

        let status = solver.computeStatus(totalPoints: 3, fixedPointCount: 0, constraints: constraints)

        // 3 points × 2 DOF = 6 total, constraints remove 2+1+1 = 4
        if case .underConstrained(let dof) = status {
            XCTAssertEqual(dof, 2)
        } else {
            XCTFail("Expected under-constrained")
        }
    }
}

final class SketchPlaneTests: XCTestCase {

    func testProjectAndLiftRoundTrip() {
        let plane = SketchPlane.xz
        let worldPoint = SIMD3<Float>(3, 0, 7)

        let sketch2D = plane.projectToSketch(worldPoint)
        let recovered = plane.liftToWorld(sketch2D)

        XCTAssertEqual(simd_distance(worldPoint, recovered), 0.0, accuracy: 1e-5)
    }

    func testRayIntersection() {
        let plane = SketchPlane.xz
        let rayOrigin = SIMD3<Float>(0, 10, 0)
        let rayDir = SIMD3<Float>(0, -1, 0)

        let hit = plane.intersectRay(origin: rayOrigin, direction: rayDir)

        XCTAssertNotNil(hit)
        XCTAssertEqual(hit!.y, 0.0, accuracy: 1e-5)
    }

    func testParallelRayNoIntersection() {
        let plane = SketchPlane.xz
        let rayOrigin = SIMD3<Float>(0, 10, 0)
        let rayDir = SIMD3<Float>(1, 0, 0)

        let hit = plane.intersectRay(origin: rayOrigin, direction: rayDir)
        XCTAssertNil(hit)
    }
}

final class BRepBodyTests: XCTestCase {

    func testBoundingBox() {
        let body = BRepBody(
            id: UUID(),
            faces: [],
            edges: [],
            vertices: [
                BRepVertex(id: UUID(), position: SIMD3(-1, -2, -3)),
                BRepVertex(id: UUID(), position: SIMD3(4, 5, 6)),
                BRepVertex(id: UUID(), position: SIMD3(0, 0, 0)),
            ]
        )

        let (minP, maxP) = body.boundingBox
        XCTAssertEqual(minP.x, -1, accuracy: 1e-6)
        XCTAssertEqual(minP.y, -2, accuracy: 1e-6)
        XCTAssertEqual(minP.z, -3, accuracy: 1e-6)
        XCTAssertEqual(maxP.x, 4, accuracy: 1e-6)
        XCTAssertEqual(maxP.y, 5, accuracy: 1e-6)
        XCTAssertEqual(maxP.z, 6, accuracy: 1e-6)
    }

    func testManifoldCheck() {
        let faceA = UUID(), faceB = UUID()
        let body = BRepBody(
            id: UUID(),
            faces: [
                BRepFace(id: faceA, surfaceType: .plane, edgeLoopIDs: []),
                BRepFace(id: faceB, surfaceType: .plane, edgeLoopIDs: []),
            ],
            edges: [
                BRepEdge(id: UUID(), curveType: .line, startVertexID: UUID(), endVertexID: UUID(), adjacentFaceIDs: [faceA, faceB]),
            ],
            vertices: []
        )

        XCTAssertTrue(body.isManifold)
    }

    func testNonManifoldEdge() {
        let body = BRepBody(
            id: UUID(),
            faces: [],
            edges: [
                BRepEdge(id: UUID(), curveType: .line, startVertexID: UUID(), endVertexID: UUID(), adjacentFaceIDs: [UUID()]),
            ],
            vertices: []
        )

        XCTAssertFalse(body.isManifold)
    }
}

final class STLExporterTests: XCTestCase {

    func testBinaryExportSize() {
        let triangles = [
            STLExporter.Triangle(
                normal: SIMD3(0, 0, 1),
                v0: SIMD3(0, 0, 0),
                v1: SIMD3(1, 0, 0),
                v2: SIMD3(0, 1, 0)
            ),
        ]

        let data = STLExporter.exportBinary(triangles: triangles)

        // 80 (header) + 4 (count) + 50 per triangle
        XCTAssertEqual(data.count, 80 + 4 + 50)
    }

    func testASCIIExportContainsSolid() {
        let triangles = [
            STLExporter.Triangle(
                normal: SIMD3(0, 0, 1),
                v0: .zero, v1: SIMD3(1, 0, 0), v2: SIMD3(0, 1, 0)
            ),
        ]

        let ascii = STLExporter.exportASCII(triangles: triangles, name: "test")
        XCTAssertTrue(ascii.hasPrefix("solid test"))
        XCTAssertTrue(ascii.hasSuffix("endsolid test\n"))
        XCTAssertTrue(ascii.contains("facet normal"))
    }
}

final class CommandStackTests: XCTestCase {

    func testUndoRedo() throws {
        let document = CADDocument()
        let stack = CommandStack()

        let feature = SketchFeature(
            id: UUID(),
            name: "Test Sketch",
            planeOrigin: .zero,
            planeNormal: SIMD3(0, 0, 1)
        )

        let command = AddFeatureCommand(feature: feature)
        try stack.execute(command, on: document)

        XCTAssertEqual(document.features.count, 1)
        XCTAssertTrue(stack.canUndo)
        XCTAssertFalse(stack.canRedo)

        try stack.undo(on: document)
        XCTAssertEqual(document.features.count, 0)
        XCTAssertFalse(stack.canUndo)
        XCTAssertTrue(stack.canRedo)

        try stack.redo(on: document)
        XCTAssertEqual(document.features.count, 1)
    }
}

final class MatrixTests: XCTestCase {

    func testIdentityMultiplication() {
        let point = SIMD4<Float>(1, 2, 3, 1)
        let result = float4x4.identity * point
        XCTAssertEqual(result.x, 1, accuracy: 1e-6)
        XCTAssertEqual(result.y, 2, accuracy: 1e-6)
        XCTAssertEqual(result.z, 3, accuracy: 1e-6)
    }

    func testTranslation() {
        let t = float4x4.translation(SIMD3(10, 20, 30))
        let point = SIMD4<Float>(0, 0, 0, 1)
        let result = t * point
        XCTAssertEqual(result.x, 10, accuracy: 1e-6)
        XCTAssertEqual(result.y, 20, accuracy: 1e-6)
        XCTAssertEqual(result.z, 30, accuracy: 1e-6)
    }

    func testScaling() {
        let s = float4x4.scale(SIMD3(2, 3, 4))
        let point = SIMD4<Float>(1, 1, 1, 1)
        let result = s * point
        XCTAssertEqual(result.x, 2, accuracy: 1e-6)
        XCTAssertEqual(result.y, 3, accuracy: 1e-6)
        XCTAssertEqual(result.z, 4, accuracy: 1e-6)
    }
}
