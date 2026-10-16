# Design System

SwiftUI tokens and reusable UI components.

Preview: **DEBUG build → Home → palette icon**

## Tokens

### Colors

Use semantic names. Light (`Any`) and dark (`Dark`) values are defined in [Colors.xcassets](Resources/Colors.xcassets).

#### Usage

```swift
Text("Wallet details")
    .foregroundStyle(.text.primary)

Image(systemName: "arrow.right")
    .foregroundStyle(.icon.brand)

RoundedRectangle(cornerRadius: 12)
    .stroke(.border.subtle, lineWidth: 1)

Text("Something went wrong")
    .foregroundStyle(.feedback.negative.accent)
    .padding(12)
    .background(.surface.raised)
```

See [AppColors.swift](Tokens/AppColors.swift) for available names.

#### Structure

- [Color+AppColors.swift](Extensions/Color+AppColors.swift) exposes `Color` values.
- [ShapeStyle+Color.swift](Extensions/ShapeStyle+Color.swift) enables `.foregroundStyle(.text.primary)` shorthand.

#### Adding a color

1. For a design color such as `text/brand`, add `brand` under the `Text` folder in [Colors.xcassets](Resources/Colors.xcassets). Enable **Provides Namespace** on a new folder. Set the Color Set to **Any, Dark** and enter both design values.
2. Map the generated `.Text.brand` resource in [AppColors.swift](Tokens/AppColors.swift).
3. Expose `Color.text.brand` in [Color+AppColors.swift](Extensions/Color+AppColors.swift) and add it to the Colors preview.

Use the semantic `Color` in views; avoid asset-name strings and hex values at call sites.

### Typography

See [AppTypography.swift](Tokens/AppTypography.swift) for styles and the [Typography preview](Preview/DesignSystemTypographyCatalogView.swift) for rendered examples.

#### Usage

`Text.font(token)` applies the font and line-height handling:

```swift
Text("Wallet details")
    .font(.title.lMedium)

Text("bc1q…")
    .font(.code.m)
```

On other views, `.font(token)` applies **only the font**:

```swift
TextField("Amount", text: $amount)
    .font(.body.m)
```

When an API needs a `Font` value, use `AppTypography.Body.m.font`. The [providers](Extensions/AppTypography.Style+Providers.swift) define `.body.m`; [Style+Font](Extensions/AppTypography.Style+Font.swift) creates the `Font`.

#### Modifier order

Call `.font(token)` before modifiers that turn `Text` into a `View`. Otherwise, line-height handling is lost.

```swift
// Text overload: custom font + line-height handling
Text("Balance")
    .font(.body.m)
    .foregroundStyle(.text.primary)
    .padding(.vertical, 8)

// View overload: custom font only
Text("Balance")
    .padding(.vertical, 8)
    .font(.body.m)
```

#### Line height and Dynamic Type

- **iOS 26+:** Uses `.lineHeight(.exact(points:))` unless the font's natural height exceeds the target; then it uses `.variable` to avoid clipping.
- **iOS 16–25:** Uses line spacing and padding. Multiline height is not exact; do not assume `lineHeight × line count`.
- **Dynamic Type:** Sizes scale from the token's base values.

During UIKit migration, app screens use [FixedDynamicTypeHostingController](../../gaios/Shared/Controllers/FixedDynamicTypeHostingController.swift) to keep their SwiftUI content at `.dynamicTypeSize(.large)`, the default text size. This temporarily prevents system text-size settings from changing typography and native SwiftUI layout metrics inside these roots. The constraint belongs to the `gaios` app; AppUI typography tokens continue to support Dynamic Type. It does not constrain UIKit navigation bars or separate `UIHostingConfiguration` roots.

To check larger text, use Xcode Previews without the hosting constraint, or temporarily remove `.dynamicTypeSize(.large)` from `FixedDynamicTypeRootView`. Then increase text size in iOS Accessibility settings and use the Typography catalog's **Multiline sample** toggle. Check localized text on its actual screen.

Once the screens support Dynamic Type consistently, replace `FixedDynamicTypeHostingController` usages with `UIHostingController` and remove the controller and its root-view wrapper. Remove any separate fixed Dynamic Type constraints at other hosting roots as well.

#### Updating typography

Each [style](Tokens/AppTypography.swift) defines `fontName`, `fontSize`, `lineHeight`, and `relativeTo` (the Dynamic Type scaling style).

##### Change an existing style

1. Update the values in [AppTypography.swift](Tokens/AppTypography.swift).
2. Check single-line, multiline, and larger text in the Typography catalog.
3. If the name changes, update its [provider](Extensions/AppTypography.Style+Providers.swift), catalog entry, and call sites.

##### Add a style

1. Add a `Style` in [AppTypography.swift](Tokens/AppTypography.swift) using the design values.
2. Add its shorthand in [AppTypography.Style+Providers.swift](Extensions/AppTypography.Style+Providers.swift).
3. Add it to the [Typography catalog](Preview/DesignSystemTypographyCatalogView.swift) and check its layout.

Example for a hypothetical `body/xl` style:

```swift
// AppTypography.swift — inside AppTypography.Body
static let xl = Style(fontName: interRegular, fontSize: 18, lineHeight: 26, relativeTo: .body)

// AppTypography.Style+Providers.swift — inside BodyStyles
var xl: AppTypography.Style { AppTypography.Body.xl }
```

Replace `18` and `26` with the design values.

##### Add a font family or weight

Fonts are registered automatically from the `AppUI` framework bundle, once per process, before creating a typography token's `Font` or measuring its `UIFont`. This also applies to Xcode Previews. No `AppDelegate` call or `UIAppFonts` entry in the app's plist is needed for these framework resources.

1. Add the `.otf` or `.ttf` file under [Fonts](Resources/Fonts) and to the **AppUI** target's **Copy Bundle Resources**.
2. Add its file name and extension to `AppFontRegistration` in [AppFontRegistration.swift](Tokens/AppFontRegistration.swift).
3. Store the font's **PostScript name** from Font Book as a private constant in [AppTypography.swift](Tokens/AppTypography.swift) and use it for `fontName`. It may differ from the file name.
4. Add or update styles. Check the rendered font in the Typography catalog and supported languages on actual screens. An invalid name may silently use a system font.

### Image resources

Store shared images in the catalogs under [Resources](Resources). Use the `ImageResource` names generated by Xcode instead of image-name strings.

#### Usage

```swift
Image(.Icons.walletLight)
    .resizable()
    .scaledToFit()
    .frame(width: 24, height: 24)
    .foregroundStyle(.icon.brand)
    .accessibilityHidden(true)

Image(.Assets.bitcoin)
    .resizable()
    .scaledToFit()
    .frame(width: 24, height: 24)
    .accessibilityLabel("Bitcoin")

Image(.Branding.blockstream)
    .resizable()
    .scaledToFit()
    .frame(height: 32)
    .accessibilityLabel("Blockstream")
```

Use `.accessibilityHidden(true)` when nearby text already explains the image. Add a clear label when the image carries information on its own.

#### Structure

| Catalog | Folder with Provides Namespace enabled | Use for | Default Render As |
| --- | --- | --- | --- |
| [Icons.xcassets](Resources/Icons.xcassets) | `Icons` | Small interface icons | Template Image |
| [Assets.xcassets](Resources/Assets.xcassets) | `Assets` | Currency, network, and financial asset graphics | Original Image |
| [Branding.xcassets](Resources/Branding.xcassets) | `Branding` | Brand marks and wordmarks | Original Image |
| [Illustrations.xcassets](Resources/Illustrations.xcassets) | `Illustrations` | Larger pictures used in screens and empty states | Original Image |

The folder creates the namespace, so `Icons/walletLight` becomes `.Icons.walletLight` in Swift. The catalog name alone does not create a namespace. Keep these folder names stable. Extra folders used only for browsing should have **Provides Namespace** turned off.

Our naming convention is **lowerCamelCase** for new image-set names and source filenames: `walletLight.imageset/walletLight.svg`. Name icons after their shape and style, such as `arrowLineUpLight` or `warningFill`. Avoid spaces, `ic_` prefixes, and names such as `final` or `version2`.

| Resource type | Example image-set name | Example SVG filename |
| --- | --- | --- |
| Icon | `walletLight` | `walletLight.svg` |
| Financial asset | `bitcoin` | `bitcoin.svg` |
| Separate large asset | `bitcoinLarge` | `bitcoinLarge.svg` |
| Branding | `blockstreamIcon` | `blockstreamIcon.svg` |
| Illustration | `walletEmptyState` | `walletEmptyState.svg` |

Use `Large` only when the design has separate large artwork, such as `.Assets.bitcoinLarge`. It does not mean 2× or 3× resolution. If the SVG artwork is identical, reuse the same image set at different display sizes.

#### Adding an image

##### 1. Check for an existing resource

In Xcode, open the catalog for the resource type and use its search field. Check the artwork and its style, not only its name.

##### 2. Get the artwork and choose a name

Use the required component from the Figma [assets](https://www.figma.com/design/7Y1wpKX5JVbNuEQQTp2JaO/Assets?node-id=4-786) collection or its [illustrations](https://www.figma.com/design/7Y1wpKX5JVbNuEQQTp2JaO/Assets?node-id=778-331) section.

1. Select the component itself, rather than the full collection frame.
2. In the right sidebar, find **Export**, press **+**, and choose **SVG**.
3. Export the selected component. Save the file with a lowerCamelCase name from the table above, such as `walletLight.svg` or `walletEmptyState.svg`.

Use SVG for vector illustrations and keep their original colors. Check glows, blurs, and shadows in Xcode against Figma. If these effects look different, or the artwork is a bitmap, use PNG. Export PNGs at 1×, 2×, and 3× of the intended display size in points; for a 240 × 240 pt illustration, use 240 × 240, 480 × 480, and 720 × 720 px.

##### 3. Add the exported file in Xcode

1. Open the catalog for the resource type and select its namespace folder from the Structure table. For example, select `Icons` inside `Icons.xcassets`, or `Illustrations` inside `Illustrations.xcassets`.
2. Drag the exported SVG into that folder to create an image set. For PNG, create an image set and place each file in its matching 1×, 2×, or 3× slot.
3. Check that the image set and SVG have the same base name, such as `walletEmptyState.imageset/walletEmptyState.svg`. Check that the source file is listed in the image slot.

##### 4. Set the image properties

Select the image set and apply these settings in the Attributes inspector:

| Setting | Icons | Assets, including large variants | Branding | Illustrations |
| --- | --- | --- | --- | --- |
| Source format | SVG | SVG | SVG | SVG for vector artwork; PNG for bitmaps or effects that render differently |
| Devices | Universal | Universal | Universal | Universal |
| Scales | Single Scale | Single Scale | Single Scale | Single Scale for SVG; Individual Scales for PNG |
| Render As | Template Image | Original Image | Original Image | Original Image |
| Preserve Vector Data | No extra flag needed for SVG on iOS 13+ | Same | Same | Same for SVG; does not apply to PNG |
| Appearances | None by default | None by default | None by default | None by default |
| Direction | Fixed; mirror only when the icon's meaning should follow reading direction | Fixed | Fixed | Fixed; add an RTL version if the design needs one |
| Resizing / slicing | Leave unconfigured | Leave unconfigured | Leave unconfigured | Leave unconfigured |
| Compression | Default | Default | Default | Default |

An icon with fixed brand colors also uses **Original Image**. Existing examples are `googleFill`, `jadeFill`, and `typingGifCursor`. `AppIconButton` forces template rendering, so use an ordinary `Image` for artwork whose colors must be kept.

If the design needs a Dark Mode version, enable **Any, Dark** and add both files to the same image set. Keep one resource name. For a vector PDF, enable **Preserve Vector Data** when it must scale beyond its original size. For PNG images, supply the required 1×, 2×, and 3× files instead of using the SVG settings.

##### 5. Use the resource and check the screen

After adding the example illustration, reference it by its generated name:

```swift
Image(.Illustrations.walletEmptyState)
    .resizable()
    .scaledToFit()
    .frame(maxWidth: 240)
    .accessibilityHidden(true)
```

Do not add a manual `ImageResource` string constant. Xcode creates the name from the image set and its namespace. If code completion has not updated, allow indexing to finish and check the name, namespace, and target membership. **Generate Asset Symbols** must be enabled in the target's build settings.

### Layout padding

[View+AppPadding.swift](Extensions/View+AppPadding.swift) defines standard content insets for full screens and bottom sheets.

| Modifier | Horizontal | Top | Bottom | Use |
| --- | --- | --- | --- | --- |
| `.appScreenPadding()` | 20 pt | 12 pt | 14 pt | Root content container of a standard screen. |
| `.appSheetPadding()` | 16 pt | 0 pt | 16 pt | Root content container inside [AppBottomSheet](Components/AppBottomSheet/AppBottomSheet.swift). |

#### Common usage

Apply `.appScreenPadding()` to the root layout stack of a non-scrolling screen, or to the inner content stack of a `ScrollView`:

```swift
// Static screen with top content and a bottom action area
VStack(spacing: 20) {
    Text("Receive address")
        .font(.label.m)
        .foregroundStyle(.text.subtle)

    Spacer()

    AppButton("Share", variant: .primary, size: .lg) {
        shareAddress()
    }
}
.appScreenPadding()
.background(.surface.canvas)

// Scrollable screen: apply inside ScrollView so scroll indicators stay at the screen edge
ScrollView {
    VStack(alignment: .leading, spacing: 16) {
        screenSections
    }
    .appScreenPadding()
}
.background(.surface.canvas)
```

Apply `.appSheetPadding()` to the content container passed into `.appBottomSheet(...)` or `AppBottomSheet`. Its 16 pt horizontal inset aligns with the sheet header's horizontal padding, and the header already provides the top spacing:

```swift
.appBottomSheet(isPresented: $showsDetails, title: "Details") {
    VStack(alignment: .leading, spacing: 16) {
        Text("Transaction confirmed")
            .font(.body.m)
            .foregroundStyle(.text.primary)

        AppButton("Done", variant: .primary, size: .md) {
            showsDetails = false
        }
    }
    .appSheetPadding()
}
```

#### Incorrect usage

Do not apply `.appScreenPadding()` to the outer `ScrollView` or after `.background(...)`. Padding outside a `ScrollView` insets the scroll indicator and clips the scrollable region, and padding after `.background(...)` leaves an uncolored border around the view:

```swift
// Incorrect: insets scroll indicators and leaves uncolored margins around the background
ScrollView {
    VStack(spacing: 16) {
        screenSections
    }
}
.background(.surface.canvas)
.appScreenPadding()

// Supported: pad the stack inside ScrollView and apply the background to the outer container
ScrollView {
    VStack(spacing: 16) {
        screenSections
    }
    .appScreenPadding()
}
.background(.surface.canvas)
```

Do not use `.appScreenPadding()` inside `AppBottomSheet`, or add extra outer `.padding(.horizontal, ...)` on a container that already uses `.appScreenPadding()` or `.appSheetPadding()`.

#### Notes and limits

- `.appScreenPadding()` adds 14 pt of bottom padding inside SwiftUI's safe area. On Face ID iPhones (34 pt bottom safe area inset), this places bottom content 48 pt from the physical bottom edge of the screen while keeping a 14 pt margin on devices without a home indicator.
- `.appSheetPadding()` does not add top padding because `AppBottomSheet` already spaces its header above the content region.
- Neither modifier takes edge parameters. When a screen intentionally includes a full-bleed horizontal section (such as a pager or divider), apply explicit `.padding(...)` to the individual inset sections instead of stacking partial padding on top of `.appScreenPadding()`.

## Components

### Buttons

[AppButton](Components/AppButton.swift) uses semantic colors and typography for normal, pressed, and disabled states.

Variants: `primary`, `secondary`, `tertiary`, `primaryInverted`, `negative`, and `secondaryInverted`.

| Size | Base height* | Typography |
| --- | --- | --- |
| `xs` | 28 pt | `.label.mMedium` |
| `sm` | 36 pt | `.label.mMedium` |
| `md` | 40 pt | `.label.lMedium` |
| `lg` | 56 pt | `.label.lMedium` |

*For a single-line text label at the default text size. These are not fixed heights: larger text, multiline labels, or taller icons can increase the button's height.

#### Common usage

Buttons fill the available width by default. Use `.disabled(...)` for unavailable actions; the style handles the appearance and native `Button` handles interaction.

```swift
AppButton(.idContinue, variant: .primary, size: .lg) {
    continueFlow()
}
.disabled(!canContinue)

// Size to the label instead of filling the available width.
AppButton("Skip", variant: .tertiary, size: .sm) {
    skip()
}
.fixedSize(horizontal: true, vertical: false)
```

For custom label use the label closure. Place the image before or after the text; icon sizing and spacing belong to the call site.

```swift
AppButton(variant: .secondary, size: .md) {
    showDetails()
} label: {
    HStack(spacing: 8) {
        Text("Details")
        Image(systemName: "arrow.right")
            .accessibilityHidden(true)
    }
}
```

A native `Button` can use the same style. Prefer this when you need a button role or another native initializer that `AppButton` does not expose.

```swift
Button("Delete", role: .destructive) {
    deleteItem()
}
.buttonStyle(.appButton(.negative, size: .md))
```

`.buttonStyle(AppButtonStyle(variant: .negative, size: .md))` is equivalent. Both forms also support `.disabled(...)` and `.fixedSize(horizontal: true, vertical: false)`.

#### Liquid Glass

Buttons support a basic Liquid Glass appearance on iOS 26+, with tinted primary variants, neutral secondary and negative variants, and muted disabled glass. Tertiary buttons retain their lightweight appearance. The Buttons catalog includes a `GlassEffectContainer` example to explore touch and drag feedback.

#### Notes and limits

- Choose the variant and size instead of overriding the label's font, colors, background, or border. Explicit styling inside a custom label can override the design system appearance, including the disabled state.
- Keep actions in the button's action closure. Do not replace it with `.onTapGesture` or manually manage the pressed state.
- Hide decorative icons from accessibility. An icon-only label needs an explicit, localized `.accessibilityLabel(...)` describing the action; the API does not enforce this.
- `negative` supplies visual styling; it does not assign the native `.destructive` role. Use `Button(role:...)` with the style when that role is needed.
- Compact sizes do not automatically expand their touch area to 44 pt. Account for an adequate touch target when placing them on a screen.
- Avoid fixed heights that can clip larger or localized text. Typography supports Dynamic Type; the app's temporary hosting constraint is described above.
- Loading indicators and protection against repeated submissions belong to the screen. Disable the button while its action is unavailable or already running.

### Navigation bars

The [navigation bar components](Components/AppNavigationBar) supply leading, principal, and trailing items with design-system colors, typography, and Liquid Glass compatibility styling.

The components are internal to **AppUI**. Navigation and actions belong to the screen.

Add them directly inside `.toolbar { ... }`; each already supplies its own `ToolbarItem`.

#### Choose an item

| Component | Use |
| --- | --- |
| `AppNavigationBarLeadingWalletChip` | Leading wallet selector. |
| `AppNavigationBarLeadingBackTitle` | Custom back arrow and title. |
| `AppNavigationBarLeadingTitle` | Leading title. |
| `AppNavigationBarLeadingLogo` | Blockstream logo. |
| `AppNavigationBarPrincipalTitleIcon` | Central title with an icon. |
| `AppNavigationBarTrailingTextAction` | Text action, such as Add Note. |
| `AppNavigationBarTrailingWalletChip` | Trailing wallet selector. |
| `AppNavigationBarTrailingIconButton` | Plain or bordered icon action. |
| `AppNavigationBarTrailingAvatarButton` | Avatar with an optional badge. |
| `AppNavigationBarTrailingGroup` | Two trailing components with adaptive spacing. |

#### Common usage

Keep the native title and add a trailing action:

```swift
screenContent
    .navigationTitle("Wallet")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
        AppNavigationBarTrailingTextAction(title: "Add Note") {
            showsNotes = true
        }
    }
```

#### Custom titles and wallet selectors

Use a leading title or logo for home-style screens, or a principal title with an icon. Omit `.navigationTitle(...)` when supplying custom title content.

```swift
.toolbar {
    AppNavigationBarLeadingTitle(title: "Transact")
    AppNavigationBarTrailingWalletChip(title: "Main wallet") {
        showsWallets = true
    }
}
```

Use `AppNavigationBarLeadingWalletChip` for a leading selector. Both chips truncate long wallet names.

```swift
.toolbar {
    AppNavigationBarPrincipalTitleIcon(
        title: "Send BTC",
        image: .Icons.walletLight
    )
    AppNavigationBarTrailingTextAction(title: "Add Note") {
        showsNotes = true
    }
}
```

#### Icon and avatar buttons

In compatibility mode, `.plain` has no background or border; `.bordered` supplies both. Liquid Glass uses the same system styling for both variants.

```swift
.toolbar {
    AppNavigationBarTrailingIconButton(
        style: .bordered,
        image: .Icons.scanLight,
        accessibilityLabel: "Scan QR code"
    ) {
        showsScanner = true
    }
}
```

Avatar content supports `.icon(.Icons.userLight)` or `.initials("JA")`. The optional badge defaults to `nil`; available variants are `.add`, `.warning`, and `.dot`.

```swift
.toolbar {
    AppNavigationBarTrailingAvatarButton(
        content: .initials("JA"),
        badge: .warning,
        accessibilityLabel: "Profile, action required"
    ) {
        showsProfile = true
    }
}
```

Badges have no separate action and are hidden from VoiceOver. Include relevant status in the button's accessibility label.

#### Two trailing actions

Use [AppNavigationBarTrailingGroup](Components/AppNavigationBar/Components/AppNavigationBarTrailingGroup.swift) for two trailing text actions, wallet chips, icon buttons, or avatar buttons. It adapts grouping and spacing to the active appearance.

```swift
.toolbar {
    AppNavigationBarLeadingLogo()

    AppNavigationBarTrailingGroup {
        AppNavigationBarTrailingIconButton(
            style: .bordered,
            image: .Icons.gearSixLight,
            accessibilityLabel: "Settings"
        ) {
            showsSettings = true
        }
    } second: {
        AppNavigationBarTrailingAvatarButton(
            content: .icon(.Icons.userLight),
            accessibilityLabel: "Profile"
        ) {
            showsProfile = true
        }
    }
}
```

#### Back navigation

Prefer the native back button. For a custom back-and-title layout, hide the native button and supply the dismissal action:

```swift
struct SettingsDetailScreen: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Text("Settings details")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                AppNavigationBarLeadingBackTitle(title: "Settings") {
                    dismiss()
                }
            }
    }
}
```

Back arrows support RTL. Verify swipe-back behavior when replacing the native button.

#### Appearance setup

[UINavigationBar.configureAppearance()](Components/AppNavigationBar/Extensions/UINavigationBar+DesignSystem.swift) configures global colors, typography, font registration, and the back indicator. [AppDelegate.setupAppearance()](../../gaios/AppDelegate.swift) already calls it; no per-screen setup is needed.

| Environment | Presentation |
| --- | --- |
| iOS before 26 | Compatibility appearance with explicit backgrounds and borders. |
| iOS 26+, `UIDesignRequiresCompatibility` is `true` | Compatibility appearance. |
| iOS 26+, key is absent or `false` | Liquid Glass appearance. |

The setting is read once per process; relaunch after changing it. Liquid Glass is experimental; the supplied design defines the compatibility appearance.

#### Notes and limits

- Localize titles and accessibility labels before passing them: these APIs accept `String`, so a localization key is displayed literally.
- Leading titles and wallet names cap their text width at 180 pt. Check long translations and larger text with the screen's full toolbar.
- Some icons and avatar surfaces use fixed dimensions. The hosting constraint described under Typography still applies.
- [withoutSharedLiquidGlassBackground()](Components/AppNavigationBar/Extensions/ToolbarContent+LiquidGlass.swift) hides only the shared glass background. Components already apply it where needed.

### Bottom sheets

[AppBottomSheet](Components/AppBottomSheet/AppBottomSheet.swift) provides a title, a close button, and a content area inside a native SwiftUI sheet. It handles header typography, semantic colors, and presentation styling for the current system appearance.

Use [`.appBottomSheet(...)`](Components/AppBottomSheet/View+AppBottomSheet.swift) for a sheet that fits its content. Use `AppBottomSheet` inside native `.sheet(...)` when you need header options or different heights. `AppBottomSheet` by itself does not present a sheet.

| Option | Default | Behavior |
| --- | --- | --- |
| `title` | Required | A `LocalizedStringResource` displayed in the header. |
| `titleAlignment` | `.leading` | Use `.center` to center the title. |
| `showsCloseButton` | `true` | Shows a button that dismisses the enclosing sheet. |

#### Common usage

Keep presentation state on the screen. Set it to `true` to open the sheet; native dismissal resets it to `false`. The helper uses the default header options, measures the header and content, and adds scrolling when the content exceeds the available space. The header stays above the scrolling content.

```swift
struct WalletsScreen: View {
    @State private var showsWallets = false

    var body: some View {
        Button("id_wallets") {
            showsWallets = true
        }
        .appBottomSheet(isPresented: $showsWallets, title: "id_wallets") {
            VStack(alignment: .leading, spacing: 16) {
                Text("Main wallet")
                    .font(.body.m)

                Button("id_done") {
                    showsWallets = false
                }
            }
            .appSheetPadding()
        }
    }
}
```

Content padding belongs to the call site; use [`.appSheetPadding()`](#layout-padding) for standard 16 pt horizontal and bottom insets. The component supplies the header's padding only. An optional `onDismiss` closure on `.appBottomSheet(...)` runs after the sheet closes; use it for cleanup, rather than treating every dismissal as a saved change.

#### Custom header and heights

Use native `.sheet(...)` to customize the header. The following example uses the same `showsWallets` state as above:

```swift
.sheet(isPresented: $showsWallets) {
    AppBottomSheet(title: "id_wallets", titleAlignment: .center) {
        VStack(alignment: .leading, spacing: 16) {
            Text("Main wallet")
                .font(.body.m)
        }
        .appSheetPadding()
    }
    .fitPresentationDetentsToContent(additionalDetents: [.medium, .large])
}
```

A **detent** is a height at which the sheet can rest. Choose one sizing approach:

| Modifier on `AppBottomSheet` | Height and scrolling |
| --- | --- |
| `.fitPresentationDetentsToContent()` | Measures content height and supplies an internal `ScrollView`. |
| `.fitPresentationDetentsToContent(additionalDetents: [.medium, .large])` | Keeps the measured height and adds native heights the user can drag between. |
| `.presentationDetents([.medium, .large])` | Uses native heights only; the caller must provide scrolling. |

For native heights, put a `ScrollView`, `List`, or `Form` inside the content closure when the content can overflow:

```swift
.sheet(isPresented: $showsWallets) {
    AppBottomSheet(title: "id_wallets") {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(1...40, id: \.self) { number in
                    Text("Wallet \(number)")
                        .font(.body.m)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .appSheetPadding()
        }
    }
    .presentationDetents([.medium, .large])
}
```

#### Notes and limits

- In fitted mode, pass content with a natural height, such as a `VStack`. Avoid nesting `ScrollView`, `List`, or `Form` inside its internal scroll view; use native detents and let those containers own scrolling instead.
- Use one sizing modifier. Do not add `.presentationDetents(...)` on top of fitted sizing; pass extra heights through `additionalDetents`.
- Set `showsCloseButton: false` in the initializer to hide the close button. This does not disable swipe dismissal. `.interactiveDismissDisabled(...)` controls interactive dismissal, but does not stop the component's close button from calling `dismiss()`.
- The title is a VoiceOver heading. The close button has a native button trait, a `Close` label, and a 44 pt interaction frame around its 30 pt visual circle. Decorative header elements are hidden from accessibility. The `Close` label currently has no matching translation entry.
- Accessibility inside the content belongs to the screen: use native controls, label icon-only actions, and hide decorative images. Supply localization keys for interface text; sample wallet names above are illustrative content.
- Avoid fixed content heights that can clip multiline or larger text. Typography supports Dynamic Type; the app's temporary hosting constraint is described above.
- Check long titles, larger text, keyboard input, and content changes on the actual screen. The fitted height updates after layout measurement and starts with a minimal height; it does not guarantee an animated resize.

### Segmented controls

[AppSegmentedControl](Components/AppSegmentedControl.swift) wraps a native `UISegmentedControl` with semantic colors and typography for normal, selected, and disabled states. UIKit handles interaction and selection animation; SwiftUI owns the selection binding and surrounding layout.

The minimum height is 48 pt; the height is not fixed. Larger text can increase the height. The legacy control uses at least 44 pt internally, plus 2 pt of padding above and below. UIKit controls the selected segment's shape and appearance.

#### Common usage

The control fills the available width. Provide `Identifiable` items, a `Binding<Item.ID>`, and a closure returning each segment's text. The first argument is the control's accessibility label; it does not display a heading.

```swift
struct TransactionFilterView: View {
    enum Filter: CaseIterable, Identifiable {
        case all
        case incoming
        case outgoing

        var id: Self { self }

        var title: String {
            switch self {
            case .all: "All"
            case .incoming: "Incoming"
            case .outgoing: "Outgoing"
            }
        }
    }

    @State private var selection: Filter = .all

    var body: some View {
        AppSegmentedControl(
            "Transaction filter",
            selection: $selection,
            items: Filter.allCases
        ) { filter in
            filter.title
        }
    }
}
```

The examples use English strings. Pass a localized accessibility label and localized segment titles.

Use `.disabled(...)` to disable the whole control. To show a subset, pass only the items you need and initialize the selection to one of them.

```swift
// With selection initialized to .incoming:
AppSegmentedControl(
    "Transaction direction",
    selection: $selection,
    items: [Filter.incoming, .outgoing]
) { filter in
    filter.title
}
.disabled(!canChangeFilter)
```

Tapping a segment updates the binding. Changing the binding in the parent updates the control, so no separate selection callback is needed:

```swift
selection = .incoming
```

Observe selection changes at the screen level when they need to trigger filtering or other work. Use `.frame(width: ...)` to constrain the width when the control should not fill its parent.

#### Notes and limits

- Items need stable, unique IDs. Array order determines the visual order, but selection uses the item's ID rather than its array index.
- If the selected ID is missing from `items`, the control shows no selection and leaves the binding unchanged. When removing the selected item, choose a valid replacement in the parent. An empty array displays no segments.
- Labels are single-line strings and can truncate. Use short titles and check localized text at narrow widths and larger text sizes. Icons, custom label views, individual disabled segments, and size variants are not exposed by this API.
- The component applies its font and colors through UIKit. SwiftUI `.font(...)` and `.foregroundStyle(...)` do not automatically style the segment titles. Change the component's tokens when updating its design.
- Segmented controls support the native Liquid Glass appearance on iOS 26. Older iOS uses the legacy appearance. Glass material and native selection geometry remain under UIKit's control.
- Legacy styling hides UIKit's gray background images to show `.surface.base`, while keeping the native selection image. This depends on an undocumented internal image order. Check this appearance when updating supported iOS versions. Custom background images can change the native selection animation and rounded corners.

### Toggles

[AppToggle.swift](Components/AppToggle.swift) provides `AppToggle` and `AppToggleStyle`, available as `.toggleStyle(.appSwitch)`.

#### Common usage

The component takes a `Binding<Bool>` and either a localized title or a custom label view. The title is visible text. The parent owns the state; user interaction writes through the binding, and parent updates are reflected by the control.

These examples belong inside the `AppUI` module: the component and style currently have internal access.

```swift
import SwiftUI

struct ToggleExample: View {
    @State private var emailEnabled = true

    var body: some View {
        Form {
            AppToggle("Email", isOn: $emailEnabled)
        }
    }
}
```

For a custom label, replace the `AppToggle` above with the following, using the same state:

```swift
AppToggle(isOn: $emailEnabled) {
    HStack(alignment: .center, spacing: 12) {
        Image(systemName: "envelope")
            .foregroundStyle(.icon.subtle)
            .accessibilityHidden(true)

        VStack(alignment: .leading, spacing: 2) {
            Text("Email")
                .font(.label.lMedium)
                .foregroundStyle(.text.primary)
            Text(verbatim: "ja***@gm**")
                .font(.label.m)
                .foregroundStyle(.text.subtle)
        }
    }
}
```

Alternatively, use native `Toggle` with the same style and state:

```swift
Toggle("Email", isOn: $emailEnabled)
    .toggleStyle(.appSwitch)
```

The style can also be applied to a parent such as `Form` to style its native toggles. Disable either form of the control with `.disabled(true)`.

#### Notes and limits

- `AppToggle` adds no fixed width, height, padding, or card background. Its `LabeledContent` layout depends on the container and any `.labeledContentStyle` supplied by the caller. The switch retains its native size.
- Icons and subtitles are caller-provided label content, not separate component parameters. Keep descriptive text in the label and hide decorative icons from accessibility.
- The title initializer accepts `LocalizedStringResource`. Use generated catalog symbols for app-facing titles and `Text(verbatim:)` for literal sample data such as the masked email address.
- A constant binding displays a fixed state and does not persist user changes. Use parent-owned mutable state for interactive settings. Persistence and other side effects belong to the caller.

### Checkboxes

[AppCheckbox](Components/AppCheckbox.swift) is a SwiftUI checkbox backed by `Toggle` and a parent-owned `Binding<Bool>`. Its visible square is fixed at 20 x 20 pt, with a 12 x 12 pt checkmark. The checkmark scales and fades with a spring animation unless Reduce Motion is enabled.

#### Common usage

The control sizes to its label content. The string initializer takes a visible label as a `LocalizedStringResource`.

```swift
import SwiftUI

// Example inside the AppUI module.
struct CheckboxExample: View {
    @State private var isSelected = false
    @State private var isDisabled = false

    var body: some View {
        AppCheckbox("Receive updates", isOn: $isSelected)
            .disabled(isDisabled)
    }
}
```

Tapping the checkbox or its label toggles the binding.

For a styled or custom label, use the label closure:

```swift
AppCheckbox(isOn: $isSelected) {
    Text("Receive updates")
        .font(.label.lSemiBold)
}
.disabled(isDisabled)
```

For an icon-only checkbox, keep a meaningful label for accessibility:

```swift
AppCheckbox("Receive updates", isOn: $isSelected)
    .labelStyle(.iconOnly)
    .disabled(isDisabled)
```

The same styling can be applied to a native toggle:

```swift
Toggle("Receive updates", isOn: $isSelected)
    .toggleStyle(.appCheckbox)
```

#### Notes and limits

- `.disabled(true)` prevents interaction and changes the checkbox's border and checkmark colors. Label appearance follows SwiftUI and caller-provided styling.
- The icon dimensions are fixed. Label typography comes from the caller and follows the applied font's behavior; app hosting constraints described under Typography still apply.
- The control uses a custom `ToggleStyle` and inherits SwiftUI Toggle accessibility semantics. Reduce Motion disables the custom checkmark animation.

### Links

[AppLink](Components/AppLink.swift) displays an underlined action with design-system typography and semantic colors. It wraps a native SwiftUI `Button`.

The action belongs to the screen; `AppLink` does not accept a destination URL or open one automatically. Typography metrics refer to the default text size, not fixed or minimum control heights. Links size to their label content without additional padding or a full-width frame.

#### Common usage

The title initializer takes visible text as a `LocalizedStringResource`. It includes a trailing external-link icon by default. The icon is fixed at 16x16 pt, with 4 pt between the text and icon.

```swift
import SwiftUI

// Example inside the AppUI module.
struct LinkExample: View {
    @State private var showsDetails = false
    @State private var isDisabled = false

    var body: some View {
        AppLink("Learn more", size: .m) {
            showsDetails = true
        }
        .disabled(isDisabled)
        .sheet(isPresented: $showsDetails) {
            Text("Wallet details")
                .font(.body.m)
                .foregroundStyle(.text.primary)
                .padding(20)
        }
    }
}
```

The English strings are illustrative; provide translations for app-facing titles. Set `hasIcon: false` for a text-only link. The following alternatives replace the `AppLink` above and use the same screen-owned state:

```swift
AppLink("Learn more", size: .l, hasIcon: false) {
    showsDetails = true
}
.disabled(isDisabled)
```

Use the label closure for custom content. Icon placement, dimensions, spacing, and accessibility inside that label belong to the caller. Apply the typography token directly to `Text` when its line-height handling is needed:

```swift
AppLink(size: .m, action: { showsDetails = true }, label: {
    HStack(spacing: 4) {
        Image(.Icons.arrowSquareOutLight)
            .resizable()
            .scaledToFit()
            .frame(width: 16, height: 16)
            .accessibilityHidden(true)

        Text("Learn more")
            .font(.label.mMedium)
    }
})
.disabled(isDisabled)
```

A native `Button` can use the same style:

```swift
Button {
    showsDetails = true
} label: {
    Text("Learn more")
        .font(.label.mMedium)
}
.buttonStyle(.appLink(size: .m))
.disabled(isDisabled)
```

#### Notes and limits

- The style applies font, underline, and foreground color. The standard label also applies the text token's line-height handling; the generic style alone applies only the font. Explicit styling inside custom content can override the inherited appearance.
- The standard label's icon is decorative and hidden from accessibility. Native `Button` supplies action semantics; provide a meaningful accessibility label for icon-only custom content.
- `.disabled(...)` is the supported way to disable the action. Loading state, repeated-submission protection, navigation, and other side effects belong to the screen.
- Pressed content currently has the same appearance as enabled content.
- The component does not enforce a minimum touch target. Account for the compact interaction area in the surrounding screen layout.
- Typography supports Dynamic Type, but the standard icon stays at 16x16 pt. The app's temporary hosting constraint described under Typography still applies. Check long translations and larger text in the actual layout.

### Radio controls

[AppRadio](Components/AppRadio.swift) wraps a native `Toggle` with a circular selection indicator. `AppRadioStyle` provides the same appearance through `.toggleStyle(.appRadio)`. Each control uses a parent-owned `Binding<Bool>` and can be selected or deselected independently.

#### Common usage

The first argument is the visible label and accepts `LocalizedStringResource`.

```swift
import SwiftUI

struct RadioExample: View {
    @State private var isSelected = false
    @State private var isDisabled = false

    var body: some View {
        AppRadio("Restore account", isOn: $isSelected)
            .disabled(isDisabled)
    }
}
```

Tapping the indicator or its label toggles the binding. Updating `isSelected` in the parent updates the control. Persistence, confirmation buttons, and actions on selected items belong to the screen.

For a custom label, replace the `AppRadio` above with the following, using the same state:

```swift
AppRadio(isOn: $isSelected) {
    VStack(alignment: .leading, spacing: 4) {
        Text("Restore account")
            .font(.label.lSemiBold)
        Text("The account will appear in your wallet after confirmation.")
            .font(.label.m)
    }
}
.disabled(isDisabled)
```

For an icon-only control, keep a meaningful label:

```swift
AppRadio("Restore account", isOn: $isSelected)
    .labelStyle(.iconOnly)
    .disabled(isDisabled)
```

A native toggle can use the same style:

```swift
Toggle("Restore account", isOn: $isSelected)
    .toggleStyle(.appRadio)
    .disabled(isDisabled)
```

#### Notes and limits

- Despite its name, `AppRadio` does not enforce mutually exclusive selection. Use separate bindings for independent options. For single selection, derive each Boolean binding from one parent-owned selection value and ignore attempts to deselect the active option. The private `RadioGroupExample` in the [Radio catalog](Preview/DesignSystemRadioCatalogView.swift) demonstrates this composition; it is not a design-system API. Its items require stable, unique IDs and a selection matching one of those IDs.
- `.disabled(true)` prevents interaction and changes appearance without clearing the binding. Re-enabling the control restores its selected appearance when the value is still `true`.
- The control sizes to its content and adds no fixed row height or padding.
- The label uses `.fixedSize(horizontal: false, vertical: true)` to retain its ideal height while allowing horizontal wrapping. Avoid fixed parent heights that clip long labels or larger text. The app's temporary Dynamic Type hosting constraint is described under Typography.
- Example strings are illustrative; use localization keys for app-facing text. The decorative circle is hidden from accessibility. Keep a descriptive label, including for icon-only controls, and verify state announcements with VoiceOver on the actual screen.

### Icon buttons

[AppIconButton](Components/AppIconButton.swift) is an icon-only button with `primary` and `secondary` variants. It uses semantic colors for normal, pressed, and disabled states. Primary buttons have a filled background; secondary buttons have a brand-colored border and a transparent background in the normal state. Disabled buttons use the disabled background and icon colors without a border.

Icon buttons support a basic Liquid Glass appearance on iOS 26+, with tinted primary buttons, neutral secondary buttons, and muted disabled glass. Existing size and shape tokens apply. The Icon Buttons catalog includes a `GlassEffectContainer` example to explore touch and drag feedback.

| Size | Button size | Icon size | Corner radius | Secondary border |
| --- | --- | --- | --- | --- |
| `sm` | 24 pt | 16 pt | 4 pt | 0.6 pt |
| `md` | 40 pt | 24 pt | 8 pt | 1 pt |
| `lg` | 56 pt | 24 pt | 8 pt | 1 pt |

The icon fits within its bounds while preserving its original aspect ratio.

#### Common usage

Pass an asset-catalog `ImageResource`, a variant, a size, and an action. The component creates and prepares the image for resizing and template rendering; callers do not need to add these modifiers.

```swift
import SwiftUI

struct ScanActionExample: View {
    @State private var showsScanner = false

    var body: some View {
        AppIconButton(
            image: .Icons.scanLight,
            variant: .primary,
            size: .md
        ) {
            showsScanner = true
        }
        .accessibilityLabel("Scan QR code")
        .sheet(isPresented: $showsScanner) {
            Text("Scanner content")
        }
    }
}
```

The screen owns presentation and scanning logic. The accessibility label describes the action and is not visible text; the English strings are illustrative and should have translations for app-facing use.

For a compact secondary button with a disabled state, replace the button above with the following, using the same `showsScanner` state:

```swift
AppIconButton(
    image: .Icons.scanLight,
    variant: .secondary,
    size: .sm
) {
    showsScanner = true
}
.accessibilityLabel("Scan QR code")
.disabled(showsScanner)
```

`.disabled(...)` prevents interaction through the native `Button` and applies the disabled appearance. Pressed appearance is driven by the button style; the caller does not manage a pressed-state binding.

#### Notes and limits

- The initializer accepts only asset-catalog `ImageResource` values. SF Symbols, `Image` values, text, and custom label closures are not part of this API; use `AppButton` for text or composed labels.
- Images use template rendering, so their original colors are replaced with the state's foreground color. Use icons intended for monochrome rendering.
- Add a localized `.accessibilityLabel(...)` describing the action. The initializer does not require or supply an action label.
- Icon bounds, padding, and button dimensions are fixed and do not scale with Dynamic Type. Adding an outer frame changes surrounding layout, not the component's internal dimensions.

### Action tiles and bars

[AppActionTile](Components/AppActionTile.swift) displays an icon above a single-line label and runs an action. [AppActionBar](Components/AppActionBar.swift) arranges caller-provided content horizontally with fixed 8 pt spacing and groups Liquid Glass effects when enabled.

A standard tile has a base height of 76 pt at the default text size: a 20 pt icon, 4 pt spacing, a 20 pt minimum label height, and 16 pt vertical padding on each side. This is not a fixed height; the icon and minimum label height scale with Dynamic Type.

#### Common usage

Tiles fill the available width. Add only the actions the screen needs; conditionally removing a tile allows the remaining tiles to expand. The bar does not define wallet variants or decide which actions are available.

The parent supplies visibility, availability, and action closures:

```swift
import SwiftUI

struct WalletActionsExample: View {
    let showsBuy: Bool
    let isSwapDisabled: Bool
    let onBuy: () -> Void
    let onSend: () -> Void
    let onReceive: () -> Void
    let onSwap: () -> Void

    var body: some View {
        AppActionBar {
            if showsBuy {
                AppActionTile("Buy", icon: .Icons.coinsLight, action: onBuy)
            }
            AppActionTile("Send", icon: .Icons.arrowLineUpLight, action: onSend)
            AppActionTile("Receive", icon: .Icons.arrowLineDownLight, action: onReceive)
            AppActionTile("Swap", icon: .Icons.arrowsDownUpLight, action: onSwap)
                .disabled(isSwapDisabled)
        }
    }
}
```

The first argument is the visible title and accepts `LocalizedStringResource`, followed by `icon` and `action`. Use generated catalog symbols for app-facing text. Actions and any navigation, loading, or transaction work belong to the parent screen.

The icon parameter accepts `ImageResource` from the asset catalog. Pass a generated resource such as `.Icons.arrowsDownUpLight` directly; SF Symbols are not supported by the tile initializer.

Use the label closure for custom content. Keep text to one line and provide an explicit accessibility label when the visible content does not describe the action:

```swift
AppActionTile(
    icon: .Icons.arrowsDownUpLight,
    action: onSwap,
    label: { Text("Swap") }
)
.accessibilityLabel("Swap assets")
```

Apply `.disabled(...)` to a tile for an individual action, or to `AppActionBar` to disable the whole group. Use `.frame(width: ...)` to constrain a standalone tile or the bar.

#### Notes and limits

- Labels are single-line and can truncate. Keep titles short and check localized text at the actual width. The bar remains horizontal and does not automatically reflow at larger text sizes; screen layout owns that decision.
- The icon is scaled to fit a square with a 20 pt base size and is hidden from accessibility. Native `Button` supplies interaction semantics and uses the label content for its accessible name. There is no separate accessibility-label initializer parameter; use `.accessibilityLabel(...)` when needed.
- Action tiles support a basic Liquid Glass appearance on iOS 26+, with tint from the normal state's background and native touch feedback. Disabled labels are dimmed and glass interaction is disabled.
- `AppActionBar` wraps its row in `GlassEffectContainer` in glass mode; older iOS or compatibility mode uses the same horizontal layout without the container.

### Buy/send amount fields

[AppBuySendAmountField](Components/AppBuySendAmountField.swift) combines a large amount input, an optional conversion, a clear button, and a unit label or selector.

The input row has a base height of 84 pt at the default text size. A custom layout keeps the amount centered as the unit changes width. Without conversion, the amount or placeholder is vertically centered; a nonempty conversion moves the amount upward and fades in below it without changing the row height. Reduce Motion disables the custom animations. Feedback adds a message row below the input; a single-line message adds 40 pt at the default text size.

#### Common usage

The component normally fills the available width. Its minimum width preserves space for both accessories and can exceed a narrower parent's proposal. The parent owns the editable string and selected unit. User edits and clearing update `text`; parent updates are reflected in the field. Provide `onSelectUnit` to show the selector arrow and handle unit selection outside the component. Without the callback, the unit is a static label.

```swift
import SwiftUI

struct AmountEntryExample: View {
    @State private var amount = ""
    @State private var unit = "USD"
    @State private var showsUnitPicker = false
    @FocusState private var amountIsFocused: Bool

    var body: some View {
        VStack {
            AppBuySendAmountField(
                text: $amount,
                unit: unit,
                placeholder: "300",
                focused: $amountIsFocused,
                accessibilityLabel: "Amount, \(unit)",
                clearAccessibilityLabel: "Clear amount",
                unitAccessibilityLabel: "Currency"
            ) {
                showsUnitPicker = true
            }

            Button("Dismiss keyboard") {
                amountIsFocused = false
            }
        }
        .sheet(isPresented: $showsUnitPicker) {
            Picker("Currency", selection: $unit) {
                Text("USD").tag("USD")
                Text("BTC").tag("BTC")
            }
            .pickerStyle(.wheel)
            .presentationDetents([.height(250)])
        }
    }
}
```

The optional `focused` parameter accepts a `FocusState<Bool>.Binding`. Set it to `true` to focus the field or `false` to dismiss the keyboard. If omitted, the component manages its own input focus.

To show a conversion and feedback, replace the field above with the following, using the same `amount` and focus state. The strings below are fixed display examples; the screen must calculate the actual conversion and validation result.

```swift
AppBuySendAmountField(
    text: $amount,
    unit: "USD",
    conversion: "≈ 0.00367647 BTC",
    feedback: .error("Insufficient funds."),
    focused: $amountIsFocused
)
```

Use `.warning("Check the amount before continuing.")` for a warning or `nil` to remove feedback. Use `.disabled(true)` to disable the whole component.

`Feedback` accepts an `AttributedString`, so warnings and errors can include styled inline links that activate through SwiftUI's `openURL` environment action:

```swift
if var message = try? AttributedString(
    markdown: "Recommended amount is at least 85,000 sats to avoid high funding fees. [Learn why](https://blockstream.com)."
) {
    for run in message.runs where run.link != nil {
        message[run.range].font = AppTypography.Label.smSemiBold.font
        message[run.range].underlineStyle = .single
        message[run.range].foregroundColor = .text.primary
    }

    AppBuySendAmountField(
        text: $amount,
        unit: "sats",
        conversion: "≈ 40.80 USD",
        feedback: .warning(message)
    )
}
```

#### Notes and limits

- Parsing, input normalization, decimal precision, validation, exchange rates, and unit conversion belong to the screen. `.decimalPad` selects the keyboard; it does not validate pasted or hardware-keyboard input. Changing `unit` does not convert or reset `text`.
- Clearing writes an empty string, focuses the input, and moves VoiceOver focus to the text field. The clear button is disabled and hidden from accessibility while the string is empty or the component is disabled. The central focus area and accessory hit regions fill the row height. Disabling the component preserves the binding and displays the amount and supplied conversion in disabled colors; placeholder and feedback are hidden.
- Conversion is a selectable, single-line string and can truncate at narrow widths. Pass `nil` or an empty string to remove it. Clearing the amount does not clear conversion automatically; update it in the parent. Long amounts use the native text field's horizontal scrolling.
- VoiceOver visits the amount and conversion first, then the unit, and then the clear button, followed by any visible feedback row. The amount's accessibility label can include the current unit, as shown above. Nonempty feedback is appended to that label and is also exposed as a combined message element below the field. Visible feedback changes post an immediate accessibility announcement; they are not debounced. Programmatic keyboard focus through `focused` does not move VoiceOver focus.
- `placeholder`, `accessibilityLabel`, `clearAccessibilityLabel`, and `unitAccessibilityLabel` accept `LocalizedStringResource`. Use generated catalog symbols for app-facing labels and localized `AttributedString` values for feedback messages. VoiceOver announcements resolve the feedback resource using the view’s locale.

### Standard centered amount text fields

[AppStandardCenteredAmountField](Components/AppStandardCenteredAmountField.swift) provides a centered amount field with a clear action, a currency or denomination accessory, optional conversion text, and error, warning, or info feedback.

The row normally fills the available width. At the default text size, its accessories establish a 60 pt height; the height is not fixed. A custom layout reserves equal space for the side accessories so changing the unit's width does not shift the amount away from the row's center.

#### Common usage

The parent owns the amount and unit. Supply `onSelectUnit` to present your selection UI; the component does not provide a picker.

```swift
import SwiftUI

struct CenteredAmountEntryView: View {
    @State private var amount = ""
    @State private var unit = "USD"
    @State private var showsUnits = false
    @FocusState private var amountFocused: Bool

    var body: some View {
        AppStandardCenteredAmountField(
            text: $amount,
            unit: unit,
            placeholder: "3000",
            focused: $amountFocused
        ) {
            showsUnits = true
        }
        .confirmationDialog("Currency", isPresented: $showsUnits) {
            Button("USD") { unit = "USD" }
            Button("BTC") { unit = "BTC" }
            Button("sats") { unit = "sats" }
        }
    }
}
```

Editing writes through the binding. Clearing sets `amount` to an empty string and focuses the editor. Tapping the central area's unused vertical space also focuses it. Set `amountFocused` in the parent to request or dismiss focus, or omit `focused` to use the component's internal focus state. Pass a formatted `conversion` string when it is available.

For example, this disabled snapshot retains both the amount and conversion:

```swift
AppStandardCenteredAmountField(
    text: .constant("3000"),
    unit: "USD",
    conversion: "≈ 0.03676471 BTC"
)
.disabled(true)
```

Using the `amount` and `unit` state from the first example, supply screen-level validation feedback:

```swift
AppStandardCenteredAmountField(
    text: $amount,
    unit: unit,
    feedback: .warning("Check the amount before continuing.")
)
```

The other feedback cases are `.error(AttributedString)` and `.info(AttributedString)`. Feedback can wrap across multiple lines. Pass `nil` to remove the feedback block. Omitting `onSelectUnit` displays the unit without a selector arrow or selection action.

`Feedback` accepts an `AttributedString`, so warnings, errors, and info messages can include styled inline links that activate through SwiftUI's `openURL` environment action:

```swift
if var message = try? AttributedString(
    markdown: "Recommended amount is at least 85,000 sats to avoid high funding fees. [Learn why](https://blockstream.com)."
) {
    for run in message.runs where run.link != nil {
        message[run.range].font = AppTypography.Label.smSemiBold.font
        message[run.range].underlineStyle = .single
        message[run.range].foregroundColor = .text.primary
    }

    AppStandardCenteredAmountField(
        text: $amount,
        unit: "sats",
        conversion: "≈ 40.80 USD",
        feedback: .warning(message)
    )
}
```

#### Notes and limits

- Parsing, validation, precision, formatting, rates, and conversion belong to the parent. The decimal keyboard does not validate pasted text. Changing the unit or clearing the amount does not change the supplied conversion automatically; update or clear it in the parent when its source amount or unit changes.
- Conversion visibility depends on `conversion`, not on whether `text` is empty. Pass `nil` while a conversion is unavailable or no longer valid.
- Clearing writes an empty string, focuses the editor, and moves VoiceOver focus to the text field. The clear button is disabled and hidden from accessibility while the string is empty or the component is disabled. `.disabled(true)` prevents interaction and retains the amount, supplied conversion, clear icon, and unit in disabled colors. The placeholder and feedback are hidden, and the amount binding is preserved.
- The layout uses the wider accessory to reserve symmetric side regions. For zero or insufficient proposed width, it returns a minimum width that fits the accessories; for unspecified or infinite width, it uses a finite ideal width. The minimum is not a guarantee of usable editor width: leave additional room for the amount. A constrained parent may clip the component if it offers less than the minimum width.
- The clear button's hit shape includes its leading and vertical padding. The unit's hit shape includes its inner and vertical padding, and the central focus area fills the row height. Decorative icons are hidden from accessibility.
- VoiceOver visits the amount and conversion first, then the unit, and then the clear button, followed by any visible feedback row. `accessibilityLabel`, `clearAccessibilityLabel`, and `unitAccessibilityLabel` accept `LocalizedStringResource`, defaulting to `Amount`, `Clear amount`, and `Currency`. The unit is exposed as an accessibility value. Nonempty feedback is included in the editor label and is available as a combined accessibility element below the row. Changes to visible feedback request an announcement while enabled, regardless of editor focus.
- `placeholder`, `accessibilityLabel`, `clearAccessibilityLabel`, and `unitAccessibilityLabel` accept `LocalizedStringResource`. Use generated catalog symbols for app-facing labels and localized `AttributedString` values for feedback messages. VoiceOver announcements resolve the feedback resource using the view’s locale.

### Fee amount fields

[AppFeeAmountField](Components/AppFeeAmountField.swift) provides a decimal text input with a trailing fee-rate unit, defaulting to `sats/vB`.

#### Common usage

The parent owns the text binding and supplies validation feedback. The field fills the available width; its height comes from content and internal padding, with no fixed or minimum height.

```swift
import SwiftUI

struct FeeAmountExample: View {
    @State private var feeRate = ""
    @State private var feedback: AppFeeAmountField.Feedback?
    @FocusState private var isFeeFocused: Bool

    var body: some View {
        VStack(spacing: 12) {
            AppFeeAmountField(
                text: $feeRate,
                placeholder: "1.0",
                feedback: feedback,
                focused: $isFeeFocused
            )

            Button("Focus fee rate") { isFeeFocused = true }
            Button("Dismiss keyboard") { isFeeFocused = false }
        }
    }
}
```

Typing updates `feeRate`; parent updates to that value appear in the field. `focused` is optional: omit it when programmatic focus control is unnecessary. The component manages focus internally in that case.

Using the same example state, provide error or warning feedback after validation:

```swift
feedback = .error("Enter a fee rate greater than zero.")
feedback = .warning("This fee rate is higher than recommended.")
feedback = nil // Remove feedback.
```

`Feedback` accepts an `AttributedString`, so warnings and errors can include styled inline links that activate through SwiftUI's `openURL` environment action:

```swift
if var message = try? AttributedString(
    markdown: "This fee rate is higher than recommended. [Learn why](https://blockstream.com)."
) {
    for run in message.runs where run.link != nil {
        message[run.range].font = AppTypography.Label.smSemiBold.font
        message[run.range].underlineStyle = .single
        message[run.range].foregroundColor = .text.primary
    }

    feedback = .warning(message)
}
```

For a different unit or accessibility wording, replace the field in the example with:

```swift
AppFeeAmountField(
    text: $feeRate,
    unit: "sat/vB",
    accessibilityLabel: "Fee rate",
    unitAccessibilityLabel: "Satoshis per virtual byte"
)
```

`unit` is a visible `String`, while `placeholder`, `accessibilityLabel`, and `unitAccessibilityLabel` accept `LocalizedStringResource`. VoiceOver uses `accessibilityLabel` and `unitAccessibilityLabel` to describe the input and unit. Use generated catalog symbols for app-facing labels and localized `AttributedString` values for feedback messages. VoiceOver announcements resolve the feedback resource using the view’s locale.

#### Notes and limits

- `.disabled(true)` prevents editing, applies disabled text colors, and hides the placeholder and feedback. Existing input text remains visible, and the binding is preserved. Re-enabling restores any feedback still supplied by the parent.
- The unit is a text label. Long units truncate in the middle on one line, sharing the available width with the input. Supply a matching `unitAccessibilityLabel` when changing the unit's meaning.
- The decimal keyboard is an input aid. Parsing, locale handling, numeric limits, fee estimation, and transaction validation belong to the parent; the component binds the raw string.

### Note text areas

[AppNoteTextArea](Components/AppNoteTextArea.swift) wraps a SwiftUI `TextEditor` with a character counter, a clear button, and optional error or warning feedback.

The input area has a fixed height of 140 pt and scrolls internally for longer text. Feedback appears below it and increases the total height, wrapping across multiple lines when needed. The component fills the available width.

#### Common usage

Provide a parent-owned `Binding<String>`. `maxLength` defaults to `200` and sets the counter's denominator only: it does not truncate text, prevent input, or generate feedback. Validate the text in the parent when a limit matters, using the same value for validation and the counter.

```swift
import SwiftUI

struct NoteExample: View {
    private static let noteLimit = 200

    @State private var note = ""
    @State private var isDisabled = false
    @FocusState private var isNoteFocused: Bool

    private var feedback: AppNoteTextArea.Feedback? {
        note.count > Self.noteLimit
            ? .error(String(localized: "The note is too long."))
            : nil
    }

    var body: some View {
        VStack(spacing: 16) {
            AppNoteTextArea(
                text: $note,
                maxLength: Self.noteLimit,
                placeholder: "Add a note (only you can see it).",
                feedback: feedback,
                focused: $isNoteFocused,
                accessibilityLabel: "Note",
                clearAccessibilityLabel: "Clear note"
            )
            .disabled(isDisabled)

            Button("Done") {
                isNoteFocused = false
            }
        }
    }
}
```

Editing and clearing update `note`; changing `note` in the parent updates the editor. Saving, submission rules, and other side effects belong to the screen. An error message alone does not block submission.

`focused` is optional. Omit it to use internal focus state, or pass a `FocusState<Bool>.Binding` as above to control focus from the parent. Set `isNoteFocused = true` to focus the editor and `false` to dismiss its keyboard. The clear button empties the text, focuses the editor, and requests VoiceOver focus for it.

The placeholder is visible only while the text is empty and the editor is unfocused. It is hidden from accessibility. `accessibilityLabel` and `clearAccessibilityLabel` are spoken labels, not visible headings; they default to `Text("Note")` and `Text("Clear note")`.

For advisory feedback, replace `feedback: feedback` in the example with:

```swift
feedback: .warning("Check the note before continuing.")
```

Pass `nil` for no feedback. The parent chooses between `.error` and `.warning`; feedback takes precedence over the focused border color.

`Feedback` accepts an `AttributedString`, so warnings and errors can include styled inline links that activate through SwiftUI's `openURL` environment action:

```swift
if var message = try? AttributedString(
    markdown: "Check the note before continuing. [Learn why](https://blockstream.com)."
) {
    for run in message.runs where run.link != nil {
        message[run.range].font = AppTypography.Label.smSemiBold.font
        message[run.range].underlineStyle = .single
        message[run.range].foregroundColor = .text.primary
    }

    feedback = .warning(message)
}
```

#### Notes and limits

- `.disabled(true)` prevents editing and clearing, applies disabled text and icon colors, and hides the counter and feedback. Existing text and caller-owned feedback are preserved. A clear icon remains visible for nonempty text but is disabled and hidden from accessibility.
- The counter uses Swift `String.count`, including whitespace and newlines. Negative `maxLength` values are normalized to zero. Text can exceed the displayed limit without any automatic color or feedback change.
- The counter overlays the editor's bottom trailing corner; the editor does not reserve a separate bottom area for it. Check long text in the actual screen layout.
- Nonempty feedback is included in the editor's accessibility label and exposed as a combined accessibility element below the input. Changes to visible feedback post a VoiceOver announcement; decorative feedback icons are hidden from accessibility.
- Reduce Motion disables the component's custom state animations and counter transitions. Otherwise, the counter uses a numeric transition on iOS 17+ and an opacity transition on earlier versions.
- `placeholder`, `accessibilityLabel`, and `clearAccessibilityLabel` accept `LocalizedStringResource`. Use generated catalog symbols for app-facing labels and localized `AttributedString` values for feedback messages. VoiceOver announcements resolve the feedback resource using the view’s locale.

### Address text areas

[AppAddressTextArea](Components/AppAddressTextArea.swift) provides multiline address or Lightning invoice input using a native SwiftUI `TextEditor`. It includes a placeholder, a clear button, optional error or warning feedback, and focus and disabled appearances.

The input area has a **fixed height of 140 pt** and scrolls internally when its content exceeds that height. Feedback appears below the input and adds to the component's total height. Width comes from the parent layout.

#### Common usage

Pass a writable `Binding<String>` for the input. The screen owns the value, validation, and any feedback:

```swift
import SwiftUI

struct AddressInputExample: View {
    @State private var address = ""
    @State private var feedback: AppAddressTextArea.Feedback?
    @FocusState private var addressFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            AppAddressTextArea(
                text: $address,
                placeholder: "Enter Address or Lightning Invoice",
                feedback: feedback,
                focused: $addressFocused,
                accessibilityLabel: "Recipient address",
                clearAccessibilityLabel: "Clear recipient address"
            )

            Button("Dismiss keyboard") {
                addressFocused = false
            }
        }
    }
}
```

The placeholder is visible only when the input is empty and unfocused. `accessibilityLabel` names the editor for assistive technologies; it is not a visible label. Its default is `Address`, and the clear button's default label is `Clear address`.

The `focused` parameter is optional. Without it, the component manages focus locally. With the binding from the example, set `addressFocused = true` to request focus or `false` to dismiss it.

The following alternatives replace the input in the example and reuse its `address`, `feedback`, and `addressFocused` state:

```swift
AppAddressTextArea(
    text: $address,
    placeholder: "Enter Address or Lightning Invoice",
    feedback: .error("Enter a valid address or Lightning invoice."),
    focused: $addressFocused
)

AppAddressTextArea(
    text: $address,
    placeholder: "Enter Address or Lightning Invoice",
    feedback: .warning("Check the address and selected network before continuing."),
    focused: $addressFocused
)

AppAddressTextArea(text: $address, placeholder: "Enter Address or Lightning Invoice")
    .disabled(true)
```

Use `feedback: nil` for the normal state. Editing or clearing the text updates the binding; it does not reset caller-provided feedback. Update `feedback` in the screen when its validation result changes.

`Feedback` accepts an `AttributedString`, so warnings and errors can include styled inline links that activate through SwiftUI's `openURL` environment action:

```swift
if var message = try? AttributedString(
    markdown: "Check the address and selected network before continuing. [Learn why](https://blockstream.com)."
) {
    for run in message.runs where run.link != nil {
        message[run.range].font = AppTypography.Label.smSemiBold.font
        message[run.range].underlineStyle = .single
        message[run.range].foregroundColor = .text.primary
    }

    feedback = .warning(message)
}
```

#### Notes and limits

- The component does not parse addresses or invoices, validate their network, or submit payments. These responsibilities belong to the screen and its domain logic.
- The clear button is shown for nonempty input. It clears the binding, requests input focus, and moves VoiceOver focus to the editor. Its icon is 20x20 pt inside a 44x44 pt interaction area. A separate trailing column prevents text from overlapping the button; text does not expand underneath it.
- `.disabled(true)` prevents interaction and hides feedback without changing the bound text or the caller's feedback value. Re-enabling the control restores feedback when it is still supplied. Use a writable binding for editable input; a constant binding discards edits and clear actions.
- Autocapitalization and autocorrection are disabled for the input. The placeholder ignores hit testing and is hidden from accessibility. The clear button has a configurable accessibility label; nonempty feedback is appended to the editor's accessibility label and is also exposed as a combined accessibility element below the input.
- `placeholder`, `accessibilityLabel`, and `clearAccessibilityLabel` accept `LocalizedStringResource`. Use generated catalog symbols for app-facing labels and localized `AttributedString` values for feedback messages. VoiceOver announcements resolve the feedback resource using the view’s locale.

### Text fields

[AppTextField](Components/AppTextField.swift) wraps a single-line SwiftUI `TextField` with design-system typography, semantic colors, a clear button, and optional feedback below the input.

#### Common usage

The field fills the available width. The parent owns the `Binding<String>` and any validation. `placeholder` is a visible prompt, not a persistent title; pass a descriptive `accessibilityLabel` separately.

```swift
import SwiftUI

struct WalletNameExample: View {
    @State private var name = ""
    @FocusState private var isNameFocused: Bool

    private var feedback: AppTextField.Feedback? {
        name.isEmpty ? .info("Enter a name to identify this wallet") : nil
    }

    var body: some View {
        AppTextField(
            text: $name,
            placeholder: "Wallet name",
            feedback: feedback,
            focused: $isNameFocused,
            accessibilityLabel: "Wallet name",
            clearAccessibilityLabel: "Clear wallet name"
        )
    }
}
```

Typing and clearing update `name`; assigning a new value in the parent updates the field. Validation, saving, and submission belong to the screen. Pass `nil` to remove feedback. Clearing text does not reset caller-provided feedback automatically.

`focused` accepts a `FocusState<Bool>.Binding`, not a `Binding<Bool>`. Set `isNameFocused` to `true` or `false` to request or release input focus. Omit `focused` to let the component manage focus internally.

For an error state, replace the field above with the following, using the same state:

```swift
AppTextField(
    text: $name,
    placeholder: "Wallet name",
    feedback: .error("A wallet with this name already exists"),
    focused: $isNameFocused,
    accessibilityLabel: "Wallet name",
    clearAccessibilityLabel: "Clear wallet name"
)
```

`Feedback` accepts an `AttributedString`, so warnings, errors, and info messages can include styled inline links that activate through SwiftUI's `openURL` environment action:

```swift
if var message = try? AttributedString(
    markdown: "Make sure you remember this passphrase. [Learn why](https://blockstream.com)."
) {
    for run in message.runs where run.link != nil {
        message[run.range].font = AppTypography.Label.smSemiBold.font
        message[run.range].underlineStyle = .single
        message[run.range].foregroundColor = .text.primary
    }

    AppTextField(
        text: $name,
        placeholder: "Wallet name",
        feedback: .warning(message)
    )
}
```

Use `.disabled(true)` to prevent editing. The disabled appearance hides the placeholder, clear button, and feedback without changing the bound text or caller-owned feedback.

#### Notes and limits

- The input row has a base minimum height of 60 pt at the default text size, derived from `AppTypography.Label.m.lineHeight` plus 20 pt of vertical padding on each side. This is not a fixed height. Feedback adds its own row and can wrap. Avoid fixed parent heights that clip feedback or larger text.
- Input height and feedback icon size scale using their respective typography tokens. The clear icon stays at 20x20 pt inside a 44 pt wide interaction area. The app's temporary Dynamic Type hosting constraint is described under Typography.
- While enabled, the clear icon remains visible for empty text but is disabled and hidden from accessibility. Clearing nonempty text also requests input focus and accessibility focus on the field.
- The input's accessibility label includes nonempty visible feedback. Nonempty feedback is also exposed as a combined accessibility element below the input, and changes to visible feedback post a `UIAccessibility` announcement. Decorative feedback icons are hidden from accessibility.
- `placeholder`, `accessibilityLabel`, and `clearAccessibilityLabel` accept `LocalizedStringResource`. Use generated catalog symbols for app-facing labels and localized `AttributedString` values for feedback messages. VoiceOver announcements resolve the feedback resource using the view’s locale.
- Custom focus/feedback transitions and clear-icon color animation are disabled when Reduce Motion is enabled.

### Address text

[AppAddressText](Components/AppAddressText.swift) displays addresses, Lightning invoices, and payment URIs using `AppTypography.Code.m`. It accepts an original `String` and a required `format`. Formatting changes only the displayed representation.

| Format | Behavior |
| --- | --- |
| `.grouped(highlightColor:)` | Shows the complete value in groups of four characters. |
| `.groupedAbbreviated(highlightColor:)` | Shows the complete value when it fits within three rows. Otherwise, shows the first and last rows separated by `...`. |
| `.plain` | Shows the complete value without grouping or highlights, wrapping to the available width. If a query follows the first `?`, it starts on a new line; `?` stays on the preceding line. |

#### Common usage

The screen supplies the original values and chooses their presentation. No binding or local state is required:

```swift
import SwiftUI

struct AddressTextExample: View {
    let address: String
    let invoice: String
    let paymentURI: String

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            AppAddressText(
                address,
                format: .grouped(highlightColor: .asset.bitcoin)
            )

            AppAddressText(
                invoice,
                format: .groupedAbbreviated(highlightColor: .asset.lightning)
            )

            AppAddressText(paymentURI, format: .plain)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
```

Both grouped formats require an explicit `highlightColor`, which accents the first two and last two character groups. Choose an existing token such as `.asset.bitcoin`, `.asset.liquid`, `.asset.lightning`, or `.asset.tether` to match the screen's content. The component does not infer a network or asset from the value. `.plain` has no color parameter.

For grouping without a contrasting accent, use `.text.primary` explicitly. The following example reuses `address` from above:

```swift
AppAddressText(address, format: .grouped(highlightColor: .text.primary))
```

#### Notes and limits

- Grouped formats use their intrinsic width and try four columns, then two, then one, according to the available horizontal space. They do not stretch their column spacing to fill an outer frame. The abbreviated format's three-row threshold uses the selected column count, so the same value can become abbreviated in a narrower layout or at a larger text size.
- Groups contain up to four Swift `Character` values; a partial final group is preserved. A single group remains at its intrinsic width, so a parent narrower than that group can still overflow. Avoid fixed parent heights that clip content.
- Typography and the base 20 pt column spacing and 4 pt row spacing scale relative to the `Code.m` typography token.
- `.plain` uses unlimited lines, including when a parent supplies a line limit. It adds only a display line break after the first `?` when a query is present. Parameter order, percent encoding, and subsequent `?` characters remain unchanged.
- Text is rendered left to right, including in RTL interfaces. The component exposes one accessibility element whose label contains the complete original value, including characters omitted by `.groupedAbbreviated`.
- Values are displayed as supplied data, without localization or address validation. Parsing, network selection, copying, QR generation, and payment actions belong to the screen. Use the original value for copying and QR generation, not a grouped or abbreviated display string.

### Progress indicators

[AppProgressBar](Components/AppProgressBar.swift) and [AppProgressRing](Components/AppProgressRing.swift) provide determinate and indeterminate progress indicators adhering to the design system tokens and mobile Figma specifications.

`AppProgressBar` renders a 6 pt horizontal bar. `AppProgressRing` renders a 32 pt circular ring with a 1.5 pt stroke and an optional centered step label.

#### Common usage

Both components fill their natural layout role: `AppProgressBar` expands horizontally to fit its parent, while `AppProgressRing` maintains its fixed proportional circular diameter.

```swift
import SwiftUI

struct ProgressIndicatorsExample: View {
    @State private var currentStep = 1
    private let totalSteps = 3

    var body: some View {
        VStack(spacing: 24) {
            // Determinate progress bar
            AppProgressBar(value: Double(currentStep), total: Double(totalSteps))
                .accessibilityLabel("Form completion")

            // Indeterminate progress bar
            AppProgressBar()
                .accessibilityLabel("Loading content")

            // Discrete step ring (renders "1/3" centered)
            AppProgressRing(completed: currentStep, total: totalSteps)
                .accessibilityLabel("Setup step")

            // Indeterminate progress ring
            AppProgressRing()
                .accessibilityLabel("Connecting to hardware")
        }
    }
}
```

Native SwiftUI `ProgressView` instances can also adopt the design system styling directly:

```swift
ProgressView(value: 0.5)
    .progressViewStyle(.appProgressBar)

ProgressView(value: 2, total: 3) {
    EmptyView()
} currentValueLabel: {
    Text("2/3")
        .font(.label.smSemiBold)
        .foregroundStyle(.text.subtle)
}
.progressViewStyle(.appProgressRing)
```

#### Incorrect usage

##### Relying on progress view styles to display external labels

```swift
// INCORRECT: The title string is ignored by the style.
ProgressView("Uploading file...", value: 0.4)
    .progressViewStyle(.appProgressBar)

// SUPPORTED: Structure external headings using standard SwiftUI stacks.
VStack(alignment: .leading, spacing: 8) {
    Text("Uploading file...")
        .font(.label.m)
    AppProgressBar(value: 0.4)
        .accessibilityLabel("Uploading file")
}
```

*Consequence:* `AppProgressBarStyle` and `AppProgressRingStyle` intentionally render only the indicator graphics (and the centered counter label for the ring) to match specifications. External labels must be arranged in the parent view.

#### Notes and limits

- **Figma track-only design:** The design system styles omit `configuration.label` rendering. Callers own all surrounding typography and headers.
- **Step counter focus:** `AppProgressRing` accepts `completed: Int?` and `total: Int`. Continuous percentage displays belong in `AppProgressBar`.
- **Safe input clamping:** Out-of-bounds inputs (`completed > total`, `value < 0`, negative `total`, `NaN`, or `.infinity`) are automatically sanitized to safe bounded ranges, preventing SwiftUI frame warnings and UI inconsistencies.
- **Built-in spring animation:** Changes to determinate progress automatically animate with a critically damped `.spring(response: 0.35, dampingFraction: 1)`. Animations are scoped strictly to the fill graphics. The centered ring text updates immediately without crossfade artifacts.
- **VoiceOver semantics:** Both indicators isolate their internal drawing primitives (`Capsule`, `Circle`, `TimelineView`) behind `.accessibilityElement(children: .ignore)`. `AppProgressRing` emits `.accessibilityValue(Text("\(completed) of \(total)"))` to avoid dates being announced.
- **Reduce Motion behavior:** Spatial sweeping across the screen and high-speed rotation are disabled when Reduce Motion is enabled. To avoid appearing frozen or crashed, stationary indicators pulse their opacity between `0.35` and `1.0` in a smooth 1.5 s breathing cycle.
- **Dynamic Type & scale:** Track height (6 pt base) and ring diameter (32 pt base) scale with Dynamic Type via `@ScaledMetric`. Centered ring text uses `.lineLimit(1)` and a minimum scale factor of `0.6` to fit large accessibility sizes.

### Alert banners

[AppAlertBanner](Components/AppAlertBanner.swift) renders feedback cards with semantic status styling, an optional dismiss button, and structured action buttons or links. [AppAlertBannerStack](Components/AppAlertBannerStack.swift) coordinates multiple banners in a layered vertical deck that smoothly brings tapped cards to the front.

#### Common usage

The banner requires a localized `title`, `message`, and `feedback` state. Actions are supplied via `@AppAlertBannerActionsBuilder` supporting `AppAlertBannerButton` and `AppAlertBannerLink`. When omitted, `actions` defaults to an empty view.

```swift
import SwiftUI

struct AlertBannerExample: View {
    @State private var showAlert = true

    var body: some View {
        if showAlert {
            AppAlertBanner(
                title: "Action required on multisig setup",
                message: "Two hardware signers require key quorum confirmation.",
                feedback: .warning,
                onDismiss: { showAlert = false }
            ) {
                AppAlertBannerButton("Confirm quorum") {
                    confirmSignatures()
                }
                AppAlertBannerButton("Reject proposal") {
                    rejectProposal()
                }
            }
        }
    }

    private func confirmSignatures() {}
    private func rejectProposal() {}
}
```

For persistent callouts, omit `onDismiss` to hide the trailing close icon:

```swift
AppAlertBanner(
    title: "Read-only watch wallet",
    message: "Keys are stored offline. Outgoing transactions cannot be created.",
    feedback: .info
)
```

To display an external action, use `AppAlertBannerLink`:

```swift
AppAlertBanner(
    title: "Network synchronization delay",
    message: "Liquid network sync is temporarily slower than usual.",
    feedback: .warning,
    onDismiss: { showAlert = false }
) {
    AppAlertBannerLink("Check status page") {
        openStatusUrl()
    }
}
```

#### Stacked banners

`AppAlertBannerStack` arranges multiple alert banners into a layered deck with negative vertical spacing (`default: -68 pt`). Tapping any collapsed card moves it to the front with a spring animation:

```swift
AppAlertBannerStack {
    if showWarning {
        AppAlertBanner(
            title: "Low wallet balance",
            message: "Balance is below threshold for scheduled payouts.",
            feedback: .warning,
            onDismiss: { showWarning = false }
        ) {
            AppAlertBannerButton("Top up") { topUp() }
        }
    }

    if showError {
        AppAlertBanner(
            title: "Transaction failed",
            message: "Node rejected transaction due to mempool fee spike.",
            feedback: .error,
            onDismiss: { showError = false }
        ) {
            AppAlertBannerButton("Retry") { retry() }
        }
    }
}
```

Custom spacing can be specified for compact or link-only banners: `AppAlertBannerStack(spacing: -48) { ... }`.

#### Notes and limits

- **Stack spacing (`-68 pt`):** Matches Figma's `-68 pt` gap to cover the action area (36 pt button + 12 pt spacing + 16 pt bottom padding + 4 pt tuck), leaving only the title and description visible on background cards.
- **Close button (`X`) in a stack:** On the frontmost (expanded) card, the `X` button directly dismisses the banner. On collapsed background cards, child gestures are masked: tapping anywhere on a background card expands it to the front first, preventing accidental dismissals of alerts whose full details have not yet been reviewed.
- **Dual button reflow:** Two buttons default to a horizontal `HStack` with `.primaryInverted` and `.secondaryInverted` styles. If button labels exceed the banner width, `ViewThatFits` automatically reflows them into a full-width vertical stack.
- **Message limits:** `message` is capped at 3 lines with tail truncation to preserve card height consistency. Critical full-length technical payloads should not rely on banner description text alone.
- **VoiceOver:** Banners announce the status severity (`"Error"`, `"Warning"`, `"Info"`) followed by title and message. Inside a stack, background cards are collapsed into single accessible button elements; double-tapping pulls the card to the front.

### Tab bars

[AppTabBar](Components/AppTabBar/AppTabBar.swift) presents caller-provided screens in a native SwiftUI `TabView`. The parent owns the selected tab and badge state.

| Behavior | Compatibility | Liquid Glass |
| --- | --- | --- |
| Tab API | `.tabItem` and `.tag` | `Tab(value:content:label:)` |
| Background | Opaque `.surface.overlay`, with the appearance shadow cleared | System material and selection indicator |
| Titles | `.label.smSemiBold` font; `.text.subtle` normally and `.text.primary` when selected | Same configured font; system title colors |
| Icons | Original `icon` resource in every state; `.icon.subtle` normally and `.icon.base` when selected | Template images; selected tabs use `selectedIcon` when supplied |
| Attention badge | Custom 6 pt `.feedback.negative.accent` dot with a 1 pt transparent cutout | Same custom dot; the badged icon is rendered in `.icon.base` as an original image |

The component supplies `.tint(.icon.base)` in both modes. Liquid Glass therefore uses the design-system selected tint, while the system controls the remaining template-image and label presentation. Badged icons are an exception because their icon and dot colors are baked into one image.

#### Common usage

Use stable IDs of the same type as the selection binding. Items appear in array order. The content closure receives the corresponding ID and can return a different screen for each tab:

```swift
import SwiftUI

private enum WalletTab {
    case home, security
}

struct WalletTabsExample: View {
    @State private var selection: WalletTab = .home
    @State private var requiresBackup = true

    private var items: [AppTabBarItem<WalletTab>] {
        [
            AppTabBarItem(
                id: .home,
                title: String(localized: "Home"),
                icon: .houseLight,
                selectedIcon: .houseFill
            ),
            AppTabBarItem(
                id: .security,
                title: String(localized: "Security"),
                icon: .shieldCheckLight,
                selectedIcon: .shieldCheckFill,
                showsBadge: requiresBackup,
            )
        ]
    }

    var body: some View {
        AppTabBar(selection: $selection, items: items) { tab in
            switch tab {
            case .home:
                WalletHomeExample {
                    selection = .security
                }
            case .security:
                WalletSecurityExample(requiresBackup: $requiresBackup)
            }
        }
    }
}

private struct WalletHomeExample: View {
    let onShowSecurity: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Text("Personal wallet")
                .font(.title.lSemiBold)
            AppButton("Review security", variant: .primary, size: .lg, action: onShowSecurity)
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(.text.primary)
        .background(.surface.canvas)
    }
}

private struct WalletSecurityExample: View {
    @Binding var requiresBackup: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Security")
                .font(.title.lSemiBold)
            AppToggle("Recovery phrase needs backup", isOn: $requiresBackup)
                .font(.label.lSemiBold)
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(.text.primary)
        .background(.surface.canvas)
    }
}
```

Selecting a tab updates `selection`; assigning an item ID to `selection` switches tabs programmatically. Changing `requiresBackup` rebuilds the corresponding item and updates its dot. These screens use illustrative local state; real backup status must come from the wallet's domain logic.

`title` is a `String` and is displayed verbatim, so localize it before passing it.

#### Appearance setup

[UITabBar.configureAppearance()](Components/AppTabBar/UITabBar+DesignSystem.swift) registers fonts and configures the standard and scroll-edge appearances for stacked, inline, and compact-inline layouts. [AppDelegate.setupAppearance()](../../gaios/AppDelegate.swift) already calls it at launch. Standalone previews call it before creating the catalog view.

This setup uses `UITabBar.appearance()` and affects all tab bars, including the existing UIKit wallet tab bar.

#### Notes and limits

- Supply a nonempty array with unique, stable IDs and keep the selection present in it. The wrapper does not validate these conditions or choose a replacement when the selected item is removed. Update the parent selection when changing the available tabs.
- `selectedIcon` is optional and is used only for the selected Liquid Glass tab. If omitted, `icon` is used. Compatibility styling always uses `icon`. Switching assets follows the committed selection; the wrapper does not expose interactive hover progress or interpolate outline and filled assets under the glass lens.
- The badge is a Boolean attention dot, not a native numeric or text badge. It is composited into the icon at the environment's display scale and resolved light/dark colors. Use appropriately sized tab assets; the renderer uses each resource's intrinsic size.
- The `.tint(.icon.base)` set inside the component also propagates into tab content. Apply a screen-specific tint inside a child screen when its controls need another accent. The wrapper does not expose a separate tab-only tint parameter.

### QR codes

[AppQRCode](Components/AppQRCode/AppQRCode.swift) displays a black QR code on a rounded white card with a colored corner frame. The screen supplies `text` or an ordered `frames` sequence and the required `frameColor`. The single-text initializer also accepts an optional asset `icon`, defaulting to `nil`, centered over the QR bitmap. The component does not select an appearance from the payload. It owns the card background, clipping, frame, icon placement and corner clearance.

[AppQRCodeSymbol](Components/AppQRCode/AppQRCodeSymbol.swift) displays a static or multipart QR with its required white scanning margin. Unused container space stays transparent; the symbol adds no card background, corner radius, decorative frame or icon. `AppQRCode` composes `AppQRCodeSymbol` directly on a rounded card, applying corner clearance and the optional centered icon.

[AppQRCodeGenerator](Components/AppQRCode/AppQRCodeGenerator.swift) performs single-pass Core Image encoding with standard quiet-zone clamping. The white scanning margin is part of the symbol and remains present even without decoration.

#### Common usage

**Prefer a dynamic size derived from the available container width.** Use `.relativeWidth()`, which defaults to `AppQRCodeMetrics.widthRatio` (applying a `1.2x` multiplier to the 244 pt base design proportion on a 393 pt-wide screen with 20 pt horizontal padding for optimal hardware-wallet camera readability). Because both `AppQRCode` and `AppQRCodeSymbol` maintain a 1:1 aspect ratio, scaling the proposed width automatically scales the card, frame, and icon without needing a `GeometryReader` on the screen.

In this example, `content` is the address, invoice, or other payload supplied by the parent:

```swift
import SwiftUI

struct ReceiveQRCodeExample: View {
    let content: String

    var body: some View {
        AppQRCode(text: content, frameColor: .asset.bitcoin, icon: .Assets.bitcoinLarge)
            .relativeWidth()
            .accessibilityLabel("Bitcoin receiving address QR code")
            .frame(maxWidth: .infinity)
            .padding(20)
    }
}
```

Use `.relativeWidth()` when replacing the QR in this example with another appearance:

```swift
// Plain symbol with its required white margin; medium correction is the default.
AppQRCodeSymbol(text: content)
    .relativeWidth()

// Brand frame without an icon.
AppQRCode(text: content, frameColor: .asset.bitcoin)
    .relativeWidth()

// Custom combination of an existing brand color and asset icon.
AppQRCode(text: content, frameColor: .asset.liquid, icon: .Assets.genericCoinLiquidLarge)
    .relativeWidth()
```

For multipart data, pass the already-encoded payloads in playback order. In this example, `parts` is the parent's `[String]` of BCUR fragments:

```swift
AppQRCodeSymbol(frames: parts)
    .relativeWidth()

// The same sequence on a rounded white card with a colored frame, without an icon.
AppQRCode(frames: parts, frameColor: .asset.bitcoin)
    .relativeWidth()
```

Both sequence initializers prepare all frames before playback, then cycle through them at four frames per second without transitions. A single frame stays static. They use medium error correction for one frame and low for multiple frames, and do not accept a central icon. `AppQRCodeSymbol(frames:)` omits the card and decorative frame; `AppQRCode(frames:frameColor:)` includes both. BCUR encoding and fragmentation remain the caller's responsibility.

Layout is prepared when generation completes or the container changes. Playback selects prepared frames without recalculating the sequence's geometry on each tick. The rendering and accessibility status use the same preparation result; a sequence that cannot fit shows the insufficient-space state and does not start playback.

The separate [AppQRCodeFrame](Components/AppQRCode/AppQRCodeFrame.swift) is a `Shape` for scanner overlays. It draws only the corner frame; the screen supplies the background, clear window, and scanning behavior. For a scanner window of size `side`:

```swift
AppQRCodeFrame()
    .fill(.icon.base)
    .frame(width: side, height: side)
    .accessibilityHidden(true)
```

#### Notes and limits

- The proposed size determines the component's overall size (1:1 aspect ratio). The component does not read the device screen size. Use `.relativeWidth()` for standard proportional sizing, `.frame(width:height:)` / `.frame(maxWidth:)` for fixed bounds, or omit width modifiers to fill the available container (for example in full-screen enlargement).
- The QR bitmap retains a four-module white quiet zone and uses whole-pixel module scaling. Placement reserves more than `AppQRCodeSymbolMetrics.minimumPadding` (16 pt) of white space around the symbol: 16 pt plus one physical pixel. This counts the bitmap's own quiet zone rather than adding a second fixed padding around it. When composed inside `AppQRCode`, the bitmap, including its quiet zone, also fits inside the rounded card; corner clearance is checked separately and is not added to the minimum white margin. The renderer selects the largest integer module scale satisfying these constraints; dense content can therefore render smaller in the same container. Do not crop or stretch the bitmap to recover that space. If no scale of at least one pixel per module fits, it shows its insufficient-space state.
- Generation runs asynchronously. A progress indicator is shown while loading; a warning icon appears if generation fails or the available size cannot fit the QR. The component does not validate addresses, invoice expiry, networks, or payment details.
- For either sequence initializer, an empty array or any payload that fails generation produces the failure state; partial sequences are not played. Every frame must fit the available size. Generation and playback follow the view's task lifetime and do not require an active SwiftUI scene, so UIKit hosts and interactive previews can play all frames. The task is cancelled when the view disappears or the payloads change. Prepared bitmaps are retained for reuse while the view's state is preserved; changing the payloads regenerates the sequence. Use a live, interactive preview to observe frame changes.
- For a single `text`, `AppQRCode` selects medium error correction without an icon and high with an icon. Both sequence initializers select medium for one frame and low for multiple frames. `AppQRCodeSymbol(text:correction:)` defaults to medium and accepts an explicit `AppQRCodeGenerator.CorrectionLevel`. Higher correction can increase symbol density. Prefer the supplied asset icons for decorated QR codes; an arbitrary image with a larger opaque area can obscure more of the code.
- The central icon keeps its proportional design size unless it exceeds `AppQRCodeMetrics.maximumRatio` (0.40) of the rendered QR bitmap's side. The component uses the smaller of these two sizes, so integer module scaling cannot leave an oversized icon over a smaller bitmap. This limit applies to the full icon asset frame, including transparent margins, and the bitmap measurement includes its quiet zone.
- The cap preserves the 60.1 pt icon frame in the current 244x244 pt catalog examples at @2x and @3x. Other dense payloads can trigger a reduction even at 244 pt. The ratio is a defensive bound checked with the current assets using isolated raster decoding; it does not guarantee physical camera scanning. Recheck scanning when adding icons with different opaque coverage.
- VoiceOver exposes one image element, a generic QR label, and a loading, ready, or failure value. It does not read the full payload. Give it a localized, screen-specific `.accessibilityLabel`; provide copying or sharing through separate screen controls. The English label in the example is illustrative.
- Enlargement belongs to the presenting screen. The [QR catalog](Preview/DesignSystemQRCodeCatalogView.swift) demonstrates `.onLongPressGesture` opening a `.fullScreenCover`, with an equivalent “Enlarge QR” accessibility action. The full-screen example displays the same text without a decorative frame or icon, sizes the QR to the available space with 20 pt margins, and provides a Close button. It lays out the QR at the enlarged size rather than magnifying the existing view with `scaleEffect`.

### Search fields

[AppSearchField](Components/AppSearchField.swift) wraps a single-line SwiftUI `TextField` with a trailing search icon.

#### Common usage

Pass a parent-owned `Binding<String>` and an optional placeholder. The placeholder is visible when the enabled field is empty. Use `accessibilityLabel` for the field's accessible name; it defaults to `"Search"`.

```swift
import SwiftUI

struct AssetSearchExample: View {
    @State private var query = ""
    @State private var isSearchDisabled = false
    @FocusState private var isSearchFocused: Bool

    let onSearch: (String) -> Void

    var body: some View {
        AppSearchField(
            text: $query,
            placeholder: "Search assets",
            focused: $isSearchFocused,
            accessibilityLabel: "Search assets",
            searchAccessibilityLabel: "Submit search",
            onSubmit: {
                onSearch(query)
            }
        )
        .disabled(isSearchDisabled)
    }
}
```

Typing updates `query`; changing `query` in the parent updates the displayed text. The keyboard uses the Search submit label, and submitting calls `onSubmit` when provided. Tapping the trailing search icon focuses the field and triggers `onSubmit` if defined. Filtering, requests, debouncing, and any dismissal of focus belong to the parent. The example's `onSearch` closure is supplied by the screen that uses it.

`placeholder`, `accessibilityLabel`, and `searchAccessibilityLabel` accept `LocalizedStringKey`.

Omit `focused` when external focus control is unnecessary; the component maintains its own focus state:

```swift
// Uses the same query state as the example above.
AppSearchField(
    text: $query,
    placeholder: "Search assets"
)
```

#### Notes and limits

- `.disabled(true)` prevents editing, hides the placeholder, and uses `.text.disabled` for existing text without clearing the binding. The search action button is disabled and hidden from accessibility.
- The trailing magnifying glass is interactive with an Apple-standard minimum 44x44 pt hit target. Tapping it focuses the field and triggers `onSubmit`. There is no built-in clear action.

## Toast

`AppToast` renders a full-width notification. `AppToastCenter.shared` presents it above sheets in a separate, non-key window. Only one toast is visible: a new presentation replaces the previous one and restarts its timer.

Present a notification from the main actor. The default variant is `.neutral` and the default duration is five seconds:

```swift
AppToastCenter.shared.show("Settings updated")
```

Supply a variant or duration when needed:

```swift
AppToastCenter.shared.show(
    "Unable to send transaction",
    variant: .negative,
    duration: .seconds(8)
)
```

Toast presentation belongs to the center and continues across screen navigation. A tap, upward swipe, or timeout dismisses it. Messages accept `LocalizedStringResource`; use the app's localization keys. Variants are `AppToastConfiguration.Variant`: `.positive`, `.negative`, and `.neutral`.

The center creates a new `AppToastItem` for every call. Callers do not construct a presentation model. `AppToastItem` holds the message, variant, and identity used by the visual `AppToast` component; timing belongs to the center.

Presentations require a foreground-active scene and a positive duration. Otherwise they are dismissed immediately. Scene deactivation or disconnection immediately hides and detaches the window. Notifications are not queued for the next activation. Reduce Motion uses an opacity transition, and each new message is announced to VoiceOver. A standalone `AppToast` does not post announcements.

With VoiceOver enabled, the toast is announced and stays visible until manually dismissed, replaced, or the scene deactivates. Automatic dismissal does not depend on speech-completion callbacks. Enabling VoiceOver cancels the timer; disabling it starts the configured duration timer again. The announcement uses the overlay's locale, matching the displayed text. The dismiss button includes a localizable accessibility hint.

## Animations

### Rive animations

[AppRiveView](Animations/AppRiveView.swift) plays Rive animations on screens.

#### Common usage

The screen supplies the frame and optional playback state. Content is centered and aspect-fit inside that frame.

```swift
struct SuccessIllustration: View {
    @State private var isPlaying = true
    @State private var replayCount = 0

    var body: some View {
        VStack {
            AppRiveView(.lightningSuccess, isPlaying: isPlaying)
                .id(replayCount)
                .frame(width: 160, height: 160)

            Toggle("Play animation", isOn: $isPlaying)
            Button("Replay") {
                isPlaying = true
                replayCount += 1
            }
        }
    }
}
```

`isPlaying` defaults to `true`. Setting it to `false` pauses at the current pose; initially paused content shows its starting pose. To restart, change a caller-owned `.id(...)` as above. A new identity creates a fresh player, including a fresh state machine.

System Reduce Motion or `reduceMotion: true` renders the animation's initial pose without playing it. Changing the effective Reduce Motion preference recreates the player at its starting pose. This is a paused Rive rendering, not a separate snapshot image.

If loading fails, the view shows an error-styled "Animation unavailable" message, or a warning icon when the message cannot fit. Both presentations use the accessibility label "Error: Animation unavailable". The failure is logged under the `Rive` category; a missing or invalid file cannot supply an initial pose.

Each animation supplies a default accessibility label. Override `.accessibilityLabel(...)` with localized screen context where needed, or use `.accessibilityHidden(true)` when nearby text already conveys the same information. The English strings in this example are illustrative; use the screen's localization conventions in production.

#### Asset naming and storage

- Store new SwiftUI `.riv` exports in [Resources/Animations](Resources/Animations), with **AppUI** target membership in **Copy Bundle Resources**. Loading resolves the AppUI framework bundle, including in previews.
- Use a unique **lowerCamelCase** semantic name describing the subject and purpose, such as `lightningSuccess.riv`. Match the filename stem exactly to its `AppRiveAnimation` case. Avoid spaces, export dates, version suffixes, and generic names such as `animation01`.
- Keep names unique across AppUI resources even if source subfolders are added: Xcode group-based resource copying flattens these files into the framework bundle.
- Register each export in `AppRiveAnimation`, including a meaningful accessibility label. Ensure its initial pose is visible and communicates the intended meaning, since Reduce Motion displays that pose without playback.
- Author the intended default artboard and default state machine in Rive. The player selects the default artboard, then the default state machine (or the first state machine when no default is set). If none exists, it uses the first timeline animation. Keep loop behavior in the asset. Do not rely on incidental export ordering for files with multiple playback choices.
- Leave existing UIKit assets in `gaios/Rive` under their current names while those screens still use them. `lightningSuccess.riv` is currently an identical copy of `gaios/Rive/lightning_success.riv` so each target owns its resource. When updating it during migration, keep both exports consistent. Remove the legacy copy and registry entry once their UIKit consumers are migrated.

#### Notes and limits

- Playback starts through Rive's `autoPlay` configuration, follows `isPlaying`, and pauses when the view disappears. SwiftUI appearance callbacks do not detect every covering view or scene transition; screens must pass `isPlaying: false` when playback should pause in those situations.
- Playback follows the file's authored completion and loop behavior. A completed timeline can restart when playback is requested again; `isPlaying` is a playback request, not a binding reporting runtime completion.
- Parsed files are cached; mutable models, artboards, and players belong to individual view instances. Changing the animation recreates its playback state.
- This wrapper presents illustrations and disables touch interaction. Interactive state-machine inputs and completion callbacks require a separate, explicit API when a screen needs them.
- The wrapper uses Rive's documented `RiveViewModel.view()` SwiftUI integration and `play()` / `pause()` controls. Revisit API compatibility when upgrading the runtime after migration.

## Resources

- [Foundations](https://www.figma.com/design/P4eT5x6IKQxjHLY8w7ERQM/Foundations--Core-?node-id=143-1939&p=f&t=uxzRkDDtDL4Cp242-0)
- [Mobile iOS](https://www.figma.com/design/rrRLDWQxLNctgPXfkrej7H/Mobile-iOS?node-id=2001-2231&t=6a6xFxzCEKaIf8bM-1)
