import SwiftUI
import Combine
import UIKit

// 《暖橙小岛》作者：赵鹏飞（暖橙色的飞）
// 休闲合成小游戏：登录 / 自动存档 / 每日签到 / 任务 / 活动转盘 / 商店

struct SaveData: Codable {
    var coins: Int = 200
    var gems: Int = 10
    var energy: Int = 30
    var xp: Int = 0
    var board: [Int] = Array(repeating: 0, count: 16)
    var merges: Int = 0
    var spawns: Int = 0
    var bestLevel: Int = 0
    var signDay: Int = 0
    var lastSign: String = ""
    var claimedQuests: [Int] = []
    var lastSeen: Double = 0
    var wheelLeft: Int = 1
    var lastWheelDay: String = ""
}

final class GameStore: ObservableObject {
    @Published var user: String = ""
    @Published var data = SaveData()
    @Published var selected: Int? = nil
    @Published var toast: String = ""
    @Published var doubleUntil: Double = 0

    let fruits = ["", "🍋", "🍊", "🍎", "🍐", "🍇", "🍉", "🍍", "👑"]
    let names = ["", "柠檬", "暖橙", "苹果", "雪梨", "葡萄", "西瓜", "菠萝", "橙王冠"]

    init() {
        user = UserDefaults.standard.string(forKey: "oi_user") ?? ""
        load()
        offlineReward()
    }

    var level: Int { data.xp / 100 + 1 }
    var xpInLevel: Int { data.xp % 100 }
    var isDouble: Bool { Date().timeIntervalSince1970 < doubleUntil }

    func today() -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    func load() {
        if let d = UserDefaults.standard.data(forKey: "oi_save_\(user)"),
           let s = try? JSONDecoder().decode(SaveData.self, from: d) { data = s }
        if data.board.count != 16 { data.board = Array(repeating: 0, count: 16) }
        if data.lastWheelDay != today() { data.wheelLeft = 1; data.lastWheelDay = today() }
    }

    func save() {
        data.lastSeen = Date().timeIntervalSince1970
        if let d = try? JSONEncoder().encode(data) {
            UserDefaults.standard.set(d, forKey: "oi_save_\(user)")
        }
    }

    func offlineReward() {
        guard data.lastSeen > 0 else { return }
        let mins = Int((Date().timeIntervalSince1970 - data.lastSeen) / 60)
        if mins >= 10 {
            let gain = min(mins * 2, 500)
            data.coins += gain
            toast = "离线收益 +\(gain) 金币 🍊"
            save()
        }
    }

    func login(name: String, password: String, register: Bool) -> String {
        let key = "oi_pw_\(name)"
        if register {
            if UserDefaults.standard.string(forKey: key) != nil { return "这个账号已存在，直接登录吧" }
            UserDefaults.standard.set(password, forKey: key)
        } else {
            guard UserDefaults.standard.string(forKey: key) == password else { return "账号或密码不对" }
        }
        user = name
        UserDefaults.standard.set(name, forKey: "oi_user")
        data = SaveData(); load(); offlineReward(); save()
        return ""
    }

    func logout() {
        save(); user = ""
        UserDefaults.standard.removeObject(forKey: "oi_user")
    }

    func spawn() {
        guard data.energy > 0 else { toast = "体力不足，去商店补充吧"; return }
        let empty = data.board.indices.filter { data.board[$0] == 0 }
        guard let i = empty.randomElement() else { toast = "棋盘满啦，先合成几个"; return }
        data.energy -= 1
        data.spawns += 1
        data.board[i] = Int.random(in: 1...10) <= 8 ? 1 : 2
        haptic(); save()
    }

    func tap(_ i: Int) {
        if let s = selected {
            if s == i { selected = nil; return }
            if data.board[i] == 0 {
                data.board[i] = data.board[s]; data.board[s] = 0; selected = nil; save(); return
            }
            if data.board[i] == data.board[s] && data.board[i] < 8 {
                data.board[i] += 1; data.board[s] = 0; selected = nil
                data.merges += 1
                data.bestLevel = max(data.bestLevel, data.board[i])
                var gain = data.board[i] * data.board[i] * 5
                if isDouble { gain *= 2 }
                data.coins += gain
                data.xp += data.board[i] * 4
                if data.board[i] >= 6 { data.gems += 1 }
                toast = "合成\(names[data.board[i]])！+\(gain) 金币"
                haptic(); save(); return
            }
            selected = i; return
        }
        if data.board[i] > 0 { selected = i }
    }

    func signIn() {
        guard data.lastSign != today() else { toast = "今天已签到啦"; return }
        data.lastSign = today()
        data.signDay = data.signDay % 7 + 1
        let rewards = [50, 80, 5, 120, 10, 200, 20]
        let r = rewards[data.signDay - 1]
        if data.signDay == 3 || data.signDay == 5 || data.signDay == 7 {
            data.gems += r; toast = "签到第\(data.signDay)天 +\(r) 钻石💎"
        } else {
            data.coins += r; toast = "签到第\(data.signDay)天 +\(r) 金币"
        }
        save()
    }

    func spinWheel() -> String {
        guard data.wheelLeft > 0 else { return "今日次数用完啦，明天再来" }
        data.wheelLeft -= 1
        let prizes = ["金币+100", "体力+10", "钻石+3", "金币+300", "双倍收益10分钟", "钻石+8"]
        let p = prizes.randomElement() ?? prizes[0]
        switch p {
        case "金币+100": data.coins += 100
        case "金币+300": data.coins += 300
        case "体力+10": data.energy += 10
        case "钻石+3": data.gems += 3
        case "钻石+8": data.gems += 8
        default: doubleUntil = Date().timeIntervalSince1970 + 600
        }
        save(); return "🎉 \(p)"
    }

    func haptic() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

struct ContentView: View {
    @StateObject var store = GameStore()
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color.orange.opacity(0.85), Color.pink.opacity(0.65), Color.purple.opacity(0.7)],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            if store.user.isEmpty {
                LoginView(store: store)
            } else {
                GameView(store: store)
            }
        }
    }
}

struct LoginView: View {
    @ObservedObject var store: GameStore
    @State var name = ""
    @State var password = ""
    @State var error = ""
    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Text("🍊").font(.system(size: 84))
            Text("暖橙小岛").font(.system(size: 40, weight: .bold)).foregroundColor(.white)
            Text("合成水果 · 经营你的小岛").foregroundColor(.white.opacity(0.9))
            VStack(spacing: 12) {
                TextField("账号", text: $name)
                    .padding().background(Color.white.opacity(0.92)).cornerRadius(14)
                    .autocapitalization(.none)
                SecureField("密码", text: $password)
                    .padding().background(Color.white.opacity(0.92)).cornerRadius(14)
                if !error.isEmpty { Text(error).foregroundColor(.yellow).font(.footnote) }
                Button("登录") { check(register: false) }
                    .frame(maxWidth: .infinity).padding()
                    .background(Color.white).foregroundColor(.orange)
                    .font(.headline).cornerRadius(14)
                Button("注册新账号") { check(register: true) }
                    .frame(maxWidth: .infinity).padding()
                    .background(Color.white.opacity(0.25)).foregroundColor(.white)
                    .font(.headline).cornerRadius(14)
                Button("游客一键进入") { error = store.login(name: "游客", password: "guest", register: false)
                    if !error.isEmpty { error = store.login(name: "游客", password: "guest", register: true) } }
                    .foregroundColor(.white.opacity(0.9))
            }
            .padding(.horizontal, 32)
            Spacer()
            Text("作者：赵鹏飞（暖橙色的飞）")
                .foregroundColor(.white.opacity(0.85)).font(.footnote)
            Text("账号与存档只保存在本机，自动存档")
                .foregroundColor(.white.opacity(0.6)).font(.caption2)
                .padding(.bottom, 24)
        }
    }
    func check(register: Bool) {
        guard !name.isEmpty, password.count >= 4 else { error = "账号不能为空，密码至少4位"; return }
        error = store.login(name: name, password: password, register: register)
    }
}

struct GameView: View {
    @ObservedObject var store: GameStore
    @State var tab = 0
    var body: some View {
        VStack(spacing: 0) {
            HeaderView(store: store)
            if tab == 0 { BoardView(store: store) }
            else if tab == 1 { ActivityView(store: store) }
            else { ProfileView(store: store) }
            Spacer()
            HStack {
                tabButton(0, "🍊", "小岛")
                tabButton(1, "🎁", "活动")
                tabButton(2, "👤", "我的")
            }
            .padding(.vertical, 10)
            .background(Color.white.opacity(0.18))
        }
        .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { _ in
            if store.data.energy < 30 { store.data.energy += 1; store.save() }
        }
    }
    func tabButton(_ i: Int, _ icon: String, _ title: String) -> some View {
        Button { tab = i } label: {
            VStack(spacing: 2) {
                Text(icon).font(.title3)
                Text(title).font(.caption)
            }
            .foregroundColor(tab == i ? .white : .white.opacity(0.55))
            .frame(maxWidth: .infinity)
        }
    }
}

struct HeaderView: View {
    @ObservedObject var store: GameStore
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("🍊 暖橙小岛").font(.title3.bold()).foregroundColor(.white)
                    Text("\(store.user) · Lv.\(store.level)").font(.caption).foregroundColor(.white.opacity(0.85))
                }
                Spacer()
                if store.isDouble {
                    Text("双倍中").font(.caption.bold()).padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Color.yellow).foregroundColor(.orange).cornerRadius(10)
                }
            }
            ProgressView(value: Double(store.xpInLevel), total: 100).tint(.yellow)
            HStack(spacing: 10) {
                pill("🪙 \(store.data.coins)")
                pill("💎 \(store.data.gems)")
                pill("⚡️ \(store.data.energy)/30")
            }
            if !store.toast.isEmpty {
                Text(store.toast).font(.footnote.bold()).foregroundColor(.yellow)
            }
        }
        .padding()
    }
    func pill(_ t: String) -> some View {
        Text(t).font(.subheadline.bold()).foregroundColor(.white)
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(Color.black.opacity(0.22)).cornerRadius(16)
    }
}

struct BoardView: View {
    @ObservedObject var store: GameStore
    let cols = Array(repeating: GridItem(.flexible(), spacing: 10), count: 4)
    var body: some View {
        VStack(spacing: 16) {
            Text("点选一个水果，再点相同水果合成升级\n点空格可以移动它")
                .multilineTextAlignment(.center).font(.footnote)
                .foregroundColor(.white.opacity(0.9))
            LazyVGrid(columns: cols, spacing: 10) {
                ForEach(0..<16, id: \.self) { i in cell(i) }
            }
            .padding(14)
            .background(Color.white.opacity(0.2)).cornerRadius(22)
            .padding(.horizontal)
            Button { store.spawn() } label: {
                Text("🌱 种一个水果（⚡️-1）").font(.headline)
                    .frame(maxWidth: .infinity).padding()
                    .background(Color.white).foregroundColor(.orange).cornerRadius(16)
            }
            .padding(.horizontal)
            HStack(spacing: 6) {
                ForEach(1..<9, id: \.self) { lv in
                    Text(store.fruits[lv]).font(.title3)
                        .opacity(store.data.bestLevel >= lv ? 1 : 0.35)
                }
            }
            Text("图鉴：合成到西瓜、菠萝有钻石奖励，终极目标橙王冠 👑")
                .font(.caption).foregroundColor(.white.opacity(0.8))
        }
    }
    func cell(_ i: Int) -> some View {
        let lv = store.data.board[i]
        return Button { store.tap(i) } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(store.selected == i ? Color.yellow.opacity(0.85) : Color.white.opacity(0.35))
                    .frame(height: 74)
                if lv > 0 {
                    VStack(spacing: 0) {
                        Text(store.fruits[lv]).font(.system(size: 36))
                        Text(store.names[lv]).font(.caption2).foregroundColor(.white)
                    }
                }
            }
        }
    }
}

struct ActivityView: View {
    @ObservedObject var store: GameStore
    @State var wheelResult = ""
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                card("📅 每日签到", "已签 \(store.data.signDay) 天 · 7天循环，钻石日别错过", "签到") {
                    store.signIn()
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("🎡 幸运转盘").font(.headline).foregroundColor(.white)
                    Text("今日剩余 \(store.data.wheelLeft) 次 · 金币/体力/钻石/双倍收益")
                        .font(.footnote).foregroundColor(.white.opacity(0.85))
                    if !wheelResult.isEmpty { Text(wheelResult).foregroundColor(.yellow).bold() }
                    Button("转一次") { wheelResult = store.spinWheel() }
                        .padding(.horizontal, 20).padding(.vertical, 8)
                        .background(Color.white).foregroundColor(.orange).cornerRadius(12)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding().background(Color.white.opacity(0.2)).cornerRadius(18)

                Text("🏆 成就任务").font(.headline).foregroundColor(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                quest(1, "初露锋芒：合成 10 次", store.data.merges, 10, 100)
                quest(2, "勤劳岛主：种下 50 个水果", store.data.spawns, 50, 200)
                quest(3, "水果大师：合成到 5 级", store.data.bestLevel, 5, 300)
                quest(4, "合成达人：合成 100 次", store.data.merges, 100, 800)

                Text("🛒 商店").font(.headline).foregroundColor(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                card("⚡️ 体力药水", "100 金币 → 体力 +20", "购买") {
                    if store.data.coins >= 100 {
                        store.data.coins -= 100; store.data.energy += 20
                        store.toast = "体力 +20"; store.save()
                    } else { store.toast = "金币不足" }
                }
                card("💎 钻石礼包", "500 金币 → 钻石 +5", "购买") {
                    if store.data.coins >= 500 {
                        store.data.coins -= 500; store.data.gems += 5
                        store.toast = "钻石 +5"; store.save()
                    } else { store.toast = "金币不足" }
                }
                card("🔥 双倍收益", "3 钻石 → 10 分钟合成金币翻倍", "开启") {
                    if store.data.gems >= 3 {
                        store.data.gems -= 3
                        store.doubleUntil = Date().timeIntervalSince1970 + 600
                        store.toast = "双倍收益开启！"; store.save()
                    } else { store.toast = "钻石不足" }
                }
            }
            .padding(.horizontal)
        }
    }
    func card(_ title: String, _ desc: String, _ btn: String, action: @escaping () -> Void) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline).foregroundColor(.white)
                Text(desc).font(.footnote).foregroundColor(.white.opacity(0.85))
            }
            Spacer()
            Button(btn, action: action)
                .padding(.horizontal, 16).padding(.vertical, 8)
                .background(Color.white).foregroundColor(.orange).cornerRadius(12)
        }
        .padding().background(Color.white.opacity(0.2)).cornerRadius(18)
    }
    func quest(_ id: Int, _ title: String, _ cur: Int, _ goal: Int, _ reward: Int) -> some View {
        let done = cur >= goal
        let claimed = store.data.claimedQuests.contains(id)
        return HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).foregroundColor(.white).font(.subheadline)
                Text("进度 \(min(cur, goal))/\(goal) · 奖励 \(reward) 金币")
                    .font(.caption).foregroundColor(.white.opacity(0.8))
            }
            Spacer()
            Button(claimed ? "已领取" : "领取") {
                store.data.claimedQuests.append(id)
                store.data.coins += reward
                store.toast = "任务奖励 +\(reward) 金币"; store.save()
            }
            .disabled(!done || claimed)
            .padding(.horizontal, 14).padding(.vertical, 7)
            .background(done && !claimed ? Color.white : Color.white.opacity(0.3))
            .foregroundColor(.orange).cornerRadius(12)
        }
        .padding().background(Color.white.opacity(0.15)).cornerRadius(18)
    }
}

struct ProfileView: View {
    @ObservedObject var store: GameStore
    var body: some View {
        VStack(spacing: 16) {
            Text("🍊").font(.system(size: 64))
            Text(store.user).font(.title2.bold()).foregroundColor(.white)
            Text("Lv.\(store.level) · 合成 \(store.data.merges) 次 · 最高 \(store.data.bestLevel) 级")
                .foregroundColor(.white.opacity(0.9))
            VStack(spacing: 6) {
                Text("《暖橙小岛》").font(.headline).foregroundColor(.white)
                Text("作者：赵鹏飞（暖橙色的飞）").foregroundColor(.white.opacity(0.9))
                Text("存档自动保存到本机，下次打开接着玩\n离线也有金币收益")
                    .multilineTextAlignment(.center).font(.footnote)
                    .foregroundColor(.white.opacity(0.75))
            }
            .padding().background(Color.white.opacity(0.2)).cornerRadius(18)
            Button("退出登录") { store.logout() }
                .padding(.horizontal, 28).padding(.vertical, 10)
                .background(Color.white.opacity(0.25)).foregroundColor(.white).cornerRadius(14)
        }
        .padding()
    }
}
