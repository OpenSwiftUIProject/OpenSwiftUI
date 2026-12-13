//
//  CoreGraphics_Private.h
//  OpenSwiftUI_SPI

#pragma once

#include "OpenSwiftUIBase.h"

#if __has_include(<CoreGraphics/CoreGraphics.h>)
#include <CoreGraphics/CoreGraphics.h>

OPENSWIFTUI_ASSUME_NONNULL_BEGIN

typedef struct CGContextDelegate *CGContextDelegateRef;
typedef struct CGRenderingState *CGRenderingStateRef;
typedef struct CGGState *CGGStateRef;

OPENSWIFTUI_EXPORT
void CGContextSetBaseCTM(CGContextRef context, CGAffineTransform transform);

OPENSWIFTUI_EXPORT
CGContextDelegateRef cg_nullable CGContextGetDelegate(CGContextRef cg_nullable context);

OPENSWIFTUI_EXPORT
CGRenderingStateRef cg_nullable CGContextGetRenderingState(CGContextRef cg_nullable context);

OPENSWIFTUI_EXPORT
CGGStateRef cg_nullable CGContextGetGState(CGContextRef cg_nullable context);

OPENSWIFTUI_EXPORT
int CGContextDelegateOperation(
    CGContextDelegateRef cg_nullable delegate,
    CGRenderingStateRef cg_nullable renderingState,
    CGGStateRef cg_nullable gState,
    CFStringRef operation,
    CFTypeRef cg_nullable info
);

OPENSWIFTUI_EXPORT
bool CGImageGetHeadroom(CGImageRef cg_nullable image, float * cg_nullable headroom);

OPENSWIFTUI_EXPORT
uint32_t CGImageGetIdentifier(CGImageRef cg_nullable image);

OPENSWIFTUI_EXPORT
CGImageRef cg_nullable CGImageGetMask(CGImageRef cg_nullable image);

OPENSWIFTUI_EXPORT
CGImageRef cg_nullable CGImageGetMatte(CGImageRef cg_nullable image);

OPENSWIFTUI_EXPORT
const CGFloat * cg_nullable CGImageGetMaskingColors(CGImageRef cg_nullable image);

OPENSWIFTUI_EXPORT
void CGImageSetProperty(CGImageRef image, CFStringRef key, const void * cg_nullable value);

OPENSWIFTUI_EXPORT
size_t CGDataConsumerPutBytes(CGDataConsumerRef cg_nullable consumer, const void * cg_nullable buffer, size_t count);

OPENSWIFTUI_ASSUME_NONNULL_END

#endif /* CoreGraphics.h */
