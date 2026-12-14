import Foundation
import SwiftUI
#if os(iOS)
import UIKit
#else
import AppKit
#endif

/// Keeps LifeDoc in step with Sylvain-Life.txt inside a folder the person picks
/// (normally in iCloud Drive, so the Mac and the iPhone share it).
@MainActor
final class LifeStore: ObservableObject {
    static let fileName = "Sylvain-Life.txt"
    private static let bookmarkKey = "folderBookmark"

    @Published var doc = LifeDoc() {
        didSet { if !applying && doc != oldValue { dirty = true; scheduleSave() } }
    }
    @Published private(set) var folder: URL?
    @Published private(set) var fileExists = false
    @Published private(set) var loaded = false
    @Published var status = ""
    @Published var toast: String?
    @Published var showCapture = false

    private var applying = false
    private var dirty = false
    private var lastMod: Date?
    private var deleted = Set<String>()
    private var saveTask: Task<Void, Never>?
    private var pollTask: Task<Void, Never>?
    private var toastTask: Task<Void, Never>?

    var fileURL: URL? { folder?.appendingPathComponent(Self.fileName) }
    var folderName: String {
        guard let f = folder else { return "未选择" }
        let p = f.path
        if let r = p.range(of: "com~apple~CloudDocs") { return "iCloud Drive" + p[r.upperBound...] }
        return f.lastPathComponent
    }

    init() {
        restoreFolder()
        reload()
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 15_000_000_000)
                self?.checkDisk()
            }
        }
    }

    // MARK: folder access

    private func restoreFolder() {
        guard let data = UserDefaults.standard.data(forKey: Self.bookmarkKey) else { return }
        var stale = false
        guard let url = try? URL(resolvingBookmarkData: data, options: [], relativeTo: nil, bookmarkDataIsStale: &stale) else { return }
        _ = url.startAccessingSecurityScopedResource()
        folder = url
        if stale { saveBookmark(url) }
    }

    private func saveBookmark(_ url: URL) {
        #if os(iOS)
        let opts: URL.BookmarkCreationOptions = .minimalBookmark
        #else
        let opts: URL.BookmarkCreationOptions = []
        #endif
        if let data = try? url.bookmarkData(options: opts, includingResourceValuesForKeys: nil, relativeTo: nil) {
            UserDefaults.standard.set(data, forKey: Self.bookmarkKey)
        }
    }

    func setFolder(_ url: URL) {
        folder?.stopAccessingSecurityScopedResource()
        _ = url.startAccessingSecurityScopedResource()
        saveBookmark(url)
        folder = url
        dirty = false
        deleted = []
        lastMod = nil
        reload()
    }

    // MARK: file IO

    private func placeholderExists() -> Bool {
        guard let f = folder else { return false }
        return FileManager.default.fileExists(atPath: f.appendingPathComponent("." + Self.fileName + ".icloud").path)
    }

    private func modDate() -> Date? {
        guard let u = fileURL else { return nil }
        return (try? u.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
    }

    private func readDisk() throws -> String? {
        guard let u = fileURL else { return nil }
        let fm = FileManager.default
        guard fm.fileExists(atPath: u.path) || placeholderExists() else { return nil }
        try? fm.startDownloadingUbiquitousItem(at: u)
        var coordErr: NSError?
        var result: Result<String, Error> = .failure(CocoaError(.fileReadUnknown))
        NSFileCoordinator().coordinate(readingItemAt: u, options: [], error: &coordErr) { url in
            result = Result { try String(contentsOf: url, encoding: .utf8) }
        }
        if let e = coordErr { throw e }
        return try result.get()
    }

    private func writeDisk(_ text: String) throws {
        guard let u = fileURL else { return }
        var coordErr: NSError?
        var writeErr: Error?
        NSFileCoordinator().coordinate(writingItemAt: u, options: .forReplacing, error: &coordErr) { url in
            do { try text.write(to: url, atomically: true, encoding: .utf8) } catch { writeErr = error }
        }
        if let e = coordErr ?? writeErr { throw e }
        lastMod = modDate()
    }

    private func apply(_ d: LifeDoc) {
        applying = true
        doc = d
        applying = false
    }

    func reload() {
        guard folder != nil else { loaded = true; return }
        do {
            guard let text = try readDisk() else {
                fileExists = false
                loaded = true
                return
            }
            fileExists = true
            let disk = LifeDoc.parse(text)
            apply(dirty ? LifeDoc.merge(disk: disk, local: doc, deleted: deleted) : disk)
            lastMod = modDate()
            status = "已读取 " + DateUtil.hm(Date())
        } catch {
            status = "读取失败：" + error.localizedDescription
        }
        loaded = true
    }

    private func checkDisk() {
        guard fileExists, !dirty, let m = modDate(), m != lastMod else { return }
        reload()
    }

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 800_000_000)
            guard !Task.isCancelled else { return }
            self?.save()
        }
    }

    func flush() {
        if dirty { saveTask?.cancel(); save() }
    }

    func save() {
        guard fileExists, dirty else { return }
        do {
            // Someone else (the other device) changed the file: fold their changes in first.
            if let m = modDate(), let last = lastMod, m > last, let text = try readDisk() {
                apply(LifeDoc.merge(disk: LifeDoc.parse(text), local: doc, deleted: deleted))
            }
            try writeDisk(doc.render())
            dirty = false
            status = "已保存 " + DateUtil.hm(Date())
        } catch {
            status = "保存失败：" + error.localizedDescription
            flash("保存失败，稍后会再试")
        }
    }

    func create(seed: Bool) {
        let d = seed ? LifeDoc.seed() : LifeDoc()
        do {
            try writeDisk(d.render())
            fileExists = true
            dirty = false
            apply(d)
            flash("开始了")
        } catch {
            flash("没能创建文件：" + error.localizedDescription)
        }
    }

    func importText(_ text: String) {
        let incoming = LifeDoc.parse(text)
        var d = fileExists ? LifeDoc.merge(disk: doc, local: incoming, deleted: []) : incoming
        if !fileExists { d.middle = incoming.middle }
        do {
            try writeDisk(d.render())
            fileExists = true
            dirty = false
            apply(d)
            flash("导入完成：\(incoming.notes.count) 条随手记，\(incoming.reviews.count) 次回顾")
        } catch {
            flash("导入失败：" + error.localizedDescription)
        }
    }

    // MARK: edits

    func addNote(_ text: String, memory: Bool) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        doc.notes.insert(Note(date: DateUtil.minute(Date()), text: t, memory: memory), at: 0)
        flash(memory ? "留住了" : "记下了")
    }

    func delete(_ n: Note) {
        deleted.insert(n.key)
        doc.notes.removeAll { $0.id == n.id }
    }

    func saveReview(happened: String, remember: String, change: String, next: [Area: String]) {
        let now = Date()
        let r = Review(date: DateUtil.ymd(now), happened: happened.trimmed, remember: remember.trimmed, change: change.trimmed)
        var d = doc
        d.reviews.removeAll { $0.date == r.date }
        d.reviews.append(r)
        d.weekStart = DateUtil.nextStart(from: now)
        d.week = next.mapValues(\.trimmed)
        doc = d
        flash("回顾已保存，下周已更新")
    }

    func flash(_ s: String) {
        toast = s
        toastTask?.cancel()
        toastTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard !Task.isCancelled else { return }
            self?.toast = nil
        }
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

enum Pasteboard {
    static func copy(_ s: String) {
        #if os(iOS)
        UIPasteboard.general.string = s
        #else
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(s, forType: .string)
        #endif
    }
}
