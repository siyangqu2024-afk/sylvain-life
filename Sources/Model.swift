import Foundation

// The whole app's data is one UTF-8 text file, Sylvain-Life.txt.
// LifeDoc parses that file and renders it back in the same format,
// so the file stays readable and editable by any editor or AI.

enum Area: String, CaseIterable, Identifiable, Hashable {
    case health, wealth, family, stop
    var id: String { rawValue }
    var name: String {
        switch self {
        case .health: return "健康"
        case .wealth: return "财富"
        case .family: return "亲情"
        case .stop: return "先停"
        }
    }
}

struct Note: Identifiable, Equatable {
    var id = UUID()
    var date: Date
    var text: String
    var memory: Bool
    var key: String { DateUtil.ymd(date) + " " + DateUtil.hm(date) + "|" + text }
}

struct Review: Identifiable, Equatable {
    var id: String { date }
    var date: String
    var happened: String
    var remember: String
    var change: String

    var line: String {
        func v(_ s: String) -> String { s.isEmpty ? "—" : s.replacingOccurrences(of: "\n", with: " ") }
        return "\(date)\u{3000}实际发生了 \(v(happened))\u{3000}我想记住 \(v(remember))\u{3000}下周只改 \(v(change))"
    }

    static func parse(_ l: String) -> Review? {
        guard let g = Rx.match("^(\\d{4}-\\d{2}-\\d{2})\u{3000}实际发生了\\s*(.*?)\u{3000}我想记住\\s*(.*?)\u{3000}下周只改\\s*(.*)$", l) else { return nil }
        func c(_ s: String) -> String { let t = s.trimmingCharacters(in: .whitespaces); return (t == "—" || t == "____") ? "" : t }
        return Review(date: g[1], happened: c(g[2]), remember: c(g[3]), change: c(g[4]))
    }
}

enum Rx {
    /// Returns [whole match, group1, group2, ...] or nil. Unmatched groups are "".
    static func match(_ pattern: String, _ s: String) -> [String]? {
        guard let re = try? NSRegularExpression(pattern: pattern),
              let m = re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) else { return nil }
        return (0..<m.numberOfRanges).map { i in
            let r = m.range(at: i)
            guard r.location != NSNotFound, let rr = Range(r, in: s) else { return "" }
            return String(s[rr])
        }
    }
}

enum DateUtil {
    static let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.firstWeekday = 2
        c.timeZone = .current
        return c
    }()
    static let weekdays = ["日", "一", "二", "三", "四", "五", "六"]

    static func ymd(_ d: Date) -> String {
        let c = cal.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }
    static func hm(_ d: Date) -> String {
        let c = cal.dateComponents([.hour, .minute], from: d)
        return String(format: "%02d:%02d", c.hour!, c.minute!)
    }
    static func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ mi: Int = 0) -> Date? {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: mi))
    }
    static func parseYmd(_ s: String) -> Date? {
        let p = s.split(separator: "-").compactMap { Int($0) }
        return p.count == 3 ? date(p[0], p[1], p[2]) : nil
    }
    static func addDays(_ d: Date, _ n: Int) -> Date { cal.date(byAdding: .day, value: n, to: d)! }
    static func monday(_ d: Date) -> Date {
        let start = cal.startOfDay(for: d)
        let wd = cal.component(.weekday, from: start) // 1 = Sunday
        return addDays(start, -((wd + 5) % 7))
    }
    /// Fri/Sat/Sun review → next week; earlier in the week → this week.
    static func nextStart(from d: Date) -> Date {
        let wd = cal.component(.weekday, from: d)
        let m = monday(d)
        return (wd == 1 || wd >= 6) ? addDays(m, 7) : m
    }
    static func weekLabel(_ start: Date) -> String {
        let a = cal.dateComponents([.month, .day], from: start)
        let b = cal.dateComponents([.month, .day], from: addDays(start, 6))
        return "\(a.month!) 月 \(a.day!) 日至 " + (a.month == b.month ? "" : "\(b.month!) 月 ") + "\(b.day!) 日"
    }
    static func longDay(_ d: Date) -> String {
        let c = cal.dateComponents([.month, .day, .weekday], from: d)
        return "\(c.month!) 月 \(c.day!) 日 · 星期\(weekdays[c.weekday! - 1])"
    }
    static func dayTitle(_ d: Date) -> String {
        if cal.isDateInToday(d) { return "今天" }
        if cal.isDateInYesterday(d) { return "昨天" }
        let c = cal.dateComponents([.month, .day, .weekday], from: d)
        return "\(c.month!) 月 \(c.day!) 日 · 周\(weekdays[c.weekday! - 1])"
    }
    static func minute(_ d: Date) -> Date {
        cal.date(from: cal.dateComponents([.year, .month, .day, .hour, .minute], from: d)) ?? d
    }
}

enum Defaults {
    static let handoff = "我叫 Sylvain。用中文，优先照顾健康、财富与亲情。先读我提供的最新首页，缺资料就说明。随口说的想法只作备忘，想倾诉时先听。说「回主线」只给一个十五分钟内能开始的动作和今天可放下的事。说「周复盘」先问一个关键问题，据事实拟下周三行和一件暂停的事。说「帮我选」说明取舍、最强反对理由和可撤回的小试验。说「交接」输出日期、事实、待确认、下一步、复查日。只在我要求写回时更新指定文档，保留历史并核验。无法访问就给我一行可粘贴文字。不要代我发信、转账或分享资料。"

    static let middle: [String] = [
        "使用方法",
        "02    /    跟着生活走",
        "早上第一次坐下来，扫一眼本周三行，选今天能做的一步，覆盖「今天」。遇到健康、安全或家人急事，先处理急事。每天不需要三项都做。",
        "路上有念头，用手机听写到箭头下。比如「周五下班总没力气，想把训练换到周六」「妈妈说阳台的花开了，下次问她要张照片」。有明确时间的约定放进日历，其他想法不默认变成任务。",
        "睡前如果还有心力，留一句「今天值得记住的是……」。很累就跳过。断了三个月也从今天开始，旧待办只有仍然重要的才留下。",
        "每周找一个安静的十分钟。先看哪件事真的让生活变好了，再看哪件事一直没动。太累就换时间，太大就缩成五分钟，没意义就删掉。下周每项最多留一件，可以留白。给喜欢的人和无目的的快乐留时间。",
        "每月发薪后，对一次原有财务表，看看承诺的支出和可用现金。再问自己「上个月最好的半天，我能不能再过一次？」给它留出具体时间。",
        "每季挑一次真实取舍，看看我嘴上重视的和日历里保护的是否一致。每年或搬家、换工作、家庭有变化时，重看健康、钱、亲情的定义，更新紧急联系人和重要资料位置。删掉用不上的规则。",
        "03    /    做选择，也认识自己",
        "遇到冲突，先看有没有不可逆的损失、明确期限或已经对人的承诺。再问「谁承担代价？我问过对方想要什么吗？能先小试一次吗？」给决定留一个复查日。",
        "例　临时面试撞上和家人的约定。先问面试能否换时段，再和家人商量，需要改约就当场定好新时间。回头看我有没有兑现。",
        "实践与阅读　每月选一个自己可能想错的问题。写下原判断，找一篇反方文章或一本书的一章，做一次小试验。只留下改变判断的证据。喜欢的小说、建筑和音乐不用写心得。",
        "04    /    换设备、换助手、换阶段",
        "把这份文本放进自己常用、可同步的私人笔记，置顶。只改那一份。财务明细沿用 Sylvain-Global，其他助手沿用 Sylvain-AI 的交接方式。这里不存密码、证件、病历、账户明细或他人私密谈话。",
        "换手机或电脑，登录同一账户，搜索「今天与这一周」，核对最新一行。换平台前把最新版导出为 UTF-8 纯文本，在新平台试读，确认后指定唯一编辑版。每季度另留一份带日期的加密离线副本，试开一次。初始备份不会自动更新。",
        "给任意 AI 的交接词",
        handoff,
        "05    /    留给未来的我",
        "日期 ____\u{3000}这一周真实发生了 ____\u{3000}值得留住 ____\u{3000}下次想试 ____",
    ]
}

struct LifeDoc: Equatable {
    var today = ""
    var weekStart: Date = DateUtil.monday(Date())
    var week: [Area: String] = [:]
    var notes: [Note] = []        // newest first
    var reviews: [Review] = []    // oldest first, as in the file
    var middle: [String] = Defaults.middle
    var extra: [String] = []

    static func seed() -> LifeDoc {
        var d = LifeDoc()
        d.today = "给妈妈发条语音，问她这周哪天方便聊聊。发完就好。"
        d.week = [
            .health: "选一个通勤特别累的晚上，回家吃饭休息，留空整晚。",
            .wealth: "周五用 15 分钟核对最近一笔工资到账和接下来一笔大额支出。数字留在财务表。",
            .family: "找彼此都方便的 10 分钟，听妈妈说最近最开心的一件事。记住下次想接着聊的话。",
            .stop: "这周不再加新工具。想做的事先记下来，周末再决定。",
        ]
        return d
    }

    static func parse(_ text: String, now: Date = Date()) -> LifeDoc {
        var d = LifeDoc()
        d.middle = []
        var stage = 0 // 0 header, 1 guide, 2 tail
        let year = DateUtil.cal.component(.year, from: now)
        var undated = 0

        for raw in text.components(separatedBy: .newlines) {
            let l = raw.trimmingCharacters(in: .whitespaces)
            if stage == 0 && l == "使用方法" { stage = 1 }

            if stage > 0 {
                if let r = Review.parse(l) { d.reviews.append(r); continue }
                if stage == 1 {
                    d.middle.append(raw)
                    if l.hasPrefix("日期 ____") { stage = 2 }
                } else if !l.isEmpty {
                    d.extra.append(raw)
                }
                continue
            }

            if l.hasPrefix("→") {
                var s = String(l.dropFirst()).trimmingCharacters(in: .whitespaces)
                if s.isEmpty { continue }
                var date: Date?
                if let g = Rx.match("^(\\d{4})-(\\d{2})-(\\d{2})\\s+(\\d{1,2}):(\\d{2})\\s+", s) {
                    date = DateUtil.date(Int(g[1])!, Int(g[2])!, Int(g[3])!, Int(g[4])!, Int(g[5])!)
                    s = String(s.dropFirst(g[0].count))
                } else if let g = Rx.match("^(\\d{1,2})[-/.](\\d{1,2})\\s+(?:(\\d{1,2}):(\\d{2})\\s+)?", s) {
                    date = DateUtil.date(year, Int(g[1])!, Int(g[2])!, Int(g[3]) ?? 12, Int(g[4]) ?? 0)
                    s = String(s.dropFirst(g[0].count))
                }
                var memory = false
                if s.hasPrefix("今天值得记住的是") {
                    memory = true
                    s = String(s.dropFirst("今天值得记住的是".count))
                    if s.hasPrefix("：") || s.hasPrefix(":") { s = String(s.dropFirst()) }
                }
                if s.isEmpty { continue }
                undated += date == nil ? 1 : 0
                d.notes.append(Note(date: date ?? DateUtil.minute(now).addingTimeInterval(Double(-undated * 60)), text: s, memory: memory))
            } else if l.hasPrefix("今天"), let i = l.firstIndex(of: "｜") {
                d.today = String(l[l.index(after: i)...]).trimmingCharacters(in: .whitespaces)
            } else if l.hasPrefix("本周"), l.contains("｜"),
                      let g = Rx.match("(\\d{1,2})\\s*月\\s*(\\d{1,2})\\s*日", l),
                      var start = DateUtil.date(year, Int(g[1])!, Int(g[2])!) {
                if start.timeIntervalSince(now) > 180 * 86400 { start = DateUtil.cal.date(byAdding: .year, value: -1, to: start)! }
                if now.timeIntervalSince(start) > 185 * 86400 { start = DateUtil.cal.date(byAdding: .year, value: 1, to: start)! }
                d.weekStart = DateUtil.monday(start)
            } else if let a = Area.allCases.first(where: { l.hasPrefix($0.name) }) {
                let rest = l.dropFirst(a.name.count)
                if let c = rest.first, c == " " || c == "\u{3000}" || c == "\t" {
                    d.week[a] = rest.trimmingCharacters(in: .whitespaces)
                } else if rest.isEmpty {
                    d.week[a] = ""
                }
            }
        }
        if d.middle.isEmpty { d.middle = Defaults.middle }
        d.notes.sort { $0.date > $1.date }
        d.reviews.sort { $0.date < $1.date }
        return d
    }

    func render() -> String {
        var L = ["今天与这一周", "SYLVAIN    /    01     日常只改这一屏", "今天最值得照顾的是什么？",
                 "今天  ｜ " + today.replacingOccurrences(of: "\n", with: " "),
                 "随手记  ｜ 在这里语音输入，新的一行放最上面。只记想留住的事。"]
        if notes.isEmpty { L.append("→ ") }
        for n in notes {
            L.append("→ \(DateUtil.ymd(n.date)) \(DateUtil.hm(n.date)) " + (n.memory ? "今天值得记住的是：" : "") + n.text.replacingOccurrences(of: "\n", with: " "))
        }
        L.append("本周  ｜ " + DateUtil.weekLabel(weekStart))
        for a in Area.allCases { L.append(a.name + "\u{3000}" + (week[a] ?? "").replacingOccurrences(of: "\n", with: " ")) }
        L.append("周回顾  ｜ \(DateUtil.ymd(DateUtil.addDays(weekStart, 6))) · 10 分钟")
        L.append("实际发生了 ____\u{3000}我想记住 ____\u{3000}下周只改 ____")
        L.append("把这一行加日期移到末尾，改写上面三行。没有变化就沿用。")
        L += middle
        L += reviews.map(\.line)
        L += extra
        return L.joined(separator: "\n") + "\n"
    }

    var handoffPrompt: String {
        if let i = middle.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "给任意 AI 的交接词" }), i + 1 < middle.count {
            let t = middle[i + 1].trimmingCharacters(in: .whitespaces)
            if !t.isEmpty { return t }
        }
        return Defaults.handoff
    }

    func handoff(now: Date = Date()) -> String {
        let cut = now.addingTimeInterval(-14 * 86400)
        var L = [handoffPrompt, "", "—— 最新首页（\(DateUtil.ymd(now))）——", "今天｜" + (today.isEmpty ? "（空）" : today),
                 "本周｜" + DateUtil.weekLabel(weekStart)]
        L += Area.allCases.map { a in a.name + "\u{3000}" + ((week[a] ?? "").isEmpty ? "（留白）" : week[a]!) }
        L += ["", "—— 最近 14 天随手记 ——"]
        L += notes.filter { $0.date >= cut }.map { "\(DateUtil.ymd($0.date)) \(DateUtil.hm($0.date))\u{3000}" + ($0.memory ? "[值得记住] " : "") + $0.text }
        if let r = reviews.last {
            L += ["", "—— 上次周回顾 \(r.date) ——", "实际发生了 " + (r.happened.isEmpty ? "—" : r.happened),
                  "我想记住 " + (r.remember.isEmpty ? "—" : r.remember), "下周只改 " + (r.change.isEmpty ? "—" : r.change)]
        }
        return L.joined(separator: "\n")
    }

    /// Combine what is on disk with local edits: notes and reviews are unioned,
    /// today and the week lines come from `local`, the guide from disk.
    static func merge(disk: LifeDoc, local: LifeDoc, deleted: Set<String>) -> LifeDoc {
        var m = disk
        m.today = local.today
        m.weekStart = local.weekStart
        m.week = local.week
        var seen = Set<String>()
        m.notes = (local.notes + disk.notes).filter { !deleted.contains($0.key) && seen.insert($0.key).inserted }
        m.notes.sort { $0.date > $1.date }
        var byDate: [String: Review] = [:]
        for r in disk.reviews { byDate[r.date] = r }
        for r in local.reviews { byDate[r.date] = r }
        m.reviews = byDate.values.sorted { $0.date < $1.date }
        return m
    }
}
