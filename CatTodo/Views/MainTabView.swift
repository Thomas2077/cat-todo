import SwiftUI
import SwiftData

struct MainTabView: View {
    @Environment(PomodoroStore.self) private var store

    var body: some View {
        ZStack(alignment: .top) {
            VStack(spacing: 0) {
                Group {
                    switch store.selectedTab {
                    case .today:
                        MyDayView()
                    case .focus:
                        PomodoroFocusView()
                    case .lists:
                        ListsOverviewView()
                    case .batong:
                        BatongProfileView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                customBottomTabBar
            }
            .background(BatongTheme.creamBackground.ignoresSafeArea())

            if let message = store.completionBannerMessage {
                completionToast(message: message)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(10)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: store.completionBannerMessage)
    }

    private var customBottomTabBar: some View {
        VStack(spacing: 0) {
            Divider()
                .overlay(BatongTheme.hairline)

            HStack(spacing: 0) {
                tabButton(
                    tab: .today,
                    title: L10n.tr("tab.today"),
                    systemIcon: "sun.max",
                    activeColor: BatongTheme.eyeBlue
                )
                tabButton(
                    tab: .focus,
                    title: L10n.tr("tab.focus"),
                    systemIcon: "timer",
                    activeColor: BatongTheme.blanketRed
                )
                tabButton(
                    tab: .lists,
                    title: L10n.tr("tab.lists"),
                    systemIcon: "list.bullet",
                    activeColor: BatongTheme.eyeBlue
                )
                catTabButton
            }
            .padding(.top, 8)
            .padding(.bottom, 6)
            .background(BatongTheme.cardWhite.ignoresSafeArea(edges: .bottom))
        }
    }

    private func tabButton(
        tab: AppTab,
        title: String,
        systemIcon: String,
        activeColor: Color
    ) -> some View {
        let isSelected = store.selectedTab == tab
        return Button {
            BatongFeedback.lightTap(enabled: store.hapticsEnabled)
            store.selectedTab = tab
        } label: {
            VStack(spacing: 4) {
                Image(systemName: systemIcon)
                    .font(.system(size: 20, weight: isSelected ? .semibold : .regular))
                    .frame(height: 24)
                Text(title)
                    .font(BatongTheme.font(size: 11, weight: isSelected ? .semibold : .regular))
            }
            .foregroundStyle(isSelected ? activeColor : BatongTheme.inkSecondary)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var catTabButton: some View {
        let isSelected = store.selectedTab == .batong
        return Button {
            BatongFeedback.lightTap(enabled: store.hapticsEnabled)
            store.selectedTab = .batong
        } label: {
            VStack(spacing: 4) {
                Image("batong_avatar")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 23, height: 23)
                    .clipShape(Circle())
                    .overlay(
                        Circle()
                            .stroke(isSelected ? BatongTheme.blanketRed : BatongTheme.warmSlot, lineWidth: isSelected ? 2 : 1)
                    )
                    .frame(height: 24)

                Text(L10n.tr("tab.batong"))
                    .font(BatongTheme.font(size: 11, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? BatongTheme.inkPrimary : BatongTheme.inkSecondary)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func completionToast(message: String) -> some View {
        HStack(spacing: 10) {
            Image("batong_avatar")
                .resizable()
                .scaledToFill()
                .frame(width: 30, height: 30)
                .clipShape(Circle())

            Text(message)
                .font(BatongTheme.font(size: 13, weight: .medium))
                .foregroundStyle(BatongTheme.inkPrimary)

            Spacer(minLength: 4)

            Button {
                store.completionBannerMessage = nil
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(BatongTheme.inkSecondary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            Capsule()
                .fill(BatongTheme.cardWhite)
                .shadow(color: .black.opacity(0.1), radius: 10, y: 4)
        )
        .padding(.horizontal, 20)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
                if store.completionBannerMessage == message {
                    store.completionBannerMessage = nil
                }
            }
        }
    }
}
