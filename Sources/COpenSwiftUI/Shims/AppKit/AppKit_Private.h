//
//  AppKit_Private.h
//  OpenSwiftUI_SPI
//
//  Status: WIP

#ifndef AppKit_Private_h
#define AppKit_Private_h

#include "OpenSwiftUIBase.h"

#if __has_include(<AppKit/AppKit.h>)

#import <AppKit/AppKit.h>
#import "NSButton_Private.h"
#import "NSTextField_Private.h"

OPENSWIFTUI_ASSUME_NONNULL_BEGIN

OPENSWIFTUI_EXTERN_C_BEGIN

OPENSWIFTUI_EXPORT
Class _Nullable AXNSTableViewCellMockElementClass(void);

OPENSWIFTUI_EXPORT
Class _Nullable AXNSTableRowClass(void);

OPENSWIFTUI_EXPORT
void NSAccessibilityBeginInternalAccessors(void);

OPENSWIFTUI_EXPORT
void NSAccessibilityEndInternalAccessors(void);

OPENSWIFTUI_EXPORT
id _Nullable NSAccessibilityEntryPointValueForAttribute(id element, NSAccessibilityAttributeName attribute);

OPENSWIFTUI_EXPORT
NSArray * _Nullable NSAccessibilityEntryPointActionNames(id element);

OPENSWIFTUI_EXPORT
NSString * _Nullable NSAccessibilityEntryPointActionDescription(id element, NSAccessibilityActionName action);

OPENSWIFTUI_EXPORT
BOOL NSAccessibilityEntryPointPerformAction(id element, NSAccessibilityActionName action);

OPENSWIFTUI_EXPORT
void NSAccessibilitySetOverridesAlwaysTakePrecedence(id element, BOOL flag);

OPENSWIFTUI_EXPORT
BOOL NSAccessibilityReceivedRequests(void);

OPENSWIFTUI_EXPORT
BOOL NSAccessibilityEnhancedUserInterfaceEnabled(void);

OPENSWIFTUI_EXPORT
BOOL NSAccessibilityShouldShowAllObjectsForAccessibility(void);

OPENSWIFTUI_EXPORT
NSArray * _Nullable NSAccessibilityUnignoredChildrenInNavigationOrder(NSArray *originalChildren);

OPENSWIFTUI_EXPORT
BOOL _OpenSwiftUI_AppIsViewBridgeService(void);

OPENSWIFTUI_EXPORT
NSString * const NSAccessibilityFocusedElementKey;

OPENSWIFTUI_EXPORT
NSString * const NSAccessibilityAssistiveTechnologyKey;

OPENSWIFTUI_EXPORT
NSAccessibilityAttributeName const _NSAccessibilityFrameAttribute;

OPENSWIFTUI_EXPORT
NSAccessibilityAttributeName const NSAccessibilityIsAccessibilityElementAttribute;

OPENSWIFTUI_EXPORT
NSAccessibilityAttributeName const NSAccessibilityAttributedUserInputLabelsAttribute;

typedef OPENSWIFTUI_ENUM(NSInteger, NSAccessibilityContainerType) {
    NSAccessibilityContainerTypeNone = 0,
    NSAccessibilityContainerTypeDataTable = 40,
};

OPENSWIFTUI_EXPORT
NSString * const NSServicesMenuName;

OPENSWIFTUI_EXPORT
NSString * const NSRecentDocumentsMenuName;

OPENSWIFTUI_EXPORT
NSString * const NSRevertDocumentMenuName;

OPENSWIFTUI_EXPORT
NSString * const NSShareDocumentMenuName;

OPENSWIFTUI_EXPORT
NSNotificationName const NSWindowDidOrderOnScreenNotification;

OPENSWIFTUI_EXPORT
NSNotificationName const NSWindowDidOrderOffScreenNotification;

OPENSWIFTUI_EXTERN_C_END

@interface NSObject (OpenSwiftUI_SPI)
- (BOOL)_accessibilitySetOverrideValue:(nullable id)value forAttribute:(NSAccessibilityAttributeName)attribute OPENSWIFTUI_SWIFT_NAME(_accessibilitySetOverrideValue(_:for:));
- (BOOL)_accessibilitySetOverrideHandler:(id _Nullable (^ _Nullable)(void))handler forAttribute:(NSAccessibilityAttributeName)attribute OPENSWIFTUI_SWIFT_NAME(_accessibilitySetOverrideHandler(_:for:));
@end

@interface NSApplication (OpenSwiftUI_SPI)

- (BOOL)_shouldLoadMainNibNamed:(nullable NSString *)name;
- (BOOL)_shouldLoadMainStoryboardNamed:(nullable NSString *)name;

- (void)markAppLaunchComplete_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(markAppLaunchComplete());

- (void)startedTest_openswiftui_safe_wrapper:(nullable NSString *)name OPENSWIFTUI_SWIFT_NAME(startedTest(_:));
- (void)finishedTest_openswiftui_safe_wrapper:(nullable NSString *)name extraResults:(nullable id)extraResults OPENSWIFTUI_SWIFT_NAME(finishedTest(_:extraResults:));
- (void)failedTest_openswiftui_safe_wrapper:(nullable NSString *)name withFailure:(nullable NSError*)failure OPENSWIFTUI_SWIFT_NAME(failedTest(_:withFailure:));
@end

typedef OPENSWIFTUI_ENUM(NSInteger, NSViewVibrantBlendingStyle) {
    NSViewVibrantBlendingStyle_0 = 0,
    NSViewVibrantBlendingStyle_1 = 1,
};

typedef OPENSWIFTUI_ENUM(NSInteger, NSViewSemanticContext) {
    NSViewSemanticContextUnspecified = 0,
    NSViewSemanticContextWindow = 1,
    NSViewSemanticContextStatusBar = 2,
    NSViewSemanticContextTitlebar = 3,
    NSViewSemanticContextToolbar = 4,
    NSViewSemanticContextSourceList = 5,
    NSViewSemanticContextMenu = 6,
    NSViewSemanticContextSidebar = 7,
    NSViewSemanticContextForm = 8,
};

@interface NSAppearance (OpenSwiftUI_SPI)
- (nullable NSAppearance *)appearanceByApplyingTintColor:(NSColor *)tintColor;
- (CGSize)_frameSizeForWidget_openswiftui_safe_wrapper:(NSDictionary *)options OPENSWIFTUI_SWIFT_NAME(_frameSize(forWidget:));
- (NSEdgeInsets)_alignmentRectInsetsForWidget_openswiftui_safe_wrapper:(NSDictionary *)options OPENSWIFTUI_SWIFT_NAME(_alignmentRectInsets(forWidget:));
@end

@interface NSColor (OpenSwiftUI_SPI)
- (nullable NSColor *)_colorForSelectedTextBackground_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(_colorForSelectedTextBackground());
@end

@interface NSProgressIndicator (OpenSwiftUI_SPI)
@property (nullable, strong) NSFont *font;
@end

@interface NSSliderCell (OpenSwiftUI_SPI)
- (NSInteger)closestTickMarkIndexToValue:(double)value;
@end

@interface NSSegmentedControl (OpenSwiftUI_SPI)
- (void)setAccessibilityIdentifier:(nullable NSString *)identifier forSegment:(NSInteger)segment;
@end

@interface NSSegmentedCell (OpenSwiftUI_SPI)
- (double)_menuDelayTimeForSegment:(NSInteger)segment OPENSWIFTUI_SWIFT_NAME(_menuDelayTime(forSegment:));
- (void)_setKeySegment:(NSInteger)segment;
- (CGSize)_cellSizeForBounds:(CGRect)bounds distribution:(NSSegmentDistribution)distribution OPENSWIFTUI_SWIFT_NAME(_cellSize(forBounds:distribution:));
- (void)setAccessibilityLabel:(nullable NSString *)label forSegment:(NSInteger)segment;
@end

@interface NSEvent (OpenSwiftUI_SPI)
- (BOOL)_matchesKeyEquivalent:(NSString *)characters modifierMask:(NSEventModifierFlags)modifierMask;
@end

@interface NSMenu (OpenSwiftUI_SPI)
@property (readonly, getter=isMenuWindowVisible) BOOL menuWindowVisible;
+ (void)_setAlwaysCallDelegateBeforeSidebandUpdaters_openswiftui_safe_wrapper:(BOOL)value OPENSWIFTUI_SWIFT_NAME(_setAlwaysCallDelegateBeforeSidebandUpdaters(_:));
+ (void)_setAlwaysInstallWindowTabItems_openswiftui_safe_wrapper:(BOOL)value OPENSWIFTUI_SWIFT_NAME(_setAlwaysInstallWindowTabItems(_:));
+ (nullable NSArray *)_menusWithName:(NSString *)name OPENSWIFTUI_SWIFT_NAME(_menus(withName:));
- (void)_setMenuName:(NSString *)name;
- (void)_popUpMenuRelativeToRect:(CGRect)rect
                          inView:(NSView *)view
                           width:(CGFloat)width
                           flags:(NSUInteger)flags
       selectedItemIndexProvider:(NSInteger (^)(void))selectedItemIndexProvider
    OPENSWIFTUI_SWIFT_NAME(_popUpMenu(relativeTo:in:width:flags:selectedItemIndexProvider:));
@end

@interface NSMenuItem (OpenSwiftUI_SPI)
- (void)setSectionHeader:(BOOL)value;
- (void)_setMatchImageToControlSize:(BOOL)value OPENSWIFTUI_SWIFT_NAME(_setMatchImageToControlSize(_:));
- (void)_setIsAlternateDespiteNonmatchingModifiers:(BOOL)value OPENSWIFTUI_SWIFT_NAME(_setIsAlternateDespiteNonmatchingModifiers(_:));
@end

@interface NSDocumentController (OpenSwiftUI_SPI)
+ (void)_setUsingModernDocuments_openswiftui_safe_wrapper:(BOOL)value OPENSWIFTUI_SWIFT_NAME(_setUsingModernDocuments(_:));
@end

@interface NSFilePromiseProvider (OpenSwiftUI_SPI)
- (BOOL)setDataProvider:(id<NSPasteboardItemDataProvider>)dataProvider forTypes:(NSArray *)types OPENSWIFTUI_SWIFT_NAME(setDataProvider(_:forTypes:));
@end

@interface NSImage (OpenSwiftUI_SPI)
@property (nullable, copy) NSString *_defaultAccessibilityDescription;
- (NSImage *)_imageByApplyingTintColor:(NSColor *)color OPENSWIFTUI_SWIFT_NAME(_image(byApplyingTintColor:));
@end

@interface NSWorkspace (OpenSwiftUI_SPI)
@property (readonly, getter=isAccessibilityFullKeyboardAccessEnabled) BOOL accessibilityFullKeyboardAccessEnabled;
@property (readonly) BOOL accessibilityDisplayShouldShowToolbarButtonShapes_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(accessibilityDisplayShouldShowToolbarButtonShapes);
@property (readonly) BOOL accessibilityDisplayShouldReduceHoverReveal_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(accessibilityDisplayShouldReduceHoverReveal);
@end

@interface NSView (OpenSwiftUI_SPI)
- (nullable id)accessibilityFocusedUIElement;
- (nullable NSView *)designatedFocusRingView OPENSWIFTUI_SWIFT_NAME(designatedFocusRing());
- (void)showActiveFirstResponderIndication;
- (void)hideActiveFirstResponderIndication;
- (void)_primitiveSetNextKeyView:(nullable NSView *)view OPENSWIFTUI_SWIFT_NAME(_primitiveSetNextKeyView(_:));
- (void)_primitiveSetPreviousKeyView:(nullable NSView *)view OPENSWIFTUI_SWIFT_NAME(_primitiveSetPreviousKeyView(_:));
- (void)_setDefaultKeyViewLoop;
- (nullable NSView *)_recursiveSetDefaultKeyViewLoop;
- (void)_recursiveGatherAllKeyViewCandidatesInArray:(NSMutableArray *)array OPENSWIFTUI_SWIFT_NAME(_recursiveGatherAllKeyViewCandidates(in:));
- (void)_windowChangedKeyState;
@property (readonly) NSViewSemanticContext _effectiveSemanticContext_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(_effectiveSemanticContext);
@end

@protocol NSServicesRequestor <NSServicesMenuRequestor>
@optional
@property (readonly, copy) NSArray *selectionItems;
@property (readonly) BOOL canReadSelectionFromItems;
- (void)readSelectionFromItems:(NSArray *)items;
@end

@interface NSResponder (OpenSwiftUI_SPI)
@property (nullable, readonly) id<NSServicesRequestor> servicesRequestor;
- (nullable NSResponder *)_firstResponderForEvent:(NSEvent *)event OPENSWIFTUI_SWIFT_NAME(_firstResponder(for:));
@end

@interface NSWindow (OpenSwiftUITitlebar)
- (void)setTitlebarHidden_openswiftui_safe_wrapper:(BOOL)hidden OPENSWIFTUI_SWIFT_NAME(_setTitlebarHidden(_:));
- (void)setTitlebarAlphaValue_openswiftui_safe_wrapper:(double)value animated:(BOOL)animated OPENSWIFTUI_SWIFT_NAME(_setTitlebarAlphaValue(_:animated:));
@end

@interface NSPopover (OpenSwiftUI_SPI)
- (void)setSafeAreaContentSize_openswiftui_safe_wrapper:(NSSize)size OPENSWIFTUI_SWIFT_NAME(_setSafeAreaContentSize(_:));
@end

typedef OPENSWIFTUI_OPTIONS(NSUInteger, NSWindowShadowOptions) {
    NSWindowShadowOptionsNone = 0,
    NSWindowShadowOptionsMenu = 1 << 1,
};

@protocol NSWindowSwiftUIDelegate;

@interface NSWindow (OpenSwiftUI_SPI)
@property (nonatomic, readonly) BOOL _keyViewRedirectionDisabled;
@property (nonatomic, readonly) NSWindowShadowOptions shadowOptions;
@property (readonly) BOOL _hasActiveAppearanceIgnoringKeyFocus_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(_hasActiveAppearanceIgnoringKeyFocus);
@property (readonly) BOOL hasMainAppearance_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(hasMainAppearance);
@property (readonly) BOOL hasKeyAppearance_openswiftui_safe_wrapper OPENSWIFTUI_SWIFT_NAME(hasKeyAppearance);
+ (void)_postActiveFirstResponderChanged;
- (nullable NSImage *)_cornerMask;
- (void)addChildWindow:(NSWindow *)childWin ordered:(NSWindowOrderingMode)place shareKey:(BOOL)shareKey;
- (void)_setKeyViewLoopNeedsRecalc:(BOOL)value OPENSWIFTUI_SWIFT_NAME(_setKeyViewLoopNeedsRecalc(_:));
- (void)_setKeyViewSelectionDirection:(NSSelectionDirection)direction OPENSWIFTUI_SWIFT_NAME(_setKeyViewSelectionDirection(_:));
- (nullable NSView *)_accessibilityViewCorrectedForFieldEditor:(nullable NSView *)view OPENSWIFTUI_SWIFT_NAME(_accessibilityViewCorrectedForFieldEditor(_:));
- (void)_accessibilitySetSwiftUIDelegate_openswiftui_safe_wrapper:(nullable id<NSWindowSwiftUIDelegate>)delegate OPENSWIFTUI_SWIFT_NAME(_accessibilitySetSwiftUIDelegate(_:));
@end

@interface NSAccessibilityRemoteUIElement : NSObject
+ (BOOL)isRemoteUIApp;
@end

@protocol NSWindowSwiftUIDelegate <NSObject>
@optional
- (nullable id)_accessibilityWindow:(NSWindow *)window focusedUIElementOverrideWithCurrentValue:(nullable id)currentValue;
@end

OPENSWIFTUI_ASSUME_NONNULL_END

#endif /* __has_include(<AppKit/AppKit.h>) */

#endif /* AppKit_Private_h */
