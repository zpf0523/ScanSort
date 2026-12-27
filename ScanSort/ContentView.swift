import SwiftUI
import Combine
import Vision
import VisionKit

// 扫一扫·文件柜 ScanSort
// 拍照扫描文件 -> 本机 OCR 识别 -> 自动分类归档 -> 相似文件汇总到同一文件夹

struct DocItem: Identifiable, Codable {
    var id = UUID()
    var title: String
    var category: String
    var dateText: String = ""
    var amountText: String = ""
    var text: String = ""
    var imageFile: String = ""
    var created: Date = Date()
    var groupKey: String { // 相似文件分组键：分类 + 标题前几个字
        category + "·" + String(title.prefix(6))
    }
}

let categories = ["发票票据", "合同协议", "证件证明", "学习资料", "工作文件", "通知信件", "其他"]

func classify(_ text: String) -> String {
    let rules: [(String, [String])] = [
        ("发票票据", ["发票", "收据", "小票", "税额", "价税合计", "付款", "订单号"]),
        ("合同协议", ["合同", "协议", "甲方", "乙方", "签署", "违约"]),
        ("证件证明", ["身份证", "护照", "证明", "证书", "营业执照", "户口"]),
        ("学习资料", ["课程", "作业", "考试", "讲义", "笔记", "教材", "成绩"]),
        ("工作文件", ["会议", "报告", "项目", "汇报", "方案", "通知单"]),
        ("通知信件", ["通知", "亲爱的", "致", "信函", "公告"]),
    ]
    for (cat, keys) in rules where keys.contains(where: { text.contains($0) }) { return cat }
    return "其他"
}

func extract(_ pattern: String, from text: String) -> String {
    guard let re = try? NSRegularExpression(pattern: pattern),
          let m = re.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
          let r = Range(m.range, in: text) else { return "" }
    return String(text[r])
}

final class Store: ObservableObject {
    @Published var docs: [DocItem] = [] { didSet { save() } }
    init() {
        if let d = UserDefaults.standard.data(forKey: "docs"),
           let v = try? JSONDecoder().decode([DocItem].self, from: d) { docs = v }
    }
    private func save() {
        if let d = try? JSONEncoder().encode(docs) { UserDefaults.standard.set(d, forKey: "docs") }
    }
    func imageURL(_ name: String) -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(name)
    }
    func add(image: UIImage, text: String) {
        let name = UUID().uuidString + ".jpg"
        if let data = image.jpegData(compressionQuality: 0.8) {
            try? data.write(to: imageURL(name))
        }
        let firstLine = text.split(separator: "\n").first.map(String.init) ?? "未命名文件"
        let date = extract(#"\d{4}[-/年]\d{1,2}[-/月]\d{1,2}"#, from: text)
        let amount = extract(#"[¥￥]\s?\d+(\.\d{1,2})?"#, from: text)
        docs.insert(DocItem(title: String(firstLine.prefix(30)),
                            category: classify(text),
                            dateText: date, amountText: amount,
                            text: text, imageFile: name), at: 0)
    }
}

// MARK: - OCR (on-device, Chinese + English)

func recognizeText(_ image: UIImage, completion: @escaping (String) -> Void) {
    guard let cg = image.cgImage else { completion(""); return }
    let request = VNRecognizeTextRequest { req, _ in
        let lines = (req.results as? [VNRecognizedTextObservation] ?? [])
            .compactMap { $0.topCandidates(1).first?.string }
        DispatchQueue.main.async { completion(lines.joined(separator: "\n")) }
    }
    request.recognitionLanguages = ["zh-Hans", "en-US"]
    request.recognitionLevel = .accurate
    DispatchQueue.global(qos: .userInitiated).async {
        try? VNImageRequestHandler(cgImage: cg).perform([request])
    }
}

// MARK: - Document scanner (VisionKit)

struct ScannerView: UIViewControllerRepresentable {
    var onScan: (UIImage) -> Void
    @Environment(\.dismiss) var dismiss
    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let vc = VNDocumentCameraViewController()
        vc.delegate = context.coordinator
        return vc
    }
    func updateUIViewController(_ vc: VNDocumentCameraViewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let parent: ScannerView
        init(_ p: ScannerView) { parent = p }
        func documentCameraViewController(_ controller: VNDocumentCameraViewController,
                                          didFinishWith scan: VNDocumentCameraScan) {
            for i in 0..<scan.pageCount { parent.onScan(scan.imageOfPage(at: i)) }
            parent.dismiss()
        }
        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            parent.dismiss()
        }
        func documentCameraViewController(_ controller: VNDocumentCameraViewController,
                                          didFailWithError error: Error) { parent.dismiss() }
    }
}

// MARK: - UI

struct ContentView: View {
    @EnvironmentObject var store: Store
    @State private var scanning = false
    @State private var busy = false
    @State private var query = ""

    var body: some View {
        NavigationStack {
            List {
                if store.docs.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "doc.viewfinder")
                            .font(.system(size: 44)).foregroundStyle(.secondary)
                        Text("还没有文件").font(.headline)
                        Text("点右下角扫描一封文件，识别后会自动分类归档，相似文件会汇总到同一文件夹。")
                            .font(.subheadline).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 40)
                    .listRowSeparator(.hidden)
                }
                ForEach(categories, id: \.self) { cat in
                    let items = store.docs.filter {
                        $0.category == cat &&
                        (query.isEmpty || $0.title.contains(query) || $0.text.contains(query))
                    }
                    if !items.isEmpty {
                        Section {
                            NavigationLink {
                                FolderView(category: cat)
                            } label: {
                                HStack {
                                    Image(systemName: "folder.fill").foregroundStyle(.blue)
                                    VStack(alignment: .leading) {
                                        Text(cat)
                                        Text("\(items.count) 个文件 · 最近：\(items[0].title)")
                                            .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("文件柜")
            .searchable(text: $query, prompt: "搜标题或全文")
            .overlay(alignment: .bottomTrailing) {
                Button {
                    scanning = true
                } label: {
                    Label(busy ? "识别中…" : "扫描文件", systemImage: "doc.viewfinder")
                        .font(.headline).padding()
                        .background(Color.blue).foregroundStyle(.white)
                        .clipShape(Capsule()).shadow(radius: 6)
                }
                .padding()
                .disabled(busy || !VNDocumentCameraViewController.isSupported)
            }
            .sheet(isPresented: $scanning) {
                ScannerView { image in
                    busy = true
                    recognizeText(image) { text in
                        store.add(image: image, text: text)
                        busy = false
                    }
                }
                .ignoresSafeArea()
            }
        }
    }
}

struct FolderView: View {
    @EnvironmentObject var store: Store
    let category: String

    private var groupedDocs: [(key: String, docs: [DocItem])] {
        let items: [DocItem] = store.docs.filter { $0.category == category }
        let groups: [String: [DocItem]] = Dictionary(grouping: items, by: { $0.groupKey })
        return groups.keys.sorted().map { key in (key: key, docs: groups[key] ?? []) }
    }

    var body: some View {
        List {
            ForEach(groupedDocs, id: \.key) { group in
                FolderSectionView(docs: group.docs)
            }
        }
        .navigationTitle(category)
    }
}

struct FolderSectionView: View {
    @EnvironmentObject var store: Store
    let docs: [DocItem]

    var body: some View {
        Section {
            ForEach(docs) { doc in
                NavigationLink {
                    DocView(doc: doc)
                } label: {
                    DocRow(doc: doc)
                }
            }
            .onDelete { offsets in
                let ids: [UUID] = offsets.map { docs[$0].id }
                store.docs.removeAll { ids.contains($0.id) }
            }
        } header: {
            Text(docs.count > 1 ? "相似文件 · \(docs.count) 个" : "文件")
        }
    }
}

struct DocRow: View {
    @EnvironmentObject var store: Store
    let doc: DocItem
    var body: some View {
        HStack {
            if let img = UIImage(contentsOfFile: store.imageURL(doc.imageFile).path) {
                Image(uiImage: img).resizable().scaledToFill()
                    .frame(width: 44, height: 56).clipped().cornerRadius(6)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(doc.title).lineLimit(1)
                Text([doc.dateText, doc.amountText].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

struct DocView: View {
    @EnvironmentObject var store: Store
    let doc: DocItem
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let img = UIImage(contentsOfFile: store.imageURL(doc.imageFile).path) {
                    Image(uiImage: img).resizable().scaledToFit().cornerRadius(10)
                }
                LabeledContent("分类", value: doc.category)
                if !doc.dateText.isEmpty { LabeledContent("日期", value: doc.dateText) }
                if !doc.amountText.isEmpty { LabeledContent("金额", value: doc.amountText) }
                Menu("改分类") {
                    ForEach(categories, id: \.self) { cat in
                        Button(cat) {
                            if let i = store.docs.firstIndex(where: { $0.id == doc.id }) {
                                store.docs[i].category = cat
                            }
                        }
                    }
                }
                Divider()
                Text("识别文本").font(.headline)
                Text(doc.text.isEmpty ? "（未识别到文字）" : doc.text)
                    .font(.callout).textSelection(.enabled)
            }
            .padding()
        }
        .navigationTitle(doc.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
