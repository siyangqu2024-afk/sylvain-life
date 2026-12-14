import SwiftUI
import UniformTypeIdentifiers

// MARK: - Today

struct NoteGroup: Identifiable {
    let id: String
    let title: String
    let notes: [Note]
}

func groupNotes(_ notes: [Note]) -> [NoteGroup] {
    var out: [NoteGroup] = []
    var cur: [Note] = []
    var key = ""
    for n in notes {
        let k = DateUtil.ymd(n.date)
        if k != key, !cur.isEmpty {
            out.append(NoteGroup(id: key, title: DateUtil.dayTitle(cur[0].date), notes: cur))
            cur = []
        }
        key = k
        cur.append(n)
    }
    if !cur.isEmpty { out.append(NoteGroup(id: key, title: DateUtil.dayTitle(cur[0].date), notes: cur)) }
    return out
}

struct NoteRow: View {
    let note: Note
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                if note.memory {
                    Text("值得记住")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6).padding(.vertical, 1)
                        .background(Theme.color(.family), in: RoundedRectangle(cornerRadius: 5))
                }
                Text(note.text).textSelection(.enabled)
            }
            Spacer(minLength: 8)
            Text(DateUtil.hm(note.date)).font(.footnote).foregroundStyle(.secondary).monospacedDigit()
        }
        .padding(.vertical, 2)
    }
}

struct WeekRows: View {
    @Binding var lines: [Area: String]
    var body: some View {
        ForEach(Area.allCases) { a in
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Circle().fill(Theme.color(a)).frame(width: 8, height: 8)
                Text(a.name).fontWeight(.semibold).frame(width: 36, alignment: .leading)
                TextField("留白", text: Binding(get: { lines[a] ?? "" }, set: { lines[a] = $0 }), axis: .vertical)
                    .labelsHidden()
            }
        }
    }
}

struct TodayView: View {
    @EnvironmentObject var store: LifeStore

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("今天最值得照顾的是什么？")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.85))
                    TextField("一件事就够", text: $store.doc.today, axis: .vertical)
                        .labelsHidden()
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(.white)
                        .textFieldStyle(.plain)
                    Text("点一下就能改，自动保存。")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.7))
                }
                .padding(.vertical, 10)
                .listRowBackground(Theme.hero)
                #if os(macOS)
                .padding(.horizontal, 10)
                .background(Theme.hero, in: RoundedRectangle(cornerRadius: 12))
                #endif
            } header: {
                Text(DateUtil.longDay(Date()))
            }

            Section {
                Button { store.showCapture = true } label: {
                    HStack {
                        Text("记点什么……").foregroundStyle(.secondary)
                        Spacer()
                        Image(systemName: "plus.circle.fill").font(.title2).foregroundStyle(Theme.tint)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            Section {
                WeekRows(lines: $store.doc.week)
            } header: {
                HStack { Text("本周"); Spacer(); Text(DateUtil.weekLabel(store.doc.weekStart)) }
            } footer: {
                Text("每项最多一件，可以留白。每天不需要三项都做。")
            }

            let groups = groupNotes(Array(store.doc.notes.prefix(120)))
            if groups.isEmpty {
                Section("随手记") {
                    Text("还没有记录。点 + 记下第一条。").foregroundStyle(.secondary)
                }
            }
            ForEach(groups) { g in
                Section {
                    ForEach(g.notes) { n in
                        NoteRow(note: n)
                            .swipeActions {
                                Button(role: .destructive) { store.delete(n) } label: { Label("删除", systemImage: "trash") }
                            }
                            .contextMenu {
                                Button { Pasteboard.copy(n.text); store.flash("已复制") } label: { Label("复制", systemImage: "doc.on.doc") }
                                Button(role: .destructive) { store.delete(n) } label: { Label("删除", systemImage: "trash") }
                            }
                    }
                } header: {
                    HStack { Text(g.title); Spacer(); Text("\(g.notes.count) 条") }
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("今天")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { store.showCapture = true } label: { Label("随手记", systemImage: "plus") }
            }
        }
    }
}

// MARK: - Capture

struct CaptureView: View {
    @EnvironmentObject var store: LifeStore
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var memory = false
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Picker("类型", selection: $memory) {
                    Text("想法").tag(false)
                    Text("今天值得记住的").tag(true)
                }
                .pickerStyle(.segmented)
                .labelsHidden()

                TextEditor(text: $text)
                    .focused($focused)
                    .font(.body)
                    .scrollContentBackground(.hidden)
                    .padding(10)
                    .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                    .frame(minHeight: 160)

                Text(memory ? "今天值得记住的是……" : "只记想留住的事。有明确时间的约定放进日历。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                #if os(iOS)
                Text("想说话就点键盘上的麦克风。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                #endif
                Spacer(minLength: 0)
            }
            .padding()
            .navigationTitle("随手记")
            .inlineTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("记下") {
                        store.addNote(text, memory: memory)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(text.trimmed.isEmpty)
                    .keyboardShortcut(.return, modifiers: .command)
                }
            }
            .onAppear { focused = true }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 340)
        #else
        .presentationDetents([.large])
        #endif
    }
}

// MARK: - Review

struct ReviewView: View {
    @EnvironmentObject var store: LifeStore
    @State private var happened = ""
    @State private var remember = ""
    @State private var change = ""
    @State private var next: [Area: String] = [:]
    @State private var filled = false

    var body: some View {
        let cut = Date().addingTimeInterval(-7 * 86400)
        let recent = store.doc.notes.filter { $0.date >= cut }
        Form {
            Section {
                if recent.isEmpty {
                    Text("这一周还没有记录。").foregroundStyle(.secondary)
                }
                ForEach(recent) { NoteRow(note: $0) }
            } header: {
                Text("这一周记下的")
            } footer: {
                Text("先看哪件事真的让生活变好了，再看哪件事一直没动。")
            }

            Section("这一周 · 10 分钟") {
                field("实际发生了", $happened)
                field("我想记住", $remember)
                field("下周只改", $change)
            }

            Section {
                WeekRows(lines: $next)
            } header: {
                HStack { Text("下周"); Spacer(); Text(DateUtil.weekLabel(DateUtil.nextStart(from: Date()))) }
            } footer: {
                Text("每项最多一件，可以留白。没有变化就沿用。太大就缩成五分钟，没意义就删掉。")
            }

            Section {
                Button {
                    store.saveReview(happened: happened, remember: remember, change: change, next: next)
                    happened = ""; remember = ""; change = ""
                    next = store.doc.week
                } label: {
                    Text("保存回顾，换到下周").fontWeight(.semibold).frame(maxWidth: .infinity)
                }
            }

            Section("留给未来的我") {
                if store.doc.reviews.isEmpty {
                    Text("第一次回顾保存后会出现在这里。").foregroundStyle(.secondary)
                }
                ForEach(store.doc.reviews.reversed()) { r in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(r.date).font(.headline)
                        line("实际发生了", r.happened)
                        line("我想记住", r.remember)
                        line("下周只改", r.change)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("周回顾")
        .onAppear {
            if !filled { next = store.doc.week; filled = true }
        }
    }

    func field(_ title: String, _ b: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.footnote).foregroundStyle(.secondary)
            TextField(title, text: b, axis: .vertical).labelsHidden().lineLimit(2...6)
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder func line(_ k: String, _ v: String) -> some View {
        if !v.isEmpty {
            (Text(k + "  ").foregroundStyle(.secondary) + Text(v)).font(.subheadline)
        }
    }
}

// MARK: - Text & handoff

struct TextTabView: View {
    @EnvironmentObject var store: LifeStore
    @State private var importing = false
    @State private var pickFolder = false

    var body: some View {
        Form {
            Section {
                Button { Pasteboard.copy(store.doc.handoff()); store.flash("交接内容已复制") } label: {
                    Label("复制交接内容给 AI", systemImage: "arrow.right.circle")
                }
                ShareLink(item: store.doc.render(), preview: SharePreview(LifeStore.fileName)) {
                    Label("分享全文", systemImage: "square.and.arrow.up")
                }
                Button { Pasteboard.copy(store.doc.render()); store.flash("全文已复制") } label: {
                    Label("复制全文", systemImage: "doc.on.doc")
                }
                Button { importing = true } label: {
                    Label("从 .txt 导入", systemImage: "square.and.arrow.down")
                }
            } footer: {
                Text("交接内容包含交接词、当前首页和最近 14 天的随手记，粘贴给任何 AI 都能接着用。导入只增加随手记和回顾，不会删除。")
            }

            Section {
                LabeledContent("文件夹", value: store.folderName)
                LabeledContent("文件", value: LifeStore.fileName)
                LabeledContent("状态", value: store.status.isEmpty ? "—" : store.status)
                Button("重新读取") { store.reload(); store.flash("已重新读取") }
                Button("更换文件夹") { pickFolder = true }
            } header: {
                Text("数据")
            } footer: {
                Text("所有记录就是这一份 UTF-8 纯文本。Mac 和 iPhone 选同一个 iCloud Drive 文件夹就会同步；任何编辑器都能打开它。")
            }

            Section("使用方法与原则") {
                Text(store.doc.middle.joined(separator: "\n\n"))
                    .font(.callout)
                    .textSelection(.enabled)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("文本与交接")
        .fileImporter(isPresented: $importing, allowedContentTypes: [.plainText, .text]) { result in
            guard case .success(let url) = result else { return }
            let ok = url.startAccessingSecurityScopedResource()
            defer { if ok { url.stopAccessingSecurityScopedResource() } }
            if let s = try? String(contentsOf: url, encoding: .utf8) { store.importText(s) } else { store.flash("读不了这个文件") }
        }
        .background(
            Color.clear.fileImporter(isPresented: $pickFolder, allowedContentTypes: [.folder]) { result in
                if case .success(let url) = result { store.setFolder(url) }
            }
        )
    }
}

// MARK: - Setup

struct SetupView: View {
    @EnvironmentObject var store: LifeStore
    @State private var pickFolder = false
    @State private var importing = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Image(systemName: "sun.horizon.fill")
                    .font(.system(size: 52))
                    .foregroundStyle(Theme.tint)
                Text("Sylvain Life").font(.largeTitle.bold())

                if store.folder == nil {
                    Text("你的所有记录就是一份纯文本 Sylvain-Life.txt。把它放在 iCloud Drive 的一个文件夹里，Mac 和 iPhone 选同一个文件夹，就会自动同步。")
                    Text("建议在 iCloud Drive 里新建一个叫「Sylvain Life」的文件夹，然后选它。")
                        .foregroundStyle(.secondary)
                    Button { pickFolder = true } label: {
                        Text("选择文件夹").fontWeight(.semibold).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                } else {
                    Text("「\(store.folderName)」里还没有 Sylvain-Life.txt。")
                    Text("如果另一台设备已经建好了，等 iCloud 同步一下再点「重新读取」。")
                        .foregroundStyle(.secondary)
                    VStack(spacing: 10) {
                        Button { store.create(seed: true) } label: {
                            Text("用第一周建议开始").fontWeight(.semibold).frame(maxWidth: .infinity).padding(.vertical, 6)
                        }
                        .buttonStyle(.borderedProminent)
                        Button { importing = true } label: {
                            Text("导入网页版下载的 .txt").frame(maxWidth: .infinity).padding(.vertical, 6)
                        }
                        .buttonStyle(.bordered)
                        Button { store.reload() } label: {
                            Text("重新读取").frame(maxWidth: .infinity).padding(.vertical, 6)
                        }
                        .buttonStyle(.bordered)
                        Button("换一个文件夹") { pickFolder = true }
                            .padding(.top, 4)
                    }
                    .controlSize(.large)
                }
            }
            .padding(28)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .fileImporter(isPresented: $pickFolder, allowedContentTypes: [.folder]) { result in
            if case .success(let url) = result { store.setFolder(url) }
        }
        .background(
            Color.clear.fileImporter(isPresented: $importing, allowedContentTypes: [.plainText, .text]) { result in
                guard case .success(let url) = result else { return }
                let ok = url.startAccessingSecurityScopedResource()
                defer { if ok { url.stopAccessingSecurityScopedResource() } }
                if let s = try? String(contentsOf: url, encoding: .utf8) { store.importText(s) } else { store.flash("读不了这个文件") }
            }
        )
    }
}
