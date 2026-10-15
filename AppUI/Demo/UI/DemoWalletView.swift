import SwiftUI

public struct DemoWalletView: View {

    @ObservedObject private var viewModel: DemoWalletViewModel
    @State private var isRotating = false

    public init(viewModel: DemoWalletViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack {
            Image("logo")
                .resizable()
                .frame(width: 100, height: 100)
                .padding(.top, 16)
                .rotationEffect(.degrees(isRotating ? 360 : 0))
                .onAppear {
                    withAnimation(.linear(duration: 40).repeatForever(autoreverses: false)) {
                        isRotating = true
                    }
                }
            Text("Blockstream")
                .font(.title)
                .foregroundStyle(.text.primary)
                .padding(.top)
            Text("SwiftUI Demo")
                .font(.subheadline)
                .foregroundStyle(.text.subtle)
                .padding(.bottom)

            List {
                Section {
                    content
                } header: {
                    Text("Wallet Information")
                } footer: {
                    Text("Real wallet data from WalletManager")
                }
            }
        }
        .onAppear {
            Task {
                await viewModel.loadIfNeeded()
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading {
            ProgressView()
        } else if let walletData = viewModel.demoData {
            LabeledContent("Wallet Name", value: walletData.walletName)
            LabeledContent("Wallet Type", value: walletData.walletType)
            LabeledContent("Network", value: walletData.network)
            Button(action: viewModel.showAccounts) {
                LabeledContent("Accounts", value: String(walletData.accountsCount))
                    .foregroundStyle(.text.primary)
            }
            HStack {
                Text("Connected")
                Spacer()
                Image(systemName: walletData.isConnected ? "checkmark.circle.fill" : "xmark.circle")
                    .foregroundStyle(walletData.isConnected ? .green : .red)
            }
            HStack {
                Text("Logged In")
                Spacer()
                Image(systemName: walletData.isLoggedIn ? "checkmark.circle.fill" : "xmark.circle")
                    .foregroundStyle(walletData.isLoggedIn ? .green : .red)
            }
        } else if let error = viewModel.errorMessage {
            Text(error)
                .foregroundStyle(.red)
        }
    }
}

#Preview {
    NavigationStack {
        DemoWalletView(
            viewModel: DemoWalletViewModel(
                demoService: MockDemoService()
            )
        )
    }
    .preferredColorScheme(.dark)
}

