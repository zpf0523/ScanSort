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
    var wood: Int = 0
    var stone: Int = 0
    var ordersDone: Int = 0
    var area: Int = 1
    var orchardLv: Int = 1
    var autoLv: Int = 0
    var fish: Int = 0
    var explores: Int = 0
    var orders: [Order] = []
    enum CodingKeys: String, CodingKey { case coins,gems,energy,xp,board,merges,spawns,bestLevel,signDay,lastSign,claimedQuests,lastSeen,wheelLeft,lastWheelDay,wood,stone,ordersDone,area,orchardLv,autoLv,fish,explores,orders }
    init() {}
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        coins = try c.decodeIfPresent(Int.self, forKey: .coins) ?? 200
        gems = try c.decodeIfPresent(Int.self, forKey: .gems) ?? 10
        energy = try c.decodeIfPresent(Int.self, forKey: .energy) ?? 30
        xp = try c.decodeIfPresent(Int.self, forKey: .xp) ?? 0
        board = try c.decodeIfPresent([Int].self, forKey: .board) ?? Array(repeating: 0, count: 16)
        merges = try c.decodeIfPresent(Int.self, forKey: .merges) ?? 0
        spawns = try c.decodeIfPresent(Int.self, forKey: .spawns) ?? 0
        bestLevel = try c.decodeIfPresent(Int.self, forKey: .bestLevel) ?? 0
        signDay = try c.decodeIfPresent(Int.self, forKey: .signDay) ?? 0
        lastSign = try c.decodeIfPresent(String.self, forKey: .lastSign) ?? ""
        claimedQuests = try c.decodeIfPresent([Int].self, forKey: .claimedQuests) ?? []
        lastSeen = try c.decodeIfPresent(Double.self, forKey: .lastSeen) ?? 0
        wheelLeft = try c.decodeIfPresent(Int.self, forKey: .wheelLeft) ?? 1
        lastWheelDay = try c.decodeIfPresent(String.self, forKey: .lastWheelDay) ?? ""
        wood = try c.decodeIfPresent(Int.self, forKey: .wood) ?? 0
        stone = try c.decodeIfPresent(Int.self, forKey: .stone) ?? 0
        ordersDone = try c.decodeIfPresent(Int.self, forKey: .ordersDone) ?? 0
        area = try c.decodeIfPresent(Int.self, forKey: .area) ?? 1
        orchardLv = try c.decodeIfPresent(Int.self, forKey: .orchardLv) ?? 1
        autoLv = try c.decodeIfPresent(Int.self, forKey: .autoLv) ?? 0
        fish = try c.decodeIfPresent(Int.self, forKey: .fish) ?? 0
        explores = try c.decodeIfPresent(Int.self, forKey: .explores) ?? 0
        orders = try c.decodeIfPresent([Order].self, forKey: .orders) ?? []
    }
}

struct Order: Codable, Identifiable {
    var id: Int
    var fruitLv: Int
    var reward: Int
    var customer: String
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
            let gain = min(mins * (2 + data.autoLv * 3), 500 + data.autoLv * 500)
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
        data.board[i] = Int.random(in: 1...100) <= 80 - data.orchardLv * 5 ? 1 : (Int.random(in: 1...100) <= 85 ? 2 : 3)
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

    func ensureOrders() {
        let customers = ["小满", "阿橘", "老陈", "奶茶店", "民宿老板", "集市摊主"]
        while data.orders.count < 3 {
            let lv = Int.random(in: 2...5)
            data.orders.append(Order(id: Int.random(in: 1...999999), fruitLv: lv,
                                     reward: lv * lv * 30, customer: customers.randomElement() ?? "小满"))
        }
        save()
    }

    func deliver(_ order: Order) {
        guard let i = data.board.firstIndex(of: order.fruitLv) else {
            toast = "棋盘上还没有\(names[order.fruitLv])，先合成一个"; return
        }
        data.board[i] = 0
        data.coins += order.reward
        data.xp += 20
        data.ordersDone += 1
        data.orders.removeAll { $0.id == order.id }
        toast = "交付成功 +\(order.reward) 金币"
        ensureOrders(); haptic(); save()
    }

    func explore() {
        guard data.energy >= 2 else { toast = "探索需要 2 体力"; return }
        data.energy -= 2; data.explores += 1
        let roll = Int.random(in: 1...100)
        if roll <= 35 { let n = Int.random(in: 2...6) * data.area; data.wood += n; toast = "🌲 捡到木材 +\(n)" }
        else if roll <= 60 { let n = Int.random(in: 1...4) * data.area; data.stone += n; toast = "🪨 挖到石料 +\(n)" }
        else if roll <= 85 { let n = Int.random(in: 30...120) * data.area; data.coins += n; toast = "💰 发现宝箱 +\(n) 金币" }
        else if roll <= 95 { data.gems += 1; toast = "💎 挖到钻石 +1！" }
        else { data.energy += 5; toast = "🍙 找到野餐篮，体力 +5" }
        data.xp += 6
        haptic(); save()
    }

    func fishing() {
        guard data.energy >= 1 else { toast = "体力不足"; return }
        data.energy -= 1; data.fish += 1
        let roll = Int.random(in: 1...100)
        if roll <= 10 { data.gems += 2; toast = "🎣 钓到金鲤鱼！钻石 +2" }
        else if roll <= 50 { let n = Int.random(in: 40...90); data.coins += n; toast = "🎣 钓到大鱼，卖了 \(n) 金币" }
        else { let n = Int.random(in: 10...35); data.coins += n; toast = "🎣 钓到小鱼，卖了 \(n) 金币" }
        data.xp += 4; haptic(); save()
    }

    func upgradeOrchard() {
        let cost = data.orchardLv * 300
        guard data.coins >= cost, data.wood >= data.orchardLv * 10 else {
            toast = "需要 \(cost) 金币 + \(data.orchardLv * 10) 木材"; return
        }
        data.coins -= cost; data.wood -= data.orchardLv * 10
        data.orchardLv += 1
        toast = "果园升到 \(data.orchardLv) 级，种出高级水果概率提升"
        save()
    }

    func upgradeAuto() {
        let cost = (data.autoLv + 1) * 400
        guard data.coins >= cost, data.stone >= (data.autoLv + 1) * 8 else {
            toast = "需要 \(cost) 金币 + \((data.autoLv + 1) * 8) 石料"; return
        }
        data.coins -= cost; data.stone -= (data.autoLv + 1) * 8
        data.autoLv += 1
        toast = "自动果汁机 \(data.autoLv) 级，离线收益提升"
        save()
    }

    func unlockArea() {
        let needLv = data.area * 3
        guard level >= needLv else { toast = "需要玩家等级 \(needLv) 才能解锁下一区域"; return }
        data.area += 1
        toast = "🎉 解锁新区域！探索收益提升"
        save()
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
            else if tab == 1 { ExploreView(store: store) }
            else if tab == 2 { OrdersView(store: store) }
            else if tab == 3 { ActivityView(store: store) }
            else { ProfileView(store: store) }
            Spacer()
            HStack {
                tabButton(0, "🍊", "小岛")
                tabButton(1, "🗺️", "探索")
                tabButton(2, "📦", "订单")
                tabButton(3, "🎁", "活动")
                tabButton(4, "👤", "我的")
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
        NavigationView {
        ZStack {
            LinearGradient(colors: [Color.orange.opacity(0.85), Color.pink.opacity(0.65), Color.purple.opacity(0.7)],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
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
            NavigationLink { DonateView() } label: {
                Text("❤️ 打赏作者").font(.headline)
                    .padding(.horizontal, 28).padding(.vertical, 10)
                    .background(Color.white).foregroundColor(.pink).cornerRadius(14)
            }
            Button("退出登录") { store.logout() }
                .padding(.horizontal, 28).padding(.vertical, 10)
                .background(Color.white.opacity(0.25)).foregroundColor(.white).cornerRadius(14)
        }
        .padding()
        }
        .navigationBarHidden(true)
        }
    }
}

struct ExploreView: View {
    @ObservedObject var store: GameStore
    let areas = ["", "🌴 椰林海滩", "🌲 雾松森林", "⛰️ 云顶山丘", "🏝️ 珊瑚秘岛", "🌋 暖橙火山"]
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Text(areas[min(store.data.area, 5)]).font(.title2.bold()).foregroundColor(.white)
                Text("当前区域 \(store.data.area) · 探索收益随区域提升\n木材 🪵 \(store.data.wood) · 石料 🪨 \(store.data.stone)")
                    .multilineTextAlignment(.center).font(.footnote).foregroundColor(.white.opacity(0.9))
                bigButton("🧭 探索一次（⚡️-2）", "木材/石料/宝箱/钻石，肝起来") { store.explore() }
                bigButton("🎣 海边钓鱼（⚡️-1）", "钓到的鱼直接卖金币，金鲤鱼给钻石") { store.fishing() }
                bigButton("🔓 解锁下一区域", "需要玩家等级 \(store.data.area * 3)，当前 Lv.\(store.level)") { store.unlockArea() }
                Text("🏗️ 小岛建设").font(.headline).foregroundColor(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                bigButton("🌳 果园 Lv.\(store.data.orchardLv) → 升级",
                          "花费 \(store.data.orchardLv * 300) 金币 + \(store.data.orchardLv * 10) 木材，高级水果概率↑") { store.upgradeOrchard() }
                bigButton("🧃 自动果汁机 Lv.\(store.data.autoLv) → 升级",
                          "花费 \((store.data.autoLv + 1) * 400) 金币 + \((store.data.autoLv + 1) * 8) 石料，离线收益↑") { store.upgradeAuto() }
                Text("已探索 \(store.data.explores) 次 · 已钓鱼 \(store.data.fish) 次 · 完成订单 \(store.data.ordersDone) 单")
                    .font(.caption).foregroundColor(.white.opacity(0.8))
            }
            .padding(.horizontal)
        }
    }
    func bigButton(_ title: String, _ desc: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline).foregroundColor(.white)
                Text(desc).font(.footnote).foregroundColor(.white.opacity(0.85))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding().background(Color.white.opacity(0.2)).cornerRadius(18)
        }
    }
}

struct OrdersView: View {
    @ObservedObject var store: GameStore
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Text("📦 岛民订单").font(.title2.bold()).foregroundColor(.white)
                Text("把棋盘上对应的水果交付给岛民，赚大额金币\n订单无限刷新，肝金币的主力玩法")
                    .multilineTextAlignment(.center).font(.footnote).foregroundColor(.white.opacity(0.9))
                ForEach(store.data.orders) { order in
                    HStack(spacing: 14) {
                        Text(store.fruits[order.fruitLv]).font(.system(size: 44))
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(order.customer) 想要一个\(store.names[order.fruitLv])")
                                .foregroundColor(.white).font(.subheadline.bold())
                            Text("报酬 🪙 \(order.reward) · 经验 +20")
                                .font(.caption).foregroundColor(.white.opacity(0.85))
                        }
                        Spacer()
                        Button("交付") { store.deliver(order) }
                            .padding(.horizontal, 16).padding(.vertical, 8)
                            .background(Color.white).foregroundColor(.orange).cornerRadius(12)
                    }
                    .padding().background(Color.white.opacity(0.2)).cornerRadius(18)
                }
                Text("已完成 \(store.data.ordersDone) 单").font(.caption).foregroundColor(.white.opacity(0.8))
            }
            .padding(.horizontal)
        }
        .onAppear { store.ensureOrders() }
    }
}

struct DonateView: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color.orange.opacity(0.9), Color.pink.opacity(0.7)],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack(spacing: 18) {
                Text("❤️").font(.system(size: 64))
                Text("打赏作者").font(.title.bold()).foregroundColor(.white)
                Text("《暖橙小岛》由 赵鹏飞（暖橙色的飞） 独立制作\n如果玩得开心，欢迎请作者喝杯奶茶 🧋")
                    .multilineTextAlignment(.center).foregroundColor(.white.opacity(0.92))
                if let img = DonateQR.image {
                    Image(uiImage: img).resizable().scaledToFit()
                        .frame(width: 240, height: 240)
                        .background(Color.white).cornerRadius(20)
                    Text("长按保存二维码，用微信/支付宝扫码打赏")
                        .font(.footnote).foregroundColor(.white.opacity(0.85))
                } else {
                    Text("收款二维码即将上线，敬请期待")
                        .padding().background(Color.white.opacity(0.25))
                        .foregroundColor(.white).cornerRadius(16)
                }
                Spacer()
            }
            .padding(.top, 40)
        }
    }
}

enum DonateQR {
    static var image: UIImage? {
        guard !base64.isEmpty, let d = Data(base64Encoded: base64) else { return nil }
        return UIImage(data: d)
    }
    static let base64 = ""
}
