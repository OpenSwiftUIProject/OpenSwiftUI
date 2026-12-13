//
//  CGImageCreateCopyForImageIODestination.c
//  OpenSwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#include "CGImageCreateCopyForImageIODestination.h"

#if OPENSWIFTUI_TARGET_OS_DARWIN

#include "Shims/CoreGraphics/CoreGraphics_Private.h"
#include "Shims/ImageIO/ImageIO_Private.h"

CGImageRef _Nullable _CGImageCreateCopyForImageIODestination(CGImageRef image) {
    if (CGImageGetDecode(image) != NULL
        || CGImageGetMask(image) != NULL
        || CGImageGetMatte(image) != NULL
        || CGImageGetMaskingColors(image) != NULL) {
        CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
        CGImageRef copy = CGImageCreateByMatchingToColorSpace(image, space);
        CGColorSpaceRelease(space);
        return copy;
    }
    return CGImageRetain(image);
}

#endif
