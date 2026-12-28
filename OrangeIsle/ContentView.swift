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
    static let base64 = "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rqx1n4ZXOq22nQ2jOQAAq5GHA6gV4/Xq/iPxNoeo/D65t9O8q0kcjbacKww4zwOPeuK8FWug3d9KniKeWCNU3owfarY6g8Zz6YrOquaSszzM1jHFYmnGE1rFa7K/6Efg3xBd+H9XSa1Rpo5cJLAP+Wg9vf0r0+98A6Vrl/b6qons45v3k9ts2lif/QT61iP4x8M+HkaPw1payzdPOK7c/wDAj8xrktR8b69e36XX214ChykcPCD6jv8AjTTjBcr1NqWIwmCpewrS9rreyWi9Gb/xM16eIDQLG0ksdOhAU5TZ5oHYf7P8687r0rTviRDdwC18T6ZFdRHgyIoP4lT/AENZ/i5fBkmktdaGZFvXYBYUYgL6kq3b6VM0p+8mc2Pp08Y5YmnWT8no15JGP8PP+R10j/rqf/QTV74s/wDI63P/AFzj/lWX4HuYbPxZplxdSLFDHJl3Y4AG01d+JV7bah4suLiymSeFo0AdDkcCldez+Zgpx/sxwvrz7fIteFPGn9kaFe6Zf25vLd1PkoTwM9VPt3rofg8QdI8QEDAO3A9PlauF8JwaRc6t5OvyvBZtGcSK23a3bsfevRLLVfCfhbRtQj0i+e5luATsLbmJwQB0GBzV029G3sd+V1Zvlr1qi5YJpJvXY8hPWiiiuc+ZerCiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiikAUUUUAFFFFMAooopAFFFFMAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigDd8GaA/iPXEs95jhVTJM46qo9PckgV7VZeCfDtpGqJpcEhAxumG8n864P4HKDqmqsR8whQA/Vj/AIV7BXZRiuW599w/gqP1VVXFOTvv6mL/AMIroH/QHsP+/C/4Uf8ACK6B/wBAaw/78L/hW1RW1ke97Cl/KvuRi/8ACKaB/wBAew/78L/hR/wiugf9Aaw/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++1o/wCFtWH/AEDLv/vta8foo9vMP9Ysf/MvuR7B/wALasP+gZd/99rR/wALasP+gZd/99rXj9FHt5h/rFjv5vwR7B/wtqw/6Bl3/wB9rTJfi1a7D5Ol3BbtukUCvIqKXt5g+Icc/t/gjd8V+Jr3xJeLLd7Y4o8iKFOi57+5rCoorNtt3Z5FWrOtN1Kju2FFFFIzCiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAorutR+GOu22TbG3u1/2H2n8j/jXMahoGrafn7Zp11EB/EYyV/McVTpyW6O2tl2KofxKbXyMyig8HB60VJxWsFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFFFABRRRQAUUUUAFFGav2GjalqBAsrC5mB7pGcfn0oSb2NIUp1HaEW/QoUV2unfDXxBdYM8cFoh7yyZP5LmtsfCS4wM6tFnviE/41oqM30PRp5Jjqiuqb+eh63SYyOaWiu8/TDNvtD0u/z9s0+1mJ7tGM/n1rnr74beHrnJigmtm9YpDj8jmuzoqXFPdHNVwdCt/Egn8jyy9+EqHJsdVZfRZos/qDWDefC/Xoc+Q1pcj/AGZNp/UV7jRUOjB9DzqvD+BqbRt6M+crzwf4gtMmXSrkgd4xvH6Vjz2txbki4t5oj6OhX+dfUtNeNJBiRVYHswzUPDrozz6nCtF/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Aa06KAPFvHsX9j2Wm/DrwVZvFPqQBnmKnmP+Ilu5OCWPYDHetTxr8OEh8DadH4c3Jq+hjzraVOHlP3n/ABJ5HvxXqTRRtKsjIpkUEKxHIB64P4Cn0Acv8NvEsnivwpa6jcW8kFxzFKGUhWdeCy+oP6cjtXEftJf8i9ov/X+P/QTXrscaRIEjVUQdFUYAqrqWl2GqRpHqVnb3aI29VnjDhT6jPegDn/iaCfhtrgUEk2TcD6CvMfh18UtJ8NeDtP0m9sNTkuLcOGaKEFTlyeMkete8gADGOKMD0H5UAeVf8Lv0D/oG6x/34X/4qsT4RakmtfFvxNqlvDNFb3VuXQSrtYDcnX8q9wwPQflQAB0AoAyfFuuxeGvD93q1xbzXENsAzpCBuwSBnk9Oa8kf4leNPFTmLwb4daCJuPtEi+Zj33HCD9a9vmijniaKaNJI2GGRxkEe4NKiLGgVFCqBgKBgCgDxfTfhJq2u3iX/AI/1ya5fr9nhctj23HgfRR+Navib4NaVcGO58L3Mui38IGwozMjEdCedwPuD+Feq0UAeHf298TfBY2axpq65YJx56Aucf7y8/wDfQrrvAHxQsvF+qHTE028tL5Y2kYMQyADGeeD1I7V6HUCWdsl01ylvCtww2mUIA5HoT1xQBPXi5/5Oa/7dP/aNe0VD9mh8/wA/yY/O6eZsG78+tAE1eS6x8abTS9VvLCbQdQaW2meFiHXBKnGR7V61TTGhOSqk/SgDw74THUPEvxS1fxXLYS2llJCyjeDjJ2qqgkDJwuTivc6KKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooAKKKKACiiigAooooA//Z"
}
