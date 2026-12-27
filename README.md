# 扫一扫·文件柜 ScanSort

给文件拍照，自动整理归档：相似文件自动汇总成文件夹。

- 用 iOS 原生文档扫描（VisionKit）拍文件，自动裁边、纠偏
- 本机 OCR（Vision，中英文）识别全文，不上传云端
- 按内容自动分类：发票票据 / 合同协议 / 证件证明 / 学习资料 / 工作文件 / 通知信件 / 其他
- 自动提取标题、日期、金额；同类相似文件在文件夹内再分组
- 全文搜索、改分类、查看识别文本

## 得到 IPA 的方式

iOS 应用必须用 macOS 上的 Xcode 编译并用 Apple ID 签名才能安装，
没有 Mac 时打包的 ".ipa" 装不上，所以本包是完整 SwiftUI 源码 + 自动构建脚本：

1. 有 Mac：Xcode 打开 `ScanSort.xcodeproj`，选自己的 Apple ID 团队，
   连接 iPhone 点运行即可安装；Product → Archive 可导出 IPA。
2. 没 Mac：上传到自己的 GitHub，运行 Actions 里的 "Build unsigned IPA"，
   下载 `ScanSort-unsigned.ipa`，用 AltStore / SideStore 以自己的 Apple ID
   签名安装（免费账号 7 天有效，可自动续签）。

构建：GitHub Actions 自动生成未签名 IPA，见 Releases。

