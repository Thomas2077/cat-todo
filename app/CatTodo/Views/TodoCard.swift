import SwiftUI

struct TodoCard: View {
    @Environment(TodoStore.self) private var store
    @State private var draft = ""
    @FocusState private var inputFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("🐾 今天要做")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(Palette.ink)

            HStack(spacing: 10) {
                TextField("添加一件事...", text: $draft)
                    .focused($inputFocused)
                    .submitLabel(.done)
                    .onSubmit(add)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Palette.field)
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Palette.fieldBorder, lineWidth: 1.5))
                    )
                Button("添加", action: add)
                    .buttonStyle(PillButtonStyle(primary: true))
            }

            if store.todos.isEmpty {
                Text("还没有待办，八筒先去睡一觉～")
                    .font(.subheadline)
                    .foregroundStyle(Palette.mutedInk)
                    .padding(.vertical, 8)
            }

            VStack(spacing: 4) {
                ForEach(store.todos) { item in
                    TodoRow(item: item, isCurrent: item.id == store.currentTodoID)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: store.todos)
        }
        .card()
    }

    private func add() {
        store.add(draft)
        draft = ""
    }
}

private struct TodoRow: View {
    @Environment(TodoStore.self) private var store
    let item: TodoItem
    let isCurrent: Bool

    var body: some View {
        HStack(spacing: 12) {
            Button {
                store.toggle(item.id)
            } label: {
                ZStack {
                    if item.isDone {
                        Circle().fill(Palette.doneCheck)
                        Image(systemName: "pawprint.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(.white)
                    } else {
                        Circle().stroke(Palette.fieldBorder, lineWidth: 2)
                    }
                }
                .frame(width: 26, height: 26)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(item.isDone ? "标为未完成" : "标为完成")

            Text(item.title)
                .font(.body)
                .strikethrough(item.isDone)
                .foregroundStyle(item.isDone ? Palette.mutedInk : Palette.ink)
                .frame(maxWidth: .infinity, alignment: .leading)

            if item.fish > 0 {
                Text("🐟×\(item.fish)")
                    .font(.footnote)
                    .foregroundStyle(Palette.subInk)
            }

            Button {
                store.delete(item.id)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.subInk)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("删除")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isCurrent ? Palette.accentSoft : .clear)
        )
        .contentShape(Rectangle())
        .onTapGesture { store.select(item.id) }
    }
}
