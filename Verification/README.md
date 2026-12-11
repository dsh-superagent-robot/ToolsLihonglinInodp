# 验证证据说明

本目录记录 ToolsLihonglinInodp 的实际构建、测试、接口探测与界面截图证据。

## 目录

- `logs/build-debug-final.log` / `logs/build-release.log`：本次真实 Debug 与 Release 构建日志。
- `logs/pod-install.log`、`artifacts/Podfile.lock.txt`：CocoaPods 依赖安装与锁定版本（AliyunOSSiOS 2.10.22、CryptoSwift 1.8.4）。
- `logs/uitest-final.log`：最终单元测试与 UI 测试日志（9 个单元测试、3 个 UI 测试全部通过）。
- `screenshots/`：UI 测试从真实入口逐页截取的 iPhone 16 模拟器截图（01–22、09b、15b）。
- `logs/ai-selftest.json`：应用内诊断对 AI 问答接口的真实调用结果（解密成功，95 字）；同时记录汇率服务失败。
- `logs/ai-probe.txt`、`logs/rates-probe.txt`、`logs/oss-sts-probe.txt`、`logs/support-probe.txt`：接口可用性探测原始结果（不含凭据）。
- `app-extension-validation.json`：构建后对实际 `.app` 的扩展与 Bundle ID 校验（无嵌入扩展，UIDeviceFamily=[1]）。
- `logs/toolchain.txt`、`logs/build-info.txt`：工具链与环境记录。

## 截图与真实入口

| 截图 | 入口与状态 |
|---|---|
| 01–03 | 首次启动引导 3 页（2 页引导 + 1 页订阅），未登录 |
| 04 | 跳过引导后的空发票列表与免费额度 |
| 05、06、07 | 发票 Tab → 编辑页 → 预览 PDF（真实导航与返回） |
| 08、09、09b | 客户 Tab → 客户详情 → 客户对账单 |
| 10、11 | 商品 Tab；估价 Tab |
| 12、13 | 更多 → 会员中心全屏订阅页（UI 测试断言 TabBar 不可点击） |
| 14 | 更多 → 报表会员门槛 |
| 15、15b | 更多 → AI 助理 → 审核催款提醒（AI 真实生成正文） |
| 16–22 | 更多 → 帮助与支持、费用、周期发票、业务信息、区域、发票设计、备份与恢复 |

## 已记录的验证缺口

- 执行本任务的模型不支持图像输入，无法人工查看截图进行色彩、字体、对齐与遮挡的最终视觉验收。截图已留存，但视觉项在 `acceptance-evidence.json` 中标记为 `unverified`，不以 OCR 文本检查代替视觉检查。
- 汇率服务当前返回空响应，货币换算的真实联调未通过（错误已由应用显示）。
- OSS STS 需要项目侧 checkKey/Bucket/Endpoint；未提供时照片仅保存在本机，未做真实上传联调。
- StoreKit 真实购买、系统邮件/短信/打印依赖 App Store Connect 商品、设备账户与系统应用，模拟器环境未做端到端支付/发送验证。
- 客户对账单以可关闭的工作表呈现（关闭后回到客户详情），未采用 push 导航；详见交付报告。
