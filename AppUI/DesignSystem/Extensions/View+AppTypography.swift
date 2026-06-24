import SwiftUI

extension View {
    func font(_ typography: AppTypography.Style) -> some View {
        font(typography.font)
    }
}
