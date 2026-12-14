# 八筒专注（iOS）

小猫主题的待办 + 番茄钟 App，SwiftUI 原生，iOS 17+，数据存在本机。

## 运行

1. 用 Xcode 16 或更新版本打开 `app/CatTodo.xcodeproj`
2. 选一个 iPhone 模拟器，点运行（⌘R）
3. 装到自己的 iPhone：在 Signing & Capabilities 里选你的 Team

## 结构

- `CatTodo/Models/`：待办和专注记录（`TodoStore`）、番茄钟（`PomodoroTimer`）
- `CatTodo/Views/`：番茄钟卡片、今天要做、今日专注
- `CatTodo/Palette.swift`：绘本森林配色
- `CatTodo/Theme/`：八筒形象 `BatongView(mood:size:)`

## 换八筒的图

往 `Assets.xcassets` 里加名为 `batong_idle`、`batong_play`、`batong_focus`、`batong_sleep`、`batong_happy` 的图片，`BatongView` 会优先用图片，没有就用矢量画的八筒。
