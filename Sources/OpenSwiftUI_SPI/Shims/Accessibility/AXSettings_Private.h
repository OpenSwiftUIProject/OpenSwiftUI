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

#if defined(__OBJC__) && __has_include(<UIKit/UIKit.h>)

#import <Foundation/Foundation.h>

OPENSWIFTUI_ASSUME_NONNULL_BEGIN

OPENSWIFTUI_EXTERN_C_BEGIN

OPENSWIFTUI_EXPORT
Boolean _AXSAccessibilityEnabled(void);

OPENSWIFTUI_EXPORT
Boolean _AXSFullKeyboardAccessEnabled(void);

OPENSWIFTUI_EXPORT
NSNotificationName _Nullable const kAXSIncreaseButtonLegibilityNotification;

OPENSWIFTUI_EXPORT
NSNotificationName _Nullable const kAXSPhotosensitiveMitigationEnabledNotification;

OPENSWIFTUI_EXPORT
NSNotificationName _Nullable const kAXSFullKeyboardAccessEnabledNotification;

OPENSWIFTUI_EXPORT
NSNotificationName _Nullable const kAXSCommandAndControlEnabledNotification;

OPENSWIFTUI_EXPORT
NSNotificationName _Nullable const kAXSHoverTextEnabledNotification;

OPENSWIFTUI_EXTERN_C_END

@interface NSObject (OpenSwiftUIAccessibilityAutomation)
- (AXAutomationType)_accessibilityAutomationType;
@end

OPENSWIFTUI_ASSUME_NONNULL_END

#endif /* defined(__OBJC__) && __has_include(<UIKit/UIKit.h>) */

#endif /* AXSettings_Private_h */
