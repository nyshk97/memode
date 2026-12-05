import Foundation

/// パネルの方式。どちらにするかは Phase 2 の確認（日本語入力）で決める。
/// - nonactivating: アプリをアクティブにせず、パネルだけがキー入力を受ける（Spotlight と同じ）
/// - activating: 普通にアプリをアクティブにする
enum PanelStyle: String, CaseIterable {
    case nonactivating
    case activating

    private static let defaultsKey = "panelStyle"

    static var current: PanelStyle {
        get {
            #if DEBUG
            if let i = CommandLine.arguments.firstIndex(of: "--panel-style"),
               i + 1 < CommandLine.arguments.count,
               let style = PanelStyle(rawValue: CommandLine.arguments[i + 1]) {
                return style
            }
            #endif
            return UserDefaults.standard.string(forKey: defaultsKey).flatMap(PanelStyle.init) ?? .nonactivating
        }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: defaultsKey) }
    }
}

/// ポップアップを隠すきっかけ。隠すのは自分で隠したときだけで、フォーカスが外に移っても隠さない
/// （外のものをコピーして貼る途中で消えないように。2026-12-05）
enum HideReason: String {
    /// 左 Shift のダブルタップ・メニューの「表示 / 隠す」
    case toggle
    /// タブバーの右端の ×
    case closeButton
    /// 最後のタブを閉じた
    case lastTabClosed
    /// アップデートの確認の画面を出す（ポップアップは .floating なので、出したままだと画面が後ろに隠れる）
    case checkForUpdates
}

/// 出し入れとレベルの決まり（ユニットテストする）
enum PanelRules {
    /// キー入力が外のアプリに移っている間のレベル。ふつうのウィンドウ（0）より上なので画面の手前には残るが、
    /// .floating（3）より下にする。mycast は「レイヤー 3 の memode のウィンドウが出ているか」で、⌃L の時点で
    /// memode にキー入力があったかを決めている（~/mycast の `MemodeHandoff`）。3 のままだと、Safari 等で打っていても
    /// mycast から貼ったものが memode に入ってしまう。mycast のパネル（.floating）も memode の上に出るようになる
    static let idleLevel = 2

    /// パネルがキーを失ったとき、キーが外のアプリに移ったか。自分のアプリの別のウィンドウ（ファイル選択・保存・確認・シート）に
    /// 移っただけなら外ではない（レベルは .floating のまま）
    static func keyLeftApp(keyWindowIsOurs: Bool, hasAttachedSheet: Bool, appIsModal: Bool) -> Bool {
        !(keyWindowIsOurs || hasAttachedSheet || appIsModal)
    }

    /// 隠したあと直前のアプリにフォーカスを戻すか。nonactivating はそもそも前面のアプリを切り替えていないので戻す必要がない。
    /// アップデートの確認は自分の画面（Sparkle）を出すので戻さない
    static func shouldRestorePreviousApp(reason: HideReason, style: PanelStyle) -> Bool {
        reason != .checkForUpdates && style == .activating
    }

    static let launcherBundleIDs: Set<String> = ["io.github.nyshk97.mycast", "io.github.nyshk97.mycast.dev"]

    /// mycast（クリップボード履歴を持つランチャー）か
    static func isLauncher(_ bundleID: String?) -> Bool {
        bundleID.map(launcherBundleIDs.contains) ?? false
    }

    /// 出すときに前面のアプリを「元のアプリ」として覚えるか（activating のとき、隠したらここへ戻す）。自分は覚えない。
    /// mycast も覚えない（mycast から返ってきたとき、元のアプリがまだ前面になっていなければ mycast が前面のことがある。
    /// 覚えると、隠したときに閉じた mycast へフォーカスを戻してしまう）
    static func shouldRememberFront(isOwn: Bool, isLauncher: Bool) -> Bool {
        !isOwn && !isLauncher
    }
}
