import SwiftUI

public struct DemoSettingsView: View {
    @ObservedObject private var viewModel: DemoSettingsViewModel

    public init(viewModel: DemoSettingsViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header

                VStack(spacing: 5) {
                    ForEach(viewModel.topRows) { row in
                        DemoSettingsToggleCard(
                            title: row.title,
                            subtitle: row.subtitle,
                            footer: row.footer,
                            isOn: viewModel.binding(for: row.keyPath)
                        )
                    }

                    DemoSettingsNavigationCard(title: viewModel.languageTitle) {
                        // Demo action only.
                    }

                    ForEach(viewModel.bottomRows) { row in
                        DemoSettingsToggleCard(
                            title: row.title,
                            subtitle: row.subtitle,
                            footer: row.footer,
                            isOn: viewModel.binding(for: row.keyPath)
                        )
                    }

                    Text(viewModel.maxLimitText("2 BTC"))
                        .font(.label.m)
                        .foregroundStyle(.text.subtle)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 4)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
        .appBottomSheet(
            isPresented: $viewModel.showsInfo,
            title: LocalizedStringKey(String(localized: viewModel.infoTitle))
        ) {
            Text(viewModel.headerTitle)
                .font(.body.m)
                .foregroundStyle(.text.primary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
        }
    }

    private var header: some View {
        Text(viewModel.headerTitle)
            .font(.title.sSemiBold)
            .foregroundStyle(.text.primary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, alignment: .center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 0)
            .padding(.vertical, 8)
    }
}

private struct DemoSettingsToggleCard: View {
    let title: LocalizedStringResource
    var subtitle: LocalizedStringResource?
    var footer: LocalizedStringResource?
    @Binding var isOn: Bool

    var body: some View {
        AppToggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: subtitle == nil && footer == nil ? 0 : 4) {
                Text(title)
                    .font(.label.lSemiBold)
                    .foregroundStyle(.text.primary)

                if let subtitle {
                    Text(subtitle)
                        .font(.label.m)
                        .foregroundStyle(.text.subtle)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let footer {
                    Text(footer)
                        .font(.label.mMedium)
                        .foregroundStyle(.action.primary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .modifier(DemoSettingsCardChrome(verticalPadding: subtitle == nil && footer == nil ? 22 : 18))
    }
}

private struct DemoSettingsNavigationCard: View {
    let title: LocalizedStringResource
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(title)
                    .font(.label.lSemiBold)
                    .foregroundStyle(.text.primary)

                Spacer(minLength: 12)

                Image(systemName: "chevron.right")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.icon.base)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
        .buttonStyle(.plain)
        .modifier(DemoSettingsCardChrome(cornerRadius: 12, verticalPadding: 18))
    }
}

private struct DemoSettingsCardChrome: ViewModifier {
    var cornerRadius: CGFloat = 8
    var verticalPadding: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 20)
            .padding(.vertical, verticalPadding)
            .background(Color.surface.base, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.border.subtle, lineWidth: 1)
            }
    }
}

#Preview {
    DemoSettingsView(viewModel: DemoSettingsViewModel())
        .preferredColorScheme(.dark)
        .environment(\.locale, Locale(identifier: "it"))
}
