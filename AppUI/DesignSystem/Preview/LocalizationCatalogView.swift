import SwiftUI

private struct SupportedLanguage: Identifiable {
    let id: String
    let name: String
    let flag: String
}

// Localization preview only and does not require review
struct LocalizationCatalogView: View {
    @Environment(\.locale) private var appLocale

    @State private var selectedLanguage: String = "app_default"
    @State private var attempts = 3
    @State private var blockNumber = 840_000
    @State private var confirmations = 2
    @State private var showsSaveSheet = false

    private let supportedLanguages: [SupportedLanguage] = [
        SupportedLanguage(id: "en", name: "English", flag: "🇺🇸"),
        SupportedLanguage(id: "it", name: "Italiano", flag: "🇮🇹"),
        SupportedLanguage(id: "uk", name: "Українська", flag: "🇺🇦"),
        SupportedLanguage(id: "pt-BR", name: "Português", flag: "🇧🇷")
    ]

    private var activeLocale: Locale {
        if selectedLanguage == "app_default" {
            return appLocale
        } else {
            return Locale(identifier: selectedLanguage)
        }
    }

    private var activeLanguageDisplayName: String {
        let code = activeLocale.identifier
        if let match = supportedLanguages.first(where: { $0.id == code }) {
            return "\(match.flag) \(match.name) (\(code))"
        }
        return activeLocale.localizedString(forIdentifier: code)?.capitalized ?? code
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Label("Current App Locale", systemImage: "link.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.tint)
                        Spacer()
                        Text(appLocale.identifier)
                            .font(.caption.monospaced().weight(.bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.secondary.opacity(0.15))
                            .clipShape(Capsule())
                    }

                    Text("Inherited from Green Settings via FixedDynamicTypeHostingController.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Divider()
                        .padding(.vertical, 4)

                    HStack {
                        Text("Active Language:")
                            .font(.subheadline)
                        Spacer()
                        Text(activeLanguageDisplayName)
                            .font(.subheadline.weight(.medium))
                    }

                    Picker("Language Source", selection: $selectedLanguage) {
                        Text("📱 App Default (\(appLocale.identifier))").tag("app_default")
                        ForEach(supportedLanguages) { lang in
                            Text("\(lang.flag) \(lang.name)").tag(lang.id)
                        }
                    }
                    .pickerStyle(.menu)
                }
                .padding(.vertical, 4)
            } header: {
                Text("Sync & Verification")
            } footer: {
                Text("By default, this preview uses the language set in the app settings. You can also override it to test other locales live.")
            }

            Section("1. Text with Dot Notation (.xcstrings)") {
                row(title: "Text(.idCancel)", view: Text(.idCancel))
                row(title: "Text(.idSave)", view: Text(.idSave))
                row(title: "Text(.idContinue)", view: Text(.idContinue))
                row(title: "Text(.idWarning)", view: Text(.idWarning))
            }

            Section("2. Label with Dot Notation") {
                row(title: "Label(.idSettings, ...)", view: Label(.idSettings, systemImage: "gearshape"))
                row(title: "Label(.idSecurity, ...)", view: Label(.idSecurity, systemImage: "shield.checkerboard"))
                row(title: "Label(.idSend, ...)", view: Label(.idSend, systemImage: "arrow.up.right"))
                row(title: "Label(.idReceive, ...)", view: Label(.idReceive, systemImage: "arrow.down.left"))
            }

            Section("3. String(localized:) Evaluation") {
                VStack(alignment: .leading, spacing: 4) {
                    Text("String(localized: .idSecurity)")
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                    Text(localizedString(.idSecurity))
                        .font(.body)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("String(localized: .idSave)")
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                    Text(localizedString(.idSave))
                        .font(.body)
                }
            }

            Section("4. Dynamic Formatting & Numbers (%d)") {
                VStack(alignment: .leading, spacing: 8) {
                    Stepper("Attempts: \(attempts)", value: $attempts, in: 0...10)
                    row(title: "Text(.idAttemptsRemainingD(\(attempts)))", view: Text(.idAttemptsRemainingD(Int32(attempts))))
                }

                VStack(alignment: .leading, spacing: 8) {
                    Stepper("Block: \(blockNumber)", value: $blockNumber, step: 1000)
                    row(title: "Text(.idBlockD(\(blockNumber)))", view: Text(.idBlockD(Int32(blockNumber))))
                }

                VStack(alignment: .leading, spacing: 8) {
                    Stepper("Confirmations: \(confirmations)/6", value: $confirmations, in: 0...6)
                    row(title: "Text(.idD6Confirmations(\(confirmations)))", view: Text(.idD6Confirmations(Int32(confirmations))))
                }
            }

            Section("5. Button with Localized Content") {
                AppButton(.idSave, variant: .primary, size: .lg) {
                    showsSaveSheet = true
                }

                Button(role: .cancel) {
                } label: {
                    Text(.idCancel)
                }
                .buttonStyle(.bordered)
            }
        }
        .listStyle(.insetGrouped)
        .appBottomSheet(isPresented: $showsSaveSheet, title: .idSave) {
            AppButton(.idCancel, variant: .secondary, size: .md) {
                showsSaveSheet = false
            }
            .padding(20)
        }
        .environment(\.locale, activeLocale)
    }

    private func localizedString(_ resource: LocalizedStringResource) -> String {
        var copy = resource
        copy.locale = activeLocale
        return String(localized: copy)
    }

    private func row<V: View>(title: String, view: V) -> some View {
        HStack {
            Text(title)
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)
            Spacer()
            view
                .font(.body)
                .foregroundStyle(.primary)
        }
    }
}

#Preview {
    NavigationStack {
        LocalizationCatalogView()
            .navigationTitle("Localization")
    }
}
