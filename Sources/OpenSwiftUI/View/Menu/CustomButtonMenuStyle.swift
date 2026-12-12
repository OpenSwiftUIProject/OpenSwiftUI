//
//  CustomButtonMenuStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 2AE2E9E730610EDCFE81B1DE50149081 (SwiftUI)

@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

// MARK: - ButtonStyleAdaptorMenuStyle

struct ButtonStyleAdaptorMenuStyle<Style>: MenuStyle where Style: ButtonStyle {
    var style: Style

    #if os(iOS) || os(visionOS)
    @Environment(\.menuTitleVisibility)
    private var menuTitleVisibility: Visibility
    #endif

    init(style: Style) {
        self.style = style
    }

    func makeBody(configuration: Configuration) -> some View {
        #if os(macOS)
        BodyContent(
            style: style,
            configuration: configuration
        )
        #elseif os(iOS) || os(visionOS)
        // TODO: Use UIKitMenuButton(...).uikitButtonStyle(style) once UIKitButtonStyleModifier is implemented.
        style.makeBody(
            configuration: ButtonStyleConfiguration(
                isPressed: false,
                role: nil
            )
        )
        .viewAlias(ButtonStyleConfiguration.Label.self) {
            configuration.label
        }
        .overlay {
            UIKitMenuButton(
                action: configuration.primaryAction,
                isPopUpButton: false,
                isOverlayOnly: true,
                menuTitleVisibility: menuTitleVisibility,
                menuIndicatorVisibility: .hidden,
                onPresentationChanged: configuration.onPresentationChanged
            ) {
                configuration.content
            } label: {
                configuration.label
            }
        }
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }

    #if os(macOS)
    private struct BodyContent: View {
        var style: Style
        var configuration: MenuStyleConfiguration

        @State
        private var isPresentingMenu: Bool = false

        @State
        private var isPressing: Bool = false

        var body: some View {
            ResolvedButtonStyleBody(
                style: style,
                configuration: ButtonStyleConfiguration(
                    isPressed: isPresentingMenu || isPressing,
                    role: nil
                )
            )
            .viewAlias(ButtonStyleConfiguration.Label.self) {
                configuration.label
            }
            // TODO: Apply onLongPressGesture(minimumDuration: configuration.primaryAction == nil ? 0 : 0.25, maximumDistance: 10, perform: showMenu, onPressingChanged: pressingChanged)
            // and StaticIf(GestureContainerFeature.self) with PrimitiveButtonGesture, then switch GestureMask below to configuration.primaryAction != nil ? .all : .subviews.
            .simultaneousGesture(
                _ButtonGesture(action: action, pressing: pressingChanged),
                including: .all
            )
            // TODO: Apply preventsWindowDrag() (_PreventsWindowDragModifier).
            // TODO: Apply ButtonFocusInteractionModifier(action: action, pressing: pressingChanged).
            .pullDownMenu(
                menuItems: configuration.content.styleContext(.menu),
                isPresented: $isPresentingMenu,
                anchor: .bounds
            )
            // TODO: Use _onBindingChange($isPresentingMenu) when available.
            .onChange(of: isPresentingMenu) { _, newValue in
                configuration.onPresentationChanged?(newValue)
            }
            .accessibilityAction(kind: .showMenu) {
                showMenu()
                return .passive
            }
        }

        private func showMenu() {
            isPresentingMenu = true
        }

        private func pressingChanged(_ isPressing: Bool) {
            self.isPressing = isPressing
        }

        private func action() {
            if let primaryAction = configuration.primaryAction {
                primaryAction()
            } else {
                showMenu()
            }
        }
    }
    #endif
}

// MARK: - CustomButtonMenuStyle

struct CustomButtonMenuStyle: MenuStyle {
    func makeBody(configuration: Configuration) -> some View {
        ResolvedCustomButtonMenu(
            configuration: ResolvedCustomButtonMenu.Configuration(base: configuration)
        )
    }
}

// MARK: - CustomButtonMenuStyleWriter

struct CustomButtonMenuStyleWriter<Style>: StyleModifier where Style: MenuStyle {
    var style: Style

    init(style: Style) {
        self.style = style
    }

    init<B>(style: B) where Style == ButtonStyleAdaptorMenuStyle<B>, B: ButtonStyle {
        self.style = ButtonStyleAdaptorMenuStyle(style: style)
    }

    func styleBody(configuration: ResolvedCustomButtonMenu.Configuration) -> Style.Body {
        style.makeBody(configuration: configuration.base)
    }
}

// MARK: - ResolvedCustomButtonMenu

struct ResolvedCustomButtonMenu: StyleableView {
    struct Configuration {
        var base: MenuStyleConfiguration
    }

    static var defaultStyleModifier: CustomButtonMenuStyleWriter<ButtonMenuStyle.Automatic> {
        CustomButtonMenuStyleWriter(style: ButtonMenuStyle.Automatic())
    }

    var configuration: Configuration
}
