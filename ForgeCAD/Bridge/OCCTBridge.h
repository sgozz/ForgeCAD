#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface OCCTMeshData : NSObject
@property (nonatomic, readonly) NSData *vertexData;
@property (nonatomic, readonly) NSData *indexData;
@property (nonatomic, readonly) NSInteger vertexCount;
@property (nonatomic, readonly) NSInteger indexCount;
@end

@interface OCCTBridge : NSObject

+ (BOOL)isAvailable;

+ (nullable OCCTMeshData *)makeBoxWithWidth:(float)width
                                     height:(float)height
                                      depth:(float)depth;

+ (nullable OCCTMeshData *)makeCylinderWithRadius:(float)radius
                                           height:(float)height;

+ (nullable OCCTMeshData *)makeSphereWithRadius:(float)radius;

+ (nullable OCCTMeshData *)makeConeWithRadius:(float)radius
                                       height:(float)height;

+ (nullable OCCTMeshData *)fuseShape:(OCCTMeshData *)shape1
                           withShape:(OCCTMeshData *)shape2;

+ (nullable OCCTMeshData *)cutShape:(OCCTMeshData *)shape1
                          withShape:(OCCTMeshData *)shape2;

+ (nullable OCCTMeshData *)intersectShape:(OCCTMeshData *)shape1
                                withShape:(OCCTMeshData *)shape2;

+ (nullable OCCTMeshData *)filletShape:(OCCTMeshData *)shape
                            edgeIndices:(NSArray<NSNumber *> *)edgeIndices
                                 radius:(float)radius;

+ (nullable OCCTMeshData *)chamferShape:(OCCTMeshData *)shape
                             edgeIndices:(NSArray<NSNumber *> *)edgeIndices
                                distance:(float)distance;

+ (nullable OCCTMeshData *)extrudeProfile:(NSArray<NSValue *> *)profilePoints
                                 distance:(float)distance
                                direction:(NSArray<NSNumber *> *)direction;

+ (nullable NSData *)exportSTEP:(OCCTMeshData *)shape;
+ (nullable OCCTMeshData *)importSTEP:(NSData *)stepData;

@end

NS_ASSUME_NONNULL_END
