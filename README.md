# 玻璃签 GlassSign

独立的 iOS 证书签名软件（类似全能签 / Feather），液态玻璃界面，全中文。
用自己的 .p12 证书 + .mobileprovision 描述文件在手机上签名 IPA 并安装。

## 功能
- 签名：导入 IPA → 选证书 → 输密码（不保存）→ 签名 / 签名并安装 / 导出分享
- 签名选项：改 Bundle ID、应用名称、版本号、最低系统版本；注入多个 dylib；
  移除插件（PlugIns/.appex）、移除手表应用（Watch）
- IPA 库：导入多个 IPA，解析名称/Bundle ID/版本/图标，点一下去签名
- 证书管理：多套证书保存/切换，解析描述文件到期时间并提醒（剩 ≤30 天标红提示文案）
- 已签记录：每次签名留档，可重新安装、导出、删除
- 安装走 semi-local：本地 HTTP 服务器放 IPA，manifest 经 api.palera.in/genPlist 中转，
  WKWebView 跳 itms-services。IPA 和证书不上传，外部只生成 manifest。

## 构建
GitHub Actions 手动触发（workflow_dispatch），四台机器矩阵
macos-15 / macos-26 / macos-15-intel / macos-26-intel，只编 arm64e，产物未签名 IPA，
用任意签名工具（全能签等）签名后安装。

关键点：Zsign 依赖的 OpenSSL SPM 是动态框架，嵌入 IPA 后若签名工具没签嵌入框架会闪退。
workflow 在编译前把 OpenSSL 框架二进制换成同版本官方静态库（libcrypto.a+libssl.a 合并），
静态链接进主程序；打包时校验主程序不依赖 OpenSSL.framework、IPA 内无 Frameworks/，
不满足直接构建失败，宁可失败也不出会闪退的包。

## 依赖
- khcrysalis/Zsign-Package（branch `package`，产品 Zsign），BSD-3 的 zsign 封装
- krzyzanowskim/OpenSSL 3.3.3001 静态库
