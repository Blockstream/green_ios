import SwiftUI

struct DesignSystemAddressTextCatalogView: View {
    private enum Sample {
        static let bitcoin = "bc1qnpa9q7jmkg2drf2p15u7l07auvs9fir7ypaen0"
        static let liquid = "lq1qqtqythr8zcak6lw78qd20rjrq7z7qmymytkh6vedkut05f8xcsc6ychjxyy9gta4sd77tuvry0lr0xakshzxjzngfguwwc4q8"
        static let invoice = "lnbc10u10mlpj7w45psp52p459s81780f39" + String(repeating: "q7jmkg2drf2p15u7", count: 8)
        static let paymentURI = "liquidnetwork:" + liquid + "?assetid=ce091c998b83c78bb71a632313ba3760f1763d9cfcffae02258ffa9865a37bd2"
        static let multipleParameters = paymentURI + "&amount=0.001&label=Coffee%20%26%20cake"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                section("Grouped") {
                    example("Bitcoin") {
                        AppAddressText(Sample.bitcoin, format: .grouped(highlightColor: .asset.bitcoin))
                    }
                    example("Liquid / AMP") {
                        AppAddressText(Sample.liquid, format: .grouped(highlightColor: .asset.liquid))
                    }
                    example("Lightning") {
                        AppAddressText(Sample.invoice, format: .grouped(highlightColor: .asset.lightning))
                    }
                }

                section("Grouped abbreviated") {
                    example("Short values remain complete") {
                        AppAddressText(Sample.bitcoin, format: .groupedAbbreviated(highlightColor: .asset.bitcoin))
                    }
                    example("Liquid") {
                        AppAddressText(Sample.liquid, format: .groupedAbbreviated(highlightColor: .asset.liquid))
                    }
                    example("Lightning") {
                        AppAddressText(Sample.invoice, format: .groupedAbbreviated(highlightColor: .asset.lightning))
                    }
                }

                section("Plain") {
                    example("Address without query") {
                        plainCard(Sample.liquid)
                    }
                    example("Payment URI — query starts after ?") {
                        plainCard(Sample.paymentURI)
                    }
                    example("Multiple parameters and percent encoding") {
                        plainCard(Sample.multipleParameters)
                    }
                }

                section("Narrow container") {
                    AppAddressText(Sample.bitcoin, format: .grouped(highlightColor: .text.primary))
                        .frame(width: 160, alignment: .leading)
                    AppAddressText(Sample.invoice, format: .groupedAbbreviated(highlightColor: .asset.lightning))
                        .frame(width: 160, alignment: .leading)
                }

                section("Edge cases") {
                    example("Short value") {
                        AppAddressText("bc1q", format: .groupedAbbreviated(highlightColor: .text.primary))
                    }
                    example("Partial final group") {
                        AppAddressText("bc1q123456789", format: .grouped(highlightColor: .text.primary))
                    }
                    example("Repeated groups") {
                        AppAddressText(String(repeating: "abcd", count: 9), format: .grouped(highlightColor: .text.primary))
                    }
                    example("Empty value") {
                        AppAddressText("", format: .grouped(highlightColor: .text.primary))
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .background(.surface.canvas)
    }

    private func section<Content: View>(_ title: LocalizedStringResource, @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 16) {
            Text(title)
                .font(.title.sSemiBold)
                .foregroundStyle(.text.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
            content()
        }
    }

    private func example<Content: View>(_ title: LocalizedStringResource, @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.label.sm)
                .foregroundStyle(.text.subtle)
                .frame(maxWidth: .infinity, alignment: .leading)
            content()
        }
    }

    private func plainCard(_ value: String) -> some View {
        AppAddressText(value, format: .plain)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(.surface.base, in: RoundedRectangle(cornerRadius: 4))
    }
}

#Preview {
    DesignSystemAddressTextCatalogView()
}
