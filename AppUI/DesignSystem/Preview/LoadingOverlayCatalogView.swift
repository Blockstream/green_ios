import SwiftUI

struct LoadingOverlayCatalogView: View {
    @State private var isLoading: Bool = false

    var body: some View {
        VStack(spacing: 24) {
            Text("Lightning")
                .font(.title.lSemiBold)

            Text("Send and receive instant payments.")
                .font(.body.l)
                .foregroundStyle(.text.subtle)

            AppButton("Enable Lightning", variant: .primary, size: .lg) {
                isLoading = true
            }
        }
        .multilineTextAlignment(.center)
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(.text.primary)
        .background(.surface.canvas)
        .appLoadingOverlay(isPresented: isLoading, message: "Enabling Lightning...")
        .task(id: isLoading) {
            guard isLoading else { return }
            do {
                try await Task.sleep(for: .seconds(4))
                try Task.checkCancellation()
            } catch {
                isLoading = false
                return
            }
            isLoading = false
            AppToastCenter.shared.show("Lightning enabled", variant: .positive)
        }
    }
}

#Preview("Light") {
    LoadingOverlayCatalogView()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    LoadingOverlayCatalogView()
        .preferredColorScheme(.dark)
}
