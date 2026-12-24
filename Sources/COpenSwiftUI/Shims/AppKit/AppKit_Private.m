//
//  AppKit_Private.m
//  OpenSwiftUI_SPI
//
//  Status: WIP

#import "AppKit_Private.h"
#import "Shims/OpenSwiftUIShims.h"

#if __has_include(<AppKit/AppKit.h>)

#import <objc/message.h>
#import <objc/runtime.h>

Class _Nullable AXNSTableRowClass(void) {
    static Class tableRowClass;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        tableRowClass = NSClassFromString(@"NSTableRow");
    });
    return tableRowClass;
}

Class _Nullable AXNSTableViewCellMockElementClass(void) {
    static Class tableViewCellMockElementClass;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        tableViewCellMockElementClass = NSClassFromString(@"NSTableViewCellMockElement");
    });
    return tableViewCellMockElementClass;
}

BOOL _OpenSwiftUI_AppIsViewBridgeService(void) {
    Class serviceViewControllerClass = NSClassFromString(@"NSServiceViewController");
    SEL selector = @selector(currentAppIsViewService);
    if (serviceViewControllerClass != nil && [serviceViewControllerClass respondsToSelector:selector]) {
        return ((BOOL (*)(Class, SEL))objc_msgSend)(serviceViewControllerClass, selector);
    }
    return NO;
}

@implementation NSAppearance (OpenSwiftUI_SPI)
- (CGSize)_frameSizeForWidget_openswiftui_safe_wrapper:(NSDictionary *)options {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(CGSize, @"_frameSizeForWidget:", CGSizeZero, NSDictionary *);
    return func(self, selector, options);
}

- (NSEdgeInsets)_alignmentRectInsetsForWidget_openswiftui_safe_wrapper:(NSDictionary *)options {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(NSEdgeInsets, @"_alignmentRectInsetsForWidget:", NSEdgeInsetsZero, NSDictionary *);
    return func(self, selector, options);
}
@end

@implementation NSColor (OpenSwiftUI_SPI)
- (nullable NSColor *)_colorForSelectedTextBackground_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(NSColor *, @"_colorForSelectedTextBackground", nil);
    return func(self, selector);
}
@end

@implementation NSWorkspace (OpenSwiftUI_SPI)
- (BOOL)accessibilityDisplayShouldShowToolbarButtonShapes_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"accessibilityDisplayShouldShowToolbarButtonShapes", NO);
    return func(self, selector);
}

- (BOOL)accessibilityDisplayShouldReduceHoverReveal_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"accessibilityDisplayShouldReduceHoverReveal", NO);
    return func(self, selector);
}
@end

@implementation NSView (OpenSwiftUI_SPI)
- (NSViewSemanticContext)_effectiveSemanticContext_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(NSViewSemanticContext, @"_effectiveSemanticContext", NSViewSemanticContextUnspecified);
    return func(self, selector);
}
@end

@implementation NSWindow (OpenSwiftUI_SPI)
- (BOOL)_hasActiveAppearanceIgnoringKeyFocus_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"_hasActiveAppearanceIgnoringKeyFocus", YES);
    return func(self, selector);
}

- (BOOL)hasMainAppearance_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"hasMainAppearance", self.isMainWindow);
    return func(self, selector);
}

- (BOOL)hasKeyAppearance_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"hasKeyAppearance", self.isKeyWindow);
    return func(self, selector);
}

- (void)_accessibilitySetSwiftUIDelegate_openswiftui_safe_wrapper:(nullable id<NSWindowSwiftUIDelegate>)delegate {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"_accessibilitySetSwiftUIDelegate:", , id<NSWindowSwiftUIDelegate>);
    func(self, selector, delegate);
}
@end

@implementation NSApplication (OpenSwiftUI_SPI)

- (void)markAppLaunchComplete_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"markAppLaunchComplete",);
    func(self, selector);
}

- (void)startedTest_openswiftui_safe_wrapper:(NSString *)name {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"startedTest:", , NSString *);
    func(self, selector, name);
}

- (void)finishedTest_openswiftui_safe_wrapper:(NSString *)name extraResults:(nullable id)extraResults {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"finishedTest:extraResults:", , NSString *, id);
    func(self, selector, name, extraResults);
}

- (void)failedTest_openswiftui_safe_wrapper:(NSString *)name withFailure:(NSError *)failure {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"failedTest:withFailure:", , NSString *, NSError *);
    func(self, selector, name, failure);
}
@end

@implementation NSMenu (OpenSwiftUI_SPI)
+ (void)_setAlwaysCallDelegateBeforeSidebandUpdaters_openswiftui_safe_wrapper:(BOOL)value {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"_setAlwaysCallDelegateBeforeSidebandUpdaters:", , BOOL);
    func(self, selector, value);
}

+ (void)_setAlwaysInstallWindowTabItems_openswiftui_safe_wrapper:(BOOL)value {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"_setAlwaysInstallWindowTabItems:", , BOOL);
    func(self, selector, value);
}
@end

@implementation NSDocumentController (OpenSwiftUI_SPI)
+ (void)_setUsingModernDocuments_openswiftui_safe_wrapper:(BOOL)value {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"_setUsingModernDocuments:", , BOOL);
    func(self, selector, value);
}
@end

@implementation NSWindow (OpenSwiftUITitlebar)
- (void)setTitlebarHidden_openswiftui_safe_wrapper:(BOOL)hidden {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"setTitlebarHidden:", , BOOL);
    func(self, selector, hidden);
}

- (void)setTitlebarAlphaValue_openswiftui_safe_wrapper:(double)value animated:(BOOL)animated {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"setTitlebarAlphaValue:", , double);
    if (animated) {
        // The animator proxy must receive the original setter.
        ((Func)objc_msgSend)(self.animator, selector, value);
    } else {
        func(self, selector, value);
    }
}
@end

@implementation NSPopover (OpenSwiftUI_SPI)
- (void)setSafeAreaContentSize_openswiftui_safe_wrapper:(NSSize)size {
    SEL selector = NSSelectorFromString(@"setSafeAreaContentSize:");
    if ([self respondsToSelector:selector]) {
        ((void (*)(id, SEL, NSSize))objc_msgSend)(self, selector, size);
    } else {
        self.contentSize = size;
    }
}
@end

#endif /* __has_include(<AppKit/AppKit.h>) */
