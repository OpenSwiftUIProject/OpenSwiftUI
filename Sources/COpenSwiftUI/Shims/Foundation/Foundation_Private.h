//
//  Foundation_Private.h
//  COpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef Foundation_Private_h
#define Foundation_Private_h

#include "OpenSwiftUIBase.h"

#if OPENSWIFTUI_TARGET_OS_DARWIN

#import <Foundation/Foundation.h>

OPENSWIFTUI_ASSUME_NONNULL_BEGIN

@interface NSItemProvider (OpenSwiftUI_SPI)
@property (nonatomic, readonly, copy, nullable) NSString *_sanitizedSuggestedName;
@end

OPENSWIFTUI_ASSUME_NONNULL_END

#endif /* OPENSWIFTUI_TARGET_OS_DARWIN */

#endif /* Foundation_Private_h */
