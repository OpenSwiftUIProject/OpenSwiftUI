//
//  UIKit_Private.h
//  OpenSwiftUI_SPI
//
//  Status: WIP

#ifndef UIKit_Private_h
#define UIKit_Private_h

#include "OpenSwiftUIBase.h"

#if __has_include(<UIKit/UIKit.h>)

#import <UIKit/UIKit.h>

#if OPENSWIFTUI_LINK_BACKLIGHTSERVICES
#include <BacklightServices/BLSBacklightFBSSceneEnvironment.h>
#endif

OPENSWIFTUI_ASSUME_NONNULL_BEGIN

@interface NSObject (OpenSwiftUIAccessibility)
- (nullable UITextRange *)_textRangeFromNSRange:(NSRange)range OPENSWIFTUI_SWIFT_NAME(_textRange(from:));
- (NSRange)_nsrangeForTextRange:(UITextRange *)range OPENSWIFTUI_SWIFT_NAME(_nsrange(for:));
- (nullable id)_textInputForReveal;
- (NSComparisonResult)accessibilityCompareGeometry:(NSObject *)element;
- (nullable id)accessibilityContainer;
@end

@interface NSObject (OpenSwiftUIFocus)
- (void)_requestFocusEffectUpdateToEnvironment:(id<UIFocusEnvironment>)environment OPENSWIFTUI_SWIFT_NAME(_requestFocusEffectUpdate(to:));
@end

@interface UIView (OpenSwiftUIFocus)
- (void)_didChangeToFirstResponder:(nullable UIResponder *)responder OPENSWIFTUI_SWIFT_NAME(_didChange(toFirstResponder:));
@end

@interface UIFocusSystem (OpenSwiftUI_SPI)
- (void)_focusEnvironmentWillDisappear_openswiftui_safe_wrapper:(id<UIFocusEnvironment>)environment OPENSWIFTUI_SWIFT_NAME(_focusEnvironmentWillDisappear(_:));
- (void)_focusEnvironmentDidAppear_openswiftui_safe_wrapper:(id<UIFocusEnvironment>)environment OPENSWIFTUI_SWIFT_NAME(_focusEnvironmentDidAppear(_:));
@end

@interface UIApplication (OpenSwiftUI_SPI)
- (nullable NSString *)_extendLaunchTest;
- (BOOL)_supportsPrintCommand;

// Test API
- (void)startedTest_openswiftui_safe_wrapper:(nullable NSString *)name OPENSWIFTUI_SWIFT_NAME(startedTest(_:));
- (void)finishedTest_openswiftui_safe_wrapper:(nullable NSString *)name OPENSWIFTUI_SWIFT_NAME(finishedTest(_:));
- (void)failedTest_openswiftui_safe_wrapper:(nullable NSString *)name withFailure:(nullable NSError*)failure OPENSWIFTUI_SWIFT_NAME(failedTest(_:withFailure:));
- (nullable NSString *)_launchTestName_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(_launchTestName());

- (void)_performBlockAfterCATransactionCommits_openswiftui_safe_wrapper:(void (^)(void))block OPENSWIFTUI_SWIFT_NAME(_performBlockAfterCATransactionCommits(_:));

- (void)_saveRestorationUserActivityStateForScene_openswiftui_safe_wrapper:(UIScene *)scene OPENSWIFTUI_SWIFT_NAME(_saveRestorationUserActivityState(forScene:));
@end

@interface UIView (OpenSwiftUI_SPI)
- (UITraitCollection *)_traitCollectionForChildEnvironment:(id<UITraitEnvironment>)childEnvironment OPENSWIFTUI_SWIFT_NAME(_traitCollection(forChildEnvironment:));
- (void)_noteTraitsDidChangeRecursively_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(_noteTraitsDidChangeRecursively());
@property(nonatomic, readonly, nullable) UIResponder *firstResponder_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(firstResponder);
- (nullable id<UILargeContentViewerItem>)_largeContentViewerItemAtPoint:(CGPoint)point OPENSWIFTUI_SWIFT_NAME(_largeContentViewerItem(at:));
- (instancetype)_initWithLayer:(CALayer *)layer;
- (void)_geometryChanged:(const void *)geometry forAncestor:(nullable UIView *)ancestor;
- (void)_registerForGeometryChanges;
- (void)_unregisterForGeometryChanges;
- (BOOL)_shouldAnimatePropertyWithKey_openswiftui_safe_wrapper:(NSString *)key OPENSWIFTUI_SWIFT_NAME(_shouldAnimateProperty(withKey:));
- (void)_setFocusInteractionEnabled_openswiftui_safe_wrapper:(BOOL)enabled OPENSWIFTUI_SWIFT_NAME(_setFocusInteractionEnabled(_:));
@property(nonatomic, readonly, nullable) UIViewController *_viewControllerForAncestor_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(_viewControllerForAncestor);

@property(class, nonatomic, readonly) BOOL _isInAnimationBlockWithAnimationsEnabled_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(_isInAnimationBlockWithAnimationsEnabled);
@property(class, nonatomic, readonly) NSTimeInterval _currentAnimationDuration_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(_currentAnimationDuration);
@property(class, nonatomic, readonly) NSInteger _currentAnimationCurve_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(_currentAnimationCurve);
@end

@interface UIActivityIndicatorView (OpenSwiftUI_SPI)
- (void)_setCustomWidth:(CGFloat)width;
@end

@interface UISegmentedControl (OpenSwiftUI_SPI)
- (nullable id)_accessibilitySegmentItemAtIndex:(NSUInteger)index OPENSWIFTUI_SWIFT_NAME(_accessibilitySegmentItem(at:));
@end

@protocol UITextInputTraits_Private <NSObject, UITextInputTraits>
@optional
@property (nonatomic) BOOL forceEnableDictation;
@property (nonatomic) BOOL forceDisableDictation;
@property (nonatomic) BOOL forceSpellingDictation;
@property (nonatomic) BOOL preferOnlineDictation;
@end

OPENSWIFTUI_EXPORT
void __UITextInputTraitSetForceEnableDictation(id<UITextInputTraits_Private> traits, BOOL value);

OPENSWIFTUI_EXPORT
void __UITextInputTraitSetForceDisableDictation(id<UITextInputTraits_Private> traits, BOOL value);

OPENSWIFTUI_EXPORT
void __UITextInputTraitSetForceSpellingDictation(id<UITextInputTraits_Private> traits, BOOL value);

OPENSWIFTUI_EXPORT
void __UITextInputTraitSetPreferOnlineDictation(id<UITextInputTraits_Private> traits, BOOL value);

@interface UITextField (OpenSwiftUI_SPI) <UITextInputTraits_Private>
- (NSRange)selectionRange_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(_selectionRange());
- (void)setSelectionRange_openswiftui_safe_wrapper:(NSRange)range OPENSWIFTUI_SWIFT_NAME(_setSelectionRange(_:));
@end

@interface UITextView (OpenSwiftUI_SPI) <UITextInputTraits_Private>
- (void)setAttributedPlaceholder_openswiftui_safe_wrapper:(nullable NSAttributedString *)attributedPlaceholder OPENSWIFTUI_SWIFT_NAME(_setAttributedPlaceholder(_:));
@end

@interface NSTextStorage (OpenSwiftUI_SPI)
- (void)coordinateEditing_openswiftui_safe_wrapper:(void (^)(NSTextStorage * _Nullable))block OPENSWIFTUI_SWIFT_NAME(coordinateEditing(_:));
@end

@interface UIResponder (OpenSwiftUI_SPI)
- (void)_performMainMenuShortcutKeyCommand:(UIKeyCommand *)keyCommand; // FIXME
@end

#if OPENSWIFTUI_LINK_BACKLIGHTSERVICES
@protocol _UIBacklightEnvironmentObserver <NSObject>
- (void)_timelinesForDateInterval:(NSDateInterval *)dateInterval;
- (void)_timelinesForDateInterval:(NSDateInterval *)dateInterval completion:(void (^)(void))completion;
- (void)_updateWithFrameSpecifier:(id)frameSpecifier;
- (void)_updateWithFrameSpecifier:(id)frameSpecifier completion:(void (^)(void))completion;
@optional
- (void)_willEnterAlwaysOn;
- (void)_didEnterAlwaysOn;
- (void)_willExitAlwaysOn;
- (void)_didExitAlwaysOn;
@end
#endif

@interface UIViewController (OpenSwiftUI_SPI)
- (void)_noWarn_setOverrideTraitCollection_openswiftui_safe_wrapper:(UITraitCollection *)traits forChild:(UIViewController *)child OPENSWIFTUI_SWIFT_NAME(_noWarn_setOverrideTraitCollection(_:forChild:));
+ (nullable UIViewController *)viewControllerForView_openswiftui_safe_wrapper:(UIView *)view OPENSWIFTUI_SWIFT_NAME(viewController(for:));
@property (nonatomic, readonly) BOOL _shouldIgnoreChildFocusRegions_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(_shouldIgnoreChildFocusRegions);
@property (nonatomic, readonly) BOOL _canShowWhileLocked_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(_canShowWhileLocked);
#if OPENSWIFTUI_LINK_BACKLIGHTSERVICES
@property (nonatomic, readonly, nullable) NSArray<UIViewController<_UIBacklightEnvironmentObserver> *> *_effectiveControllersForAlwaysOnTimelines;
#endif
@end

@interface UITabBarController (OpenSwiftUI_SPI)
- (void)showBarWithTransition_openswiftui_safe_wrapper:(int)transition duration:(NSTimeInterval)duration OPENSWIFTUI_SWIFT_NAME(showBar(withTransition:duration:));
- (void)hideBarWithTransition_openswiftui_safe_wrapper:(int)transition duration:(NSTimeInterval)duration OPENSWIFTUI_SWIFT_NAME(hideBar(withTransition:duration:));
@end

#if OPENSWIFTUI_TARGET_OS_VISION
@interface UINavigationItem (OpenSwiftUI_SPI)
- (void)_resetBackgroundOpacity_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(_resetBackgroundOpacity());
- (void)_setBackgroundOpacity_openswiftui_safe_wrapper:(double)opacity OPENSWIFTUI_SWIFT_NAME(_setBackgroundOpacity(_:));
- (void)_setBackgroundOpacity_openswiftui_safe_wrapper:(double)opacity animationDuration:(NSTimeInterval)duration OPENSWIFTUI_SWIFT_NAME(_setBackgroundOpacity(_:animationDuration:));
- (void)_setNavigationBarBackgroundVisibility_openswiftui_safe_wrapper:(NSInteger)visibility OPENSWIFTUI_SWIFT_NAME(_setNavigationBarBackgroundVisibility(_:));
- (void)_setNavigationBarBackgroundVisibilityOnScrollDistance_openswiftui_safe_wrapper:(double)distance OPENSWIFTUI_SWIFT_NAME(_setNavigationBarBackgroundVisibilityOnScrollDistance(_:));
@end
#endif

@interface UIScreen (OpenSwiftUI_SPI)
@property (nonatomic, readonly) CGRect _referenceBounds_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(_referenceBounds);
@property (nonatomic, readonly) CGFloat _pointsPerInch_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(_pointsPerInch);
@end

@interface UIWindow (OpenSwiftUI_SPI)
@property (nonatomic, readonly, nullable) UIWindowScene *_windowHostingScene_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(_windowHostingScene);
@end

@interface UIWindowScene (OpenSwiftUI_SPI)
@property (nonatomic, readonly, nullable) NSObject *_focusSystemSceneComponent_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(_focusSystemSceneComponent);
@property (nonatomic, readonly) UIUserInterfaceStyle _systemUserInterfaceStyle_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(_systemUserInterfaceStyle);
#if OPENSWIFTUI_LINK_BACKLIGHTSERVICES
@property (nonatomic, readonly, nullable) BLSBacklightFBSSceneEnvironment *_backlightSceneEnvironment_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(_backlightSceneEnvironment);
#endif
@end

@interface UIImage (OpenSwiftUI_SPI)
@property (nonatomic, readonly) BOOL _hasImageAsset;
@property (nonatomic, readonly, nullable) IOSurfaceRef ioSurface;
@property (nonatomic, readonly) NSDirectionalEdgeInsets contentInsets;
+ (nullable UIImage *)imageNamed:(NSString *)name inBundle:(nullable NSBundle *)bundle OPENSWIFTUI_SWIFT_NAME(init(named:in:));
+ (nullable UIImage *)_systemImageNamed:(NSString *)name OPENSWIFTUI_SWIFT_NAME(init(_systemName:));
+ (nullable UIImage *)_systemImageNamed:(NSString *)name variableValue:(double)value withConfiguration:(nullable UIImageConfiguration *)configuration OPENSWIFTUI_SWIFT_NAME(init(_systemName:variableValue:configuration:));
@end

@interface UIBezierPath (OpenSwiftUI_SPI)
+ (instancetype)_bezierPathWithArcRoundedRect_openswiftui_safe_wrapper:(CGRect)rect cornerRadius:(CGFloat)cornerRadius OPENSWIFTUI_SWIFT_NAME(init(_arcRoundedRect:cornerRadius:));
@end

@interface UITraitCollection (OpenSwiftUI_SPI)
@property (nonatomic, readonly, nullable) NSObject *_environmentWrapper_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(_environmentWrapper);
@end

#if OPENSWIFTUI_LINK_BACKLIGHTSERVICES
@interface _UIAlwaysOnEnvironment : NSObject
@property (class, nonatomic, readonly) BOOL _alwaysOnSupported;
@end
#endif

@interface UISceneConfiguration (OpenSwiftUI_SPI)
@property (nonatomic, readonly, nullable) id<UISceneDelegate> sceneDelegate;
@end

OPENSWIFTUI_EXPORT
bool UIViewIgnoresTouchEvents(UIView *view);

OPENSWIFTUI_EXPORT
float UIAnimationDragCoefficient(void);

OPENSWIFTUI_EXPORT
BOOL _UIAccessibilityFullKeyboardAccessEnabled(void);

// MARK: - UIUpdate related private API from UIKitCore

OPENSWIFTUI_EXPORT
bool _UIUpdateAdaptiveRateNeeded(void);

OPENSWIFTUI_EXPORT
bool _UIUpdateCycleEnabled(void);

typedef struct _UIUpdateTiming {
    uint64_t unknown1;
    uint64_t unknown2;
    uint64_t unknown3;
} _UIUpdateTiming;

typedef void (^_UIUpdateSequenceCallback)(void * _Nullable context, CGFloat time, const _UIUpdateTiming * _Nonnull timing);

typedef struct _UIUpdateSequenceItem _UIUpdateSequenceItem;

typedef struct _UIUpdateSequence {
    _UIUpdateSequenceItem * _Nullable first;
} _UIUpdateSequence;

typedef struct _UIUpdateSequenceItem {
    const _UIUpdateSequenceItem * _Nullable next;
    const _UIUpdateSequence * _Nullable sequence;
    const char * name;
    uint32_t flags;
    void * _Nullable context;
    void * _Nullable callback; // Actual type should be _UIUpdateSequenceCallback*
} _UIUpdateSequenceItem;

// MARK: - UIUpdateSequence Items
//
// UIUpdateActionPhase defines specific phases of the UI update process.
// See: https://developer.apple.com/documentation/uikit/uiupdateactionphase
//
// Each UI update consists of several phases that run in a consistent order.
// There are two phase groups: standard and low-latency.
//
// Standard phase group (runs for each UI update):
//   1. beforeEventDispatch / afterEventDispatch       -> HIDEventsItem
//   2. beforeCADisplayLinkDispatch / afterCADisplayLinkDispatch -> CADisplayLinksItem
//   3. beforeCATransactionCommit / afterCATransactionCommit -> CATransactionCommitItem
//
// Low-latency phase group (optional, runs after standard phases):
//   1. beforeLowLatencyEventDispatch / afterLowLatencyEventDispatch -> LowLatencyHIDEventsItem
//   2. beforeLowLatencyCATransactionCommit / afterLowLatencyCATransactionCommit -> LowLatencyCATransactionCommitItem

OPENSWIFTUI_EXPORT const _UIUpdateSequenceItem * _Nonnull _UIUpdateSequenceScheduledItem;
OPENSWIFTUI_EXPORT const _UIUpdateSequenceItem * _Nonnull _UIUpdateSequenceHIDEventsItem;
OPENSWIFTUI_EXPORT const _UIUpdateSequenceItem * _Nonnull _UIUpdateSequenceCADisplayLinksItem;
OPENSWIFTUI_EXPORT const _UIUpdateSequenceItem * _Nonnull _UIUpdateSequenceAnimationsItem;
OPENSWIFTUI_EXPORT const _UIUpdateSequenceItem * _Nonnull _UIUpdateSequenceCATransactionCommitItem;
OPENSWIFTUI_EXPORT const _UIUpdateSequenceItem * _Nonnull _UIUpdateSequenceLowLatencyHIDEventsItem;
OPENSWIFTUI_EXPORT const _UIUpdateSequenceItem * _Nonnull _UIUpdateSequenceLowLatencyCATransactionCommitItem;
OPENSWIFTUI_EXPORT const _UIUpdateSequenceItem * _Nonnull _UIUpdateSequenceDoneItem;

OPENSWIFTUI_EXPORT
void * _Nonnull _UIUpdateSequenceInsertItem(const _UIUpdateSequenceItem * _Nullable next,
                                           const _UIUpdateSequence * _Nullable sequence,
                                           const char * name,
                                           uint32_t flags,
                                           void * _Nullable context,
                                           _UIUpdateSequenceCallback _Nullable callback);

OPENSWIFTUI_EXPORT
void _UIUpdateSequenceRemoveItem(_UIUpdateSequenceItem *item);

OPENSWIFTUI_ASSUME_NONNULL_END

#endif /* __has_include(<UIKit/UIKit.h>) */

#endif /* UIKit_Private_h */
