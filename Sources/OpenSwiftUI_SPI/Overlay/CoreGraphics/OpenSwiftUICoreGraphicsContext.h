//
//  OpenSwiftUICoreGraphicsContext.h
//  OpenSwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef OpenSwiftUICoreGraphicsContext_h
#define OpenSwiftUICoreGraphicsContext_h

#include "OpenSwiftUIBase.h"

#if OPENSWIFTUI_TARGET_OS_DARWIN

#include <CoreGraphics/CoreGraphics.h>

OPENSWIFTUI_ASSUME_NONNULL_BEGIN

OPENSWIFTUI_EXTERN_C_BEGIN

OPENSWIFTUI_EXPORT
void _CGContextSetShapeDistance(CGContextRef ctx, CGFloat distance);

OPENSWIFTUI_EXTERN_C_END

OPENSWIFTUI_SWIFT_NAME(CoreGraphicsContext)
@interface OpenSwiftUICoreGraphicsContext : NSObject

@property (class, nonatomic, readonly, nullable) OpenSwiftUICoreGraphicsContext *current;
@property (nonatomic, readonly) CGContextRef CGContext;

- (instancetype)initWithCGContext:(CGContextRef)ctx;
- (void)push;
- (void)pop;

@end

OPENSWIFTUI_ASSUME_NONNULL_END

#endif

#endif /* OpenSwiftUICoreGraphicsContext_h */
