import SwiftUI

extension View {
    /// 顶部附加条（片子行、分段器）：在顶部时显示，往下滑就和导航栏一起收走，回到顶部再出现。
    /// 跟 ContentView 的 ScrollAwayTopBar 用同一个阈值，两者同时收起。
    func scrollAwaySafeAreaBar<Bar: View>(@ViewBuilder _ bar: @escaping () -> Bar) -> some View {
        modifier(ScrollAwaySafeAreaBar(bar: bar))
    }
}

private struct ScrollAwaySafeAreaBar<Bar: View>: ViewModifier {
    let bar: () -> Bar

    @State private var isScrolledAway = false

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top > ScrollAwayMetrics.threshold
            } action: { _, scrolledAway in
                withAnimation(.smooth(duration: 0.25)) {
                    isScrolledAway = scrolledAway
                }
            }
            .safeAreaBar(edge: .top) {
                if !isScrolledAway {
                    bar()
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
    }
}

enum ScrollAwayMetrics {
    /// 超过这么多 pt 就收起；留一点余量，避免回弹时来回闪。
    static let threshold: CGFloat = 24
}
