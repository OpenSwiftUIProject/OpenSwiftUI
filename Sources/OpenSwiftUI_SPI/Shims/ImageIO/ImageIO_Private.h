//
//  ImageIO_Private.h
//  OpenSwiftUI_SPI

#pragma once

#include "OpenSwiftUIBase.h"

#if __has_include(<ImageIO/ImageIO.h>)
#include <ImageIO/ImageIO.h>

OPENSWIFTUI_ASSUME_NONNULL_BEGIN

OPENSWIFTUI_EXPORT
CFDataRef _Nullable CGImageCopySourceData(CGImageRef image) CF_RETURNS_RETAINED;

OPENSWIFTUI_EXPORT
CGImageRef _Nullable CGImageCreateByMatchingToColorSpace(
    CGImageRef image,
    CGColorSpaceRef colorSpace
) CF_RETURNS_RETAINED;

OPENSWIFTUI_EXPORT
const CFStringRef kCGImageSourceFailForDataNotMatchingHint;

OPENSWIFTUI_ASSUME_NONNULL_END

#endif /* ImageIO.h */
