# Design System

SwiftUI color and typography tokens.

Preview: **DEBUG build → Home → palette icon → Colors / Typography**.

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

## Resources

- [Foundations](https://www.figma.com/design/P4eT5x6IKQxjHLY8w7ERQM/Foundations--Core-?node-id=143-1939&p=f&t=uxzRkDDtDL4Cp242-0)
- [Mobile iOS](https://www.figma.com/design/rrRLDWQxLNctgPXfkrej7H/Mobile-iOS?node-id=2001-2231&t=6a6xFxzCEKaIf8bM-1)
