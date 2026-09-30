import SwiftUI
import Combine

public struct DemoAccountsView: View {

    @StateObject private var viewModel: DemoAccountsViewModel
    @Environment(\.dismiss) var dismiss
    @State private var isShowingErrorAlert = false

    public init(viewModel: DemoAccountsViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    public var body: some View {
        VStack {
            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let accounts = viewModel.accounts {
                List {
                    ForEach(accounts) { account in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(account.name)
                                .font(.headline)
                            HStack {
                                Text(account.type)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text("Pointer: \(account.pointer)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            HStack {
                                Text("Network: \(account.network)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text("Balance: \(account.balance) sat")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            HStack {
                                Spacer()
                                Button("Archive") {
                                    Task {
                                        await viewModel.archiveAccount(accountId: account.id)
                                    }
                                }
                                .font(.caption)
                                .foregroundColor(.red)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle("Accounts")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            Task {
                await viewModel.loadAccounts()
            }
        }
        .onChange(of: viewModel.errorMessage) { errorMessage in
            isShowingErrorAlert = errorMessage != nil
        }
        .alert(
            "Error",
            isPresented: $isShowingErrorAlert,
            presenting: viewModel.errorMessage
        ) { _ in
            Button("OK") {
                viewModel.clearError()
            }
        } message: { error in
            Text(error)
        }
    }
}
struct DemoAccounts_Previews: PreviewProvider {

    static var previews: some View {
        NavigationView {
            DemoAccountsView(
                viewModel: DemoAccountsViewModel(
                    demoService: MockDemoService()
                )
            )
        }
        .preferredColorScheme(.dark)
    }
}
