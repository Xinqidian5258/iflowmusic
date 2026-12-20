import UIKit
import AVFoundation

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        // 允许后台音频播放
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true)
        } catch {
            print("[iFlowMusic] AVAudioSession 配置失败: \(error)")
        }
        return true
    }

    // SceneDelegate 已在 project.yml 的 UIApplicationSceneManifest 中声明，无需在此返回配置。
}
