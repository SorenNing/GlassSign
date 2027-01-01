// GSSigner.swift - ObjC bridge over Zsign (khcrysalis/Zsign-Package, branch "package").
// API（Feather 同款，已在 jinsb 白巨魔版验证可编译）：
//   Zsign.sign(appPath:provisionPath:p12Path:p12Password:entitlementsPath:removeProvision:completion:) -> Bool，completion 只有 Bool
//   Zsign.injectDyLib(appExecutable:with:) -> Bool
//   Zsign.changeDylibPath(appExecutable:for:with:)
import Foundation
import Zsign

@objc public final class GSSigner: NSObject {
    /// 对解包后的 .app 原地签名。completion(success, errorMessage)
    @objc public static func signApp(atPath appPath: String,
                              provisionPath: String,
                              p12Path: String,
                              p12Password: String,
                              completion: @escaping (Bool, String?) -> Void) {
        var finished = false
        let done: (Bool, String?) -> Void = { ok, msg in
            if finished { return }
            finished = true
            completion(ok, msg)
        }
        let started = Zsign.sign(
            appPath: appPath,
            provisionPath: provisionPath,
            p12Path: p12Path,
            p12Password: p12Password,
            entitlementsPath: "",
            removeProvision: false,
            completion: { success in
                done(success, success ? nil : "签名失败（证书、密码或描述文件可能不对）")
            }
        )
        if !started {
            done(false, "签名启动失败（证书或描述文件可能不对）")
        }
    }

    /// 把 dylib 复制进 <app>/Frameworks 并给主程序加 LC_LOAD_DYLIB。返回 nil 表示成功。
    @objc public static func injectDylib(_ dylibPath: String, intoAppAtPath appPath: String) -> String? {
        let fm = FileManager.default
        let appURL = URL(fileURLWithPath: appPath)
        guard let bundle = Bundle(url: appURL),
              let execName = bundle.executableURL?.lastPathComponent else {
            return "找不到应用主程序"
        }
        let frameworks = appURL.appendingPathComponent("Frameworks")
        try? fm.createDirectory(at: frameworks, withIntermediateDirectories: true)
        let dest = frameworks.appendingPathComponent((dylibPath as NSString).lastPathComponent)
        try? fm.removeItem(at: dest)
        do { try fm.copyItem(atPath: dylibPath, toPath: dest.path) }
        catch { return "复制 dylib 失败：\(error.localizedDescription)" }
        // 插件常写死越狱 substrate 路径，改到 @rpath（Feather 同款，尽力而为）
        _ = Zsign.changeDylibPath(
            appExecutable: dest.path,
            for: "/Library/Frameworks/CydiaSubstrate.framework/CydiaSubstrate",
            with: "@rpath/CydiaSubstrate.framework/CydiaSubstrate"
        )
        let execPath = appURL.appendingPathComponent(execName).path
        let loadPath = "@executable_path/Frameworks/\(dest.lastPathComponent)"
        if !Zsign.injectDyLib(appExecutable: execPath, with: loadPath) {
            return "注入 dylib 失败（主程序可能没有空位加加载命令）"
        }
        return nil
    }
}
