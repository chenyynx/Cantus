import SwiftUI

extension View {
    /// 顶部附加条（片子行、分段器）。
    /// 之前滑动时会跟导航栏一起收起，但切换显隐会改顶部安全区、反过来又改滚动位置，
    /// 真机上来回抖甚至卡死，所以现在固定显示，交给系统大标题自己收起。
    func scrollAwaySafeAreaBar<Bar: View>(@ViewBuilder _ bar: @escaping () -> Bar) -> some View {
        safeAreaBar(edge: .top) { bar() }
    }
}
