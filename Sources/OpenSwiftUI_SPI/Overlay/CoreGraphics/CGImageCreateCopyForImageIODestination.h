//
//  CGImageCreateCopyForImageIODestination.h
//  OpenSwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef CGImageCreateCopyForImageIODestination_h
#define CGImageCreateCopyForImageIODestination_h

#include "OpenSwiftUIBase.h"

#if OPENSWIFTUI_TARGET_OS_DARWIN

#include <CoreGraphics/CoreGraphics.h>

OPENSWIFTUI_ASSUME_NONNULL_BEGIN
OPENSWIFTUI_EXTERN_C_BEGIN
OPENSWIFTUI_IMPLICIT_BRIDGING_ENABLED

OPENSWIFTUI_EXPORT
CGImageRef _Nullable _CGImageCreateCopyForImageIODestination(CGImageRef image) CF_RETURNS_RETAINED;

OPENSWIFTUI_IMPLICIT_BRIDGING_DISABLED
OPENSWIFTUI_EXTERN_C_END
OPENSWIFTUI_ASSUME_NONNULL_END

#endif /* OPENSWIFTUI_TARGET_OS_DARWIN */

#endif /* CGImageCreateCopyForImageIODestination_h */
