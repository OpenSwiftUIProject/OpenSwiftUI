//
//  UIKit_Private.m
//  OpenSwiftUI_SPI
//
//  Status: WIP

#import "UIKit_Private.h"
#import "Shims/OpenSwiftUIShims.h"

#if __has_include(<UIKit/UIKit.h>)

#import <objc/message.h>
#import <objc/runtime.h>

@implementation UIFocusSystem (OpenSwiftUI_SPI)
- (void)_focusEnvironmentWillDisappear_openswiftui_safe_wrapper:(id<UIFocusEnvironment>)environment {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"_focusEnvironmentWillDisappear:", , id<UIFocusEnvironment>);
    func(self, selector, environment);
}

- (void)_focusEnvironmentDidAppear_openswiftui_safe_wrapper:(id<UIFocusEnvironment>)environment {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"_focusEnvironmentDidAppear:", , id<UIFocusEnvironment>);
    func(self, selector, environment);
}
@end

@implementation UIApplication (OpenSwiftUI_SPI)
- (void)_performBlockAfterCATransactionCommits_openswiftui_safe_wrapper:(void (^)(void))block {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"_performBlockAfterCATransactionCommits:", block(),void (^)(void));
    func(self, selector, block);
}

- (void)startedTest_openswiftui_safe_wrapper:(NSString *)name {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"startedTest:", , NSString *);
    func(self, selector, name);
}

- (void)finishedTest_openswiftui_safe_wrapper:(NSString *)name {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"finishedTest:", , NSString *);
    func(self, selector, name);
}

- (void)failedTest_openswiftui_safe_wrapper:(NSString *)name withFailure:(NSError *)failure {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"failedTest:withFailure:", , NSString *, NSError *);
    func(self, selector, name, failure);
}

- (NSString *)_launchTestName_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(NSString *, @"_launchTestName", nil);
    return func(self, selector);
}

- (void)_saveRestorationUserActivityStateForScene_openswiftui_safe_wrapper:(UIScene *)scene {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"_saveRestorationUserActivityStateForScene:", , UIScene *);
    func(self, selector, scene);
}
@end

@implementation UIView (OpenSwiftUI_SPI)
- (void)_noteTraitsDidChangeRecursively_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"_noteTraitsDidChangeRecursively", );
    func(self, selector);
}

- (UIResponder *)firstResponder_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(UIResponder *, @"firstResponder", nil);
    return func(self, selector);
}

- (BOOL)_shouldAnimatePropertyWithKey_openswiftui_safe_wrapper:(NSString *)key {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"_shouldAnimatePropertyWithKey:", NO, NSString *);
    return func(self, selector, key);
}

- (void)_setFocusInteractionEnabled_openswiftui_safe_wrapper:(BOOL)enabled {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"_setFocusInteractionEnabled:", , BOOL);
    func(self, selector, enabled);
}

- (UIViewController *)_viewControllerForAncestor_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(UIViewController *, @"_viewControllerForAncestor", nil);
    return func(self, selector);
}

+ (BOOL)_isInAnimationBlockWithAnimationsEnabled_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"_isInAnimationBlockWithAnimationsEnabled", NO);
    return func(self, selector);
}

+ (NSTimeInterval)_currentAnimationDuration_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(NSTimeInterval, @"_currentAnimationDuration", 0.0);
    return func(self, selector);
}

+ (NSInteger)_currentAnimationCurve_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(NSInteger, @"_currentAnimationCurve", 0);
    return func(self, selector);
}
@end

@implementation UIViewController (OpenSwiftUI_SPI)
- (void)_noWarn_setOverrideTraitCollection_openswiftui_safe_wrapper:(UITraitCollection *)traits forChild:(UIViewController *)child {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"_noWarn_setOverrideTraitCollection:forChild:", , UITraitCollection *, UIViewController *);
    func(self, selector, traits, child);
}

+ (UIViewController *)viewControllerForView_openswiftui_safe_wrapper:(UIView *)view {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(UIViewController *, @"viewControllerForView:", nil, UIView *);
    return func(self, selector, view);
}

- (BOOL)_shouldIgnoreChildFocusRegions_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"_shouldIgnoreChildFocusRegions", NO);
    return func(self, selector);
}

- (BOOL)_canShowWhileLocked_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"_canShowWhileLocked", NO);
    return func(self, selector);
}
@end

@implementation UITabBarController (OpenSwiftUI_SPI)
- (void)showBarWithTransition_openswiftui_safe_wrapper:(int)transition duration:(NSTimeInterval)duration {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"showBarWithTransition:duration:", , int, NSTimeInterval);
    func(self, selector, transition, duration);
}

- (void)hideBarWithTransition_openswiftui_safe_wrapper:(int)transition duration:(NSTimeInterval)duration {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"hideBarWithTransition:duration:", , int, NSTimeInterval);
    func(self, selector, transition, duration);
}
@end

#if OPENSWIFTUI_TARGET_OS_VISION
@implementation UINavigationItem (OpenSwiftUI_SPI)
- (void)_resetBackgroundOpacity_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"_resetBackgroundOpacity", );
    func(self, selector);
}

- (void)_setBackgroundOpacity_openswiftui_safe_wrapper:(double)opacity {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"_setBackgroundOpacity:", , double);
    func(self, selector, opacity);
}

- (void)_setBackgroundOpacity_openswiftui_safe_wrapper:(double)opacity animationDuration:(NSTimeInterval)duration {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"_setBackgroundOpacity:animationDuration:", , double, NSTimeInterval);
    func(self, selector, opacity, duration);
}

- (void)_setNavigationBarBackgroundVisibility_openswiftui_safe_wrapper:(NSInteger)visibility {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"_setNavigationBarBackgroundVisibility:", , NSInteger);
    func(self, selector, visibility);
}

- (void)_setNavigationBarBackgroundVisibilityOnScrollDistance_openswiftui_safe_wrapper:(double)distance {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"_setNavigationBarBackgroundVisibilityOnScrollDistance:", , double);
    func(self, selector, distance);
}
@end
#endif

@implementation UIScreen (OpenSwiftUI_SPI)
- (CGRect)_referenceBounds_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(CGRect, @"_referenceBounds", CGRectZero);
    return func(self, selector);
}
- (CGFloat)_pointsPerInch_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(CGFloat, @"_pointsPerInch", 0.0);
    return func(self, selector);
}
@end

@implementation UIWindow (OpenSwiftUI_SPI)
- (UIWindowScene *) _windowHostingScene_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(UIWindowScene *, @"_windowHostingScene", nil);
    return func(self, selector);
}
@end

@implementation UIWindowScene (OpenSwiftUI_SPI)
- (NSObject *)_focusSystemSceneComponent_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(NSObject *, @"_focusSystemSceneComponent", nil);
    return func(self, selector);
}

- (UIUserInterfaceStyle) _systemUserInterfaceStyle_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(UIUserInterfaceStyle, @"_systemUserInterfaceStyle", UIUserInterfaceStyleUnspecified);
    return func(self, selector);
}
#if OPENSWIFTUI_LINK_BACKLIGHTSERVICES
- (BLSBacklightFBSSceneEnvironment *)_backlightSceneEnvironment_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(BLSBacklightFBSSceneEnvironment *, @"_backlightSceneEnvironment", nil);
    return func(self, selector);
}
#endif
@end

@implementation UITraitCollection (OpenSwiftUI_SPI)
- (NSObject *)_environmentWrapper_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(NSObject *, @"_environmentWrapper", nil);
    return func(self, selector);
}
@end

@implementation UIBezierPath (OpenSwiftUI_SPI)
+ (instancetype)_bezierPathWithArcRoundedRect_openswiftui_safe_wrapper:(CGRect)rect cornerRadius:(CGFloat)cornerRadius {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(UIBezierPath *, @"_bezierPathWithArcRoundedRect:cornerRadius:", [self bezierPathWithRoundedRect:rect cornerRadius:cornerRadius], CGRect, CGFloat);
    return func(self, selector, rect, cornerRadius);
}
@end

void __UITextInputTraitSetForceEnableDictation(id<UITextInputTraits_Private> traits, BOOL value) {
    SEL selector = @selector(setForceEnableDictation:);
    if ([traits respondsToSelector:selector]) {
        ((void (*)(id, SEL, BOOL))objc_msgSend)(traits, selector, value);
    }
}

void __UITextInputTraitSetForceDisableDictation(id<UITextInputTraits_Private> traits, BOOL value) {
    SEL selector = @selector(setForceDisableDictation:);
    if ([traits respondsToSelector:selector]) {
        ((void (*)(id, SEL, BOOL))objc_msgSend)(traits, selector, value);
    }
}

void __UITextInputTraitSetForceSpellingDictation(id<UITextInputTraits_Private> traits, BOOL value) {
    SEL selector = @selector(setForceSpellingDictation:);
    if ([traits respondsToSelector:selector]) {
        ((void (*)(id, SEL, BOOL))objc_msgSend)(traits, selector, value);
    }
}

void __UITextInputTraitSetPreferOnlineDictation(id<UITextInputTraits_Private> traits, BOOL value) {
    SEL selector = @selector(setPreferOnlineDictation:);
    if ([traits respondsToSelector:selector]) {
        ((void (*)(id, SEL, BOOL))objc_msgSend)(traits, selector, value);
    }
}

@implementation UITextField (OpenSwiftUI_SPI)
- (NSRange)selectionRange_openswiftui_safe_wrapper {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(NSRange, @"selectionRange", NSMakeRange(NSNotFound, 0));
    return func(self, selector);
}

- (void)setSelectionRange_openswiftui_safe_wrapper:(NSRange)range {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"setSelectionRange:", , NSRange);
    func(self, selector, range);
}
@end

@implementation UITextView (OpenSwiftUI_SPI)
- (void)setAttributedPlaceholder_openswiftui_safe_wrapper:(nullable NSAttributedString *)attributedPlaceholder {
    OPENSWIFTUI_SAFE_WRAPPER_IMP(void, @"setAttributedPlaceholder:", , NSAttributedString *);
    func(self, selector, attributedPlaceholder);
}
@end

@implementation NSTextStorage (OpenSwiftUI_SPI)
- (void)coordinateEditing_openswiftui_safe_wrapper:(void (^)(NSTextStorage * _Nullable))block {
    SEL selector = NSSelectorFromString(@"coordinateEditing:");
    if ([self respondsToSelector:selector]) {
        ((void (*)(id, SEL, void (^)(NSTextStorage * _Nullable)))objc_msgSend)(self, selector, block);
        return;
    }
    [self beginEditing];
    block(self);
    [self endEditing];
}
@end

#endif /* __has_include(<UIKit/UIKit.h>) */
