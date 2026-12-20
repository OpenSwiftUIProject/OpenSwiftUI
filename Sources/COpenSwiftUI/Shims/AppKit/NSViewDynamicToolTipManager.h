//
//  NSViewDynamicToolTipManager.h
//  COpenSwiftUI
//
//  Audited for macOS 15.5

#ifndef NSViewDynamicToolTipManager_h
#define NSViewDynamicToolTipManager_h

#include "OpenSwiftUIBase.h"

#if __has_include(<AppKit/AppKit.h>)

#import <AppKit/AppKit.h>

OPENSWIFTUI_ASSUME_NONNULL_BEGIN

@interface NSViewDynamicToolTipManager : NSObject

@property (readonly) NSView *view;

- (instancetype)initWithView:(NSView *)view;
- (void)abortToolTip;
- (CGRect)dynamicToolTipRectAtPoint:(CGPoint)point;
- (nullable NSString *)dynamicToolTipStringAtPoint:(CGPoint)point
                                      trackingRect:(CGRect *)trackingRect;
- (void)setWantsExpansionToolTips:(BOOL)wantsExpansionToolTips;

@end

OPENSWIFTUI_ASSUME_NONNULL_END

#endif /* __has_include(<AppKit/AppKit.h>) */

#endif /* NSViewDynamicToolTipManager_h */
