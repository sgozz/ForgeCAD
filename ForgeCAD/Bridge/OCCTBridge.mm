#import "OCCTBridge.h"

// When OCCT is integrated, uncomment these:
// #include <BRepPrimAPI_MakeBox.hxx>
// #include <BRepPrimAPI_MakeCylinder.hxx>
// #include <BRepPrimAPI_MakeSphere.hxx>
// #include <BRepPrimAPI_MakeCone.hxx>
// #include <BRepAlgoAPI_Fuse.hxx>
// #include <BRepAlgoAPI_Cut.hxx>
// #include <BRepAlgoAPI_Common.hxx>
// #include <BRepFilletAPI_MakeFillet.hxx>
// #include <BRepFilletAPI_MakeChamfer.hxx>
// #include <BRepPrimAPI_MakePrism.hxx>
// #include <BRepMesh_IncrementalMesh.hxx>
// #include <STEPControl_Writer.hxx>
// #include <STEPControl_Reader.hxx>
// #include <TopExp_Explorer.hxx>
// #include <BRep_Tool.hxx>
// #include <TopoDS.hxx>

@implementation OCCTMeshData {
    NSData *_vertexData;
    NSData *_indexData;
}

- (instancetype)initWithVertexData:(NSData *)vertexData
                         indexData:(NSData *)indexData
                       vertexCount:(NSInteger)vertexCount
                        indexCount:(NSInteger)indexCount {
    self = [super init];
    if (self) {
        _vertexData = vertexData;
        _indexData = indexData;
        _vertexCount = vertexCount;
        _indexCount = indexCount;
    }
    return self;
}

@end

@implementation OCCTBridge

+ (BOOL)isAvailable {
    // Returns YES when OCCT is compiled and linked
    return NO;
}

+ (nullable OCCTMeshData *)makeBoxWithWidth:(float)width
                                     height:(float)height
                                      depth:(float)depth {
    // TODO: Implement with BRepPrimAPI_MakeBox + BRepMesh_IncrementalMesh
    // BRepPrimAPI_MakeBox makeBox(width, height, depth);
    // TopoDS_Shape shape = makeBox.Shape();
    // BRepMesh_IncrementalMesh mesh(shape, 0.1);
    // ... extract vertices/indices from triangulation ...
    return nil;
}

+ (nullable OCCTMeshData *)makeCylinderWithRadius:(float)radius
                                           height:(float)height {
    return nil;
}

+ (nullable OCCTMeshData *)makeSphereWithRadius:(float)radius {
    return nil;
}

+ (nullable OCCTMeshData *)makeConeWithRadius:(float)radius
                                       height:(float)height {
    return nil;
}

+ (nullable OCCTMeshData *)fuseShape:(OCCTMeshData *)shape1
                           withShape:(OCCTMeshData *)shape2 {
    return nil;
}

+ (nullable OCCTMeshData *)cutShape:(OCCTMeshData *)shape1
                          withShape:(OCCTMeshData *)shape2 {
    return nil;
}

+ (nullable OCCTMeshData *)intersectShape:(OCCTMeshData *)shape1
                                withShape:(OCCTMeshData *)shape2 {
    return nil;
}

+ (nullable OCCTMeshData *)filletShape:(OCCTMeshData *)shape
                            edgeIndices:(NSArray<NSNumber *> *)edgeIndices
                                 radius:(float)radius {
    return nil;
}

+ (nullable OCCTMeshData *)chamferShape:(OCCTMeshData *)shape
                             edgeIndices:(NSArray<NSNumber *> *)edgeIndices
                                distance:(float)distance {
    return nil;
}

+ (nullable OCCTMeshData *)extrudeProfile:(NSArray<NSValue *> *)profilePoints
                                 distance:(float)distance
                                direction:(NSArray<NSNumber *> *)direction {
    return nil;
}

+ (nullable NSData *)exportSTEP:(OCCTMeshData *)shape {
    return nil;
}

+ (nullable OCCTMeshData *)importSTEP:(NSData *)stepData {
    return nil;
}

@end
