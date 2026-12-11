# UI 截图证据说明

截图由 XCUITest 在 iPhone 16 / iOS 18.0 模拟器上通过真实点击操作后写入测试 Runner 容器，再由 `Verification/collect-ui-screenshots.sh` 复制到本目录。截图为应用运行时截图，不是设计稿或手工合成图。

| 文件 | 页面 / 场景 | 来源 |
|---|---|---|
| 01-home.png | 首页（四宫格、转换列表、两个指引入口，红点可见） | 最终全量 UI 测试 |
| 02-settings.png | 设置页（促销横幅 + 两组菜单） | 最终全量 UI 测试 |
| 03-about.png | 关于我们（版本号） | 最终全量 UI 测试 |
| 04-print-guide.png | 打印指引（从设置进入） | 最终全量 UI 测试 |
| 05-privacy-agreement.png | 隐私政策（系统导航栏 + 内置正文；远程地址返回 404 后回退） | 最终全量 UI 测试 |
| 06-subscription.png | 订阅中心（周/年两档） | 最终全量 UI 测试 |
| 07-subscription-year-selected.png | 订阅中心选中年度档 | 最终全量 UI 测试 |
| 07a-terms.png | 使用条款（内置正文） | 最终全量 UI 测试 |
| 08-home-after-settings.png | 返回首页（进入打印指引后红点已隐藏） | 最终全量 UI 测试 |
| 09-photo-sheet.png | 照片打印底部弹层（空态、添加图片、计数按钮） | 最终全量 UI 测试 |
| 10-web-sheet.png | 网页打印弹层 | 最终全量 UI 测试 |
| 11-web-invalid-toast.png | 网页打印非法网址提示 | 最终全量 UI 测试 |
| 12-files-empty.png | 文件管理空态 | 最终全量 UI 测试 |
| 13-search-empty.png | 搜索页空态 | 最终全量 UI 测试 |
| 14-files-selecting-empty.png | 文件管理多选模式（空列表） | 最终全量 UI 测试 |
| 15-paywall.png | 付费墙全屏页（12 项权益、协议、主按钮） | 最终全量 UI 测试 |
| 16-print-guide-home-entry.png | 打印指引（从首页图文块进入） | 最终全量 UI 测试 |
| 17-import-guide.png | 导入指南 | 最终全量 UI 测试 |
| 18-home-frame-check.png | 首页（frame 断言截图） | 最终全量 UI 测试 |
| 19-photo-picker.png | 系统相册选择器（真实 PHPicker） | 真实选图运行（`logs/ui-tests-image-picker.log`） |
| 20-image-preview.png | 图像预览（最终测试使用 DEBUG 测试图注入） | 最终全量 UI 测试 |
| 20a-image-preview-real-picker.png | 图像预览（真实相册选图后） | 真实选图运行（`logs/ui-tests-image-picker.log`） |
| 21-conversion-result.png | 转换结果（通知条、轮播、页码、底部三动作） | 最终全量 UI 测试 |
| 22-save-success.png | 保存成功提示 | 最终全量 UI 测试 |
| 23-files-populated.png | 文件管理（保存后的记录） | 最终全量 UI 测试 |
| 24-search-result.png | 搜索命中记录 | 最终全量 UI 测试 |
| 25-files-selected.png | 文件管理多选（选中一条） | 最终全量 UI 测试 |
| 25a-files-share-sheet.png | 系统分享面板（PDF 文件项目） | 最终全量 UI 测试 |
| 25b-files-print-panel.png | 系统打印面板（无可用打印机时输出选项） | 最终全量 UI 测试 |
| 26-files-renamed.png | 重命名后的记录 | 最终全量 UI 测试 |
| 27-files-after-delete.png | 删除后回到空态 | 最终全量 UI 测试 |

## 说明与验证缺口

- 最终全量 UI 测试为了在系统相册选择器（PHPicker）上保持自动化稳定，使用 DEBUG 专用参数注入一张测试图片；生产代码仍使用系统相册/相机选择器。真实 PHPicker 选图进入预览的完整运行证据见 `logs/ui-tests-image-picker.log` 与 19、20a 截图。
- 当前执行模型不支持图像输入，无法由模型直接进行逐像素人眼视觉核对。上述截图用于人工复核；同时已用 XCUITest 的可访问性层级和 frame 断言检查文案、区域存在性、返回入口数量、系统导航栏显隐和底部安全区。视觉细节（字体渲染、颜色观感、图标对齐）仍需人工查看截图确认，报告未将其记为已人工视觉验收。
- 本应用为从空仓库新建，仓库没有可用的“修改前”界面基线；截图均为实现后的实际运行结果。
