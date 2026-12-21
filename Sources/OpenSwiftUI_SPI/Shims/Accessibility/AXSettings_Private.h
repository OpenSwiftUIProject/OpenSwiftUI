//
//  AXSettings_Private.h
//  OpenSwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: WIP

#ifndef AXSettings_Private_h
#define AXSettings_Private_h

#include "OpenSwiftUIBase.h"
#include "AXAutomationType.h"

#if defined(__OBJC__) && OPENSWIFTUI_TARGET_OS_DARWIN

#import <Foundation/Foundation.h>

OPENSWIFTUI_ASSUME_NONNULL_BEGIN

OPENSWIFTUI_EXTERN_C_BEGIN

OPENSWIFTUI_EXPORT
Boolean _AXSPhotosensitiveMitigationEnabled(void);

OPENSWIFTUI_EXPORT
NSNotificationName _Nullable const kAXSPhotosensitiveMitigationEnabledNotification;

#if __has_include(<UIKit/UIKit.h>)

OPENSWIFTUI_EXPORT
Boolean _AXSAccessibilityEnabled(void);

OPENSWIFTUI_EXPORT
Boolean _AXSFullKeyboardAccessEnabled(void);

OPENSWIFTUI_EXPORT
NSNotificationName _Nullable const kAXSIncreaseButtonLegibilityNotification;

OPENSWIFTUI_EXPORT
NSNotificationName _Nullable const kAXSFullKeyboardAccessEnabledNotification;

OPENSWIFTUI_EXPORT
NSNotificationName _Nullable const kAXSCommandAndControlEnabledNotification;

OPENSWIFTUI_EXPORT
NSNotificationName _Nullable const kAXSHoverTextEnabledNotification;

#endif /* __has_include(<UIKit/UIKit.h>) */

OPENSWIFTUI_EXTERN_C_END

#if __has_include(<UIKit/UIKit.h>)

@interface NSObject (OpenSwiftUIAccessibilityAutomation)
- (AXAutomationType)_accessibilityAutomationType;
@end

#endif /* __has_include(<UIKit/UIKit.h>) */

OPENSWIFTUI_ASSUME_NONNULL_END

#endif /* defined(__OBJC__) && OPENSWIFTUI_TARGET_OS_DARWIN */

#endif /* AXSettings_Private_h */
