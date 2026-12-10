import SwiftUI

extension View {
    /// 顶部附加条（片子行、分段器）。
    /// 之前滑动时会跟导航栏一起收起，但切换显隐会改顶部安全区、反过来又改滚动位置，
    /// 真机上来回抖甚至卡死，所以现在固定显示，交给系统大标题自己收起。
    func scrollAwaySafeAreaBar<Bar: View>(@ViewBuilder _ bar: @escaping () -> Bar) -> some View {
        safeAreaBar(edge: .top) {
            // 片子行是横向 ScrollView，竖向会吃满给它的高度，
            // 不钉住高度的话整条会撑到半屏、片子漂在屏幕中间、内容被挤到底部。
            bar()
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
