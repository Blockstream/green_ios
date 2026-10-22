import SwiftUI

private enum QRCodePreviewSize: String, CaseIterable {
    case proportional = "Design proportion"
    case design = "Design"
    case compact = "Compact"
    case adaptive = "Available width"

    var widthRatio: CGFloat? {
        self == .proportional ? AppQRCodeMetrics.widthRatio : nil
    }

    var maxWidth: CGFloat? {
        switch self {
        case .design: return AppQRCodeMetrics.baseSize
        case .compact: return 144
        case .adaptive, .proportional: return nil
        }
    }

    var name: String {
        if let maxWidth {
            return "\(rawValue) - \(Int(maxWidth)) pt"
        }
        return rawValue
    }
}

private enum QRCodePreviewVariant: CaseIterable {
    case bitcoin
    case liquid
    case lightning
    case tether
    case genericCoin
    case generic

    var frameColor: Color {
        switch self {
        case .bitcoin: return .asset.bitcoin
        case .liquid: return .asset.liquid
        case .lightning: return .asset.lightning
        case .tether: return .asset.tether
        case .genericCoin, .generic: return .icon.brand
        }
    }

    var icon: ImageResource? {
        switch self {
        case .bitcoin: return .Assets.bitcoinLarge
        case .liquid: return .Assets.liquidLarge
        case .lightning: return .Assets.lightningLarge
        case .tether: return .Assets.usdtLarge
        case .genericCoin: return .Assets.genericCoinLarge
        case .generic: return nil
        }
    }

    var previewName: String {
        switch self {
        case .bitcoin: return "Bitcoin"
        case .liquid: return "Liquid"
        case .lightning: return "Lightning"
        case .tether: return "Tether"
        case .genericCoin: return "Generic Coin"
        case .generic: return "Generic"
        }
    }

    var previewContent: String {
        // Synthetic, non-payable content with representative payload lengths for QR previews.
        switch self {
        case .bitcoin:
            return "bc1q" + String(String(repeating: "preview", count: 6).prefix(38))
        case .liquid:
            return "lq1qq" + String(String(repeating: "preview", count: 14).prefix(96))
        case .lightning:
            return "lnbc" + String(String(repeating: "preview", count: 49).prefix(339))
        case .tether:
            return "liquidnetwork:lq1qq" + String(String(repeating: "preview", count: 14).prefix(96))
                + "?assetid=" + String(repeating: "0123456789abcdef", count: 4)
        case .genericCoin:
            return "liquidnetwork:lq1qq" + String(String(repeating: "preview", count: 14).prefix(96))
                + "?assetid=" + String(repeating: "fedcba9876543210", count: 4)
        case .generic: return "Generic"
        }
    }
}

struct DesignSystemQRCodeCatalogView: View {
    @State private var selectedSize = QRCodePreviewSize.proportional
    @State private var selectedVariant = QRCodePreviewVariant.bitcoin
    @State private var showsIcon = true
    @State private var showsScannerPreview = false
    @State private var showsLightningPreview = false
    @State private var showsEnlargedFrames = false

    // Synthetic payloads demonstrate playback only; they are not multipart BCUR data
    private static let previewFrames = (1...4).map { "Preview frame \($0) of 4" }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Text("Size")
                        .font(.headline)
                    Spacer()
                    Picker("Size", selection: $selectedSize) {
                        ForEach(QRCodePreviewSize.allCases, id: \.self) { size in
                            Text(size.name).tag(size)
                        }
                    }
                    .pickerStyle(.menu)
                }

                HStack {
                    Text("Variant")
                        .font(.headline)
                    Spacer()
                    Picker("Variant", selection: $selectedVariant) {
                        ForEach(QRCodePreviewVariant.allCases, id: \.self) { variant in
                            Text(variant.previewName).tag(variant)
                        }
                    }
                    .pickerStyle(.menu)
                }

                if selectedVariant.icon != nil {
                    Picker("Content", selection: $showsIcon) {
                        Text("Without Icon").tag(false)
                        Text("With Icon").tag(true)
                    }
                    .pickerStyle(.segmented)
                }

                Divider()

                QRCodePreviewRow(
                    size: selectedSize,
                    variant: selectedVariant,
                    showsIcon: showsIcon
                )

                Divider()

                Text("Plain QR symbol")
                    .font(.headline)
                AppQRCodeSymbol(text: selectedVariant.previewContent)
                    .relativeWidth(selectedSize.widthRatio)
                    .frame(maxWidth: selectedSize.maxWidth)
                    .frame(maxWidth: .infinity)

                Divider()

                Text("Multipart QR")
                    .font(.headline)
                Text("Four synthetic payloads at 4 frames per second. Long-press to enlarge. These are not BCUR fragments.")
                    .font(.caption)
                    .foregroundStyle(.text.subtle)

                AppQRCodeSymbol(frames: Self.previewFrames)
                    .relativeWidth(selectedSize.widthRatio)
                    .frame(maxWidth: selectedSize.maxWidth)
                    .contentShape(Rectangle())
                    .onLongPressGesture {
                        showsEnlargedFrames = true
                    }
                    .accessibilityAction(named: Text("Enlarge QR")) {
                        showsEnlargedFrames = true
                    }
                    .frame(maxWidth: .infinity)

                Divider()

                Text("Multipart QR with frame")
                    .font(.headline)
                AppQRCode(frames: Self.previewFrames, frameColor: selectedVariant.frameColor)
                    .relativeWidth(selectedSize.widthRatio)
                    .frame(maxWidth: selectedSize.maxWidth)
                    .frame(maxWidth: .infinity)

                Divider()

                AppButton("Scanner preview", variant: .secondary, size: .lg) {
                    showsScannerPreview = true
                }

                AppButton("Lightning screen preview", variant: .secondary, size: .lg) {
                    showsLightningPreview = true
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .background(Color.surface.canvas)
        .sheet(isPresented: $showsScannerPreview) {
            NavigationStack {
                QRCodeScannerPreview()
            }
        }
        .fullScreenCover(isPresented: $showsLightningPreview) {
            NavigationStack {
                QRCodeLightningScreenPreview()
            }
        }
        .fullScreenCover(isPresented: $showsEnlargedFrames) {
            NavigationStack {
                QRCodeEnlargedPreview(frames: Self.previewFrames)
            }
        }
    }
}

private struct QRCodePreviewRow: View {
    @State private var showsEnlargedQR = false

    let size: QRCodePreviewSize
    let variant: QRCodePreviewVariant
    let showsIcon: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(variant.previewName)
                .font(.headline)

            AppQRCode(
                text: variant.previewContent,
                frameColor: variant.frameColor,
                icon: showsIcon ? variant.icon : nil
            )
            .relativeWidth(size.widthRatio)
            .frame(maxWidth: size.maxWidth)
            .contentShape(Rectangle())
            .onLongPressGesture {
                showsEnlargedQR = true
            }
            .accessibilityAction(named: Text("Enlarge QR")) {
                showsEnlargedQR = true
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.vertical, 8)
        .fullScreenCover(isPresented: $showsEnlargedQR) {
            NavigationStack {
                QRCodeEnlargedPreview(frames: [variant.previewContent])
            }
        }
    }
}

private struct QRCodeEnlargedPreview: View {
    @Environment(\.dismiss) private var dismiss

    let frames: [String]
    var padding: CGFloat = 20

    var body: some View {
        AppQRCodeSymbol(frames: frames)
            .padding(padding)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityLabel("Enlarged QR code")
            .background(.surface.canvas)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
    }
}

private struct QRCodeScannerPreview: View {
    @Environment(\.dismiss) private var dismiss

    private let baseFrameSize: CGFloat = 260
    private let horizontalPadding: CGFloat = 20

    var body: some View {
        GeometryReader { geometry in
            let proportionalSide = geometry.size.width * baseFrameSize / AppQRCodeMetrics.baseScreenWidth
            let side = max(0, min(proportionalSide, min(geometry.size.width, geometry.size.height) - horizontalPadding * 2))
            let opening = CGRect(
                x: (geometry.size.width - side) / 2,
                y: (geometry.size.height - side) / 2,
                width: side,
                height: side
            )
            let radius = AppQRCodeMetrics.frameCornerRadius * side / AppQRCodeMetrics.baseSize

            ZStack {
                QRCodeScannerBackground()

                Rectangle()
                    .fill(.ultraThinMaterial)
                    .mask {
                        QRCodeScannerMask(opening: opening, cornerRadius: radius)
                            .fill(style: FillStyle(eoFill: true))
                    }

                AppQRCodeFrame()
                    .fill(.icon.base)
                    .frame(width: side, height: side)
                    .position(x: opening.midX, y: opening.midY)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Scanner preview with a clear window and blurred surroundings")
        }
        .ignoresSafeArea()
        .navigationTitle("Scan QR")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Close") { dismiss() }
            }
        }
    }
}

private struct QRCodeScannerMask: Shape {
    let opening: CGRect
    let cornerRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path(rect)
        path.addRoundedRect(in: opening, cornerSize: CGSize(width: cornerRadius, height: cornerRadius))
        return path
    }
}

private struct QRCodeScannerBackground: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { timeline in
            let phase = timeline.date.timeIntervalSinceReferenceDate / 6

            LinearGradient(
                colors: [.asset.liquid, .asset.bitcoin, .asset.lightning, .asset.tether],
                startPoint: UnitPoint(x: 0.5 + sin(phase) * 0.5, y: 0),
                endPoint: UnitPoint(x: 0.5 + cos(phase) * 0.5, y: 1)
            )
            .overlay {
                Canvas { context, size in
                    let spacing: CGFloat = 40
                    let offset = CGFloat(sin(phase)) * spacing
                    var grid = Path()

                    for x in stride(from: -spacing, through: size.width + spacing, by: spacing) {
                        grid.move(to: CGPoint(x: x + offset, y: 0))
                        grid.addLine(to: CGPoint(x: x + offset, y: size.height))
                    }
                    for y in stride(from: -spacing, through: size.height + spacing, by: spacing) {
                        grid.move(to: CGPoint(x: 0, y: y + offset))
                        grid.addLine(to: CGPoint(x: size.width, y: y + offset))
                    }
                    context.stroke(grid, with: .color(.white.opacity(0.5)), lineWidth: 2)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

// Fixed test-only BCUR request (BIP85 index 0 with a static test key) for physical Jade camera scan testing.
private enum QRCodeLightningPreviewData {
    static let frames: [String] = [
        "ur:jade-bip8539-request/1-2/lpadaocsfscyuyfhnbpmhdctotinjtkpjnhektjljpiejkbnihinjtieihksaeiyjokpidjeihkkhdclaxsghlhggucpiy",
        "ur:jade-bip8539-request/2-2/lpaoaocsfscyuyfhnbpmhdctglcmcpknsobbgdfxrpmspmtimebwmdpkgsidryykhdgeashtdsqzjscwjnaxaeplbtwzmd",
        "ur:jade-bip8539-request/3-2/lpaxaocsfscyuyfhnbpmhdctotinjtkpjnhektjljpiejkbnihinjtieihksaeiyjokpidjeihkkhdclaxsghltogydpzo",
        "ur:jade-bip8539-request/4-2/lpaaaocsfscyuyfhnbpmhdctglcmcpknsobbgdfxrpmspmtimebwmdpkgsidryykhdgeashtdsqzjscwjnaxaeueknvejk",
        "ur:jade-bip8539-request/5-2/lpahaocsfscyuyfhnbpmhdctotinjtkpjnhektjljpiejkbnihinjtieihksaeiyjokpidjeihkkhdclaxsghlrndsfrca",
        "ur:jade-bip8539-request/6-2/lpamaocsfscyuyfhnbpmhdctwelbgsbsoxgrdidwsswfueuowkknzotodtcyrymudefhjeehfxsndtftjtsohlotnnpfjn"
    ]
}

private struct QRCodeLightningScreenPreview: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showsEnlargedQR = false
    @State private var showsScanner = false

    private let spacing: CGFloat = 20

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: spacing) {
                    header

                    AppQRCode(frames: QRCodeLightningPreviewData.frames, frameColor: .border.brand)
                        .relativeWidth()
                        .accessibilityLabel("Lightning authorization QR code")

                    increaseSizeButton
                }
                .frame(maxWidth: .infinity)
                .padding(spacing)
            }

            VStack(spacing: spacing) {
                informationBanner

                AppButton("Next", variant: .primary, size: .lg) {
                    showsScanner = true
                }
            }
            .padding(spacing)
        }
        .background(.surface.canvas)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $showsEnlargedQR) {
            NavigationStack {
                QRCodeEnlargedPreview(frames: QRCodeLightningPreviewData.frames, padding: 0)
                    .environment(\.colorScheme, .light)
            }
        }
        .sheet(isPresented: $showsScanner) {
            NavigationStack { QRCodeScannerPreview() }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Text("Enable Lightning (Scan Test)")
                .font(.title.sBold)
                .foregroundStyle(.text.primary)
            Text("Design-system scan test for a test wallet only.\nUnlock your Jade and scan this QR.")
                .font(.label.l)
                .foregroundStyle(.text.subtle)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }

    private var increaseSizeButton: some View {
        AppButton(variant: .secondary, size: .sm, action: { showsEnlargedQR = true }) {
            HStack(spacing: 4) {
                Image(systemName: "plus.magnifyingglass")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 16, height: 16)
                    .accessibilityHidden(true)
                Text("Increase QR Size")
            }
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    private var informationBanner: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.circle.fill")
                .resizable()
                .scaledToFit()
                .frame(width: 24, height: 24)
                .foregroundStyle(.feedback.info.accent)
                .padding(.vertical, 8)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 0) {
                Text("Scan Test Only (Test Wallet)")
                    .font(.label.lSemiBold)
                    .foregroundStyle(.text.primary)
                Text("Uses a static BCUR fixture to test Jade camera scanning. Do not use for actual Lightning setup.")
                    .font(.label.m)
                    .foregroundStyle(.text.subtle)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.top, 12)
        .padding(.bottom, 16)
        .padding(.leading, 16)
        .padding(.trailing, 12)
        .background(.feedback.info.fill, in: RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(.feedback.info.stroke, lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        QRCodeLightningScreenPreview()
    }
}

#Preview {
    DesignSystemQRCodeCatalogView()
}
