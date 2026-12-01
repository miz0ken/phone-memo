import { Controller } from "@hotwired/stimulus"

// ボタンを押すと、source の欄に今表示されている内容をクリップボードにコピーする。
// 手で直した内容も、そのままコピーされる。サーバーには何も送らない。
export default class extends Controller {
  static targets = ["source", "status"]

  // 「コピーしました」を表示しておく時間（ミリ秒）
  static successDuration = 2000

  async copy() {
    this.clearTimer()

    try {
      // http のIPアドレスで開いたときなど、安全な接続でないと navigator.clipboard は使えない
      if (!navigator.clipboard) throw new Error("Clipboard API is not available")

      await navigator.clipboard.writeText(this.sourceTarget.value)
      this.showStatus("success", "コピーしました")
      this.timer = setTimeout(() => this.showStatus("", ""), this.constructor.successDuration)
    } catch {
      // 失敗の表示は、読む前に消えないように次に押すまで残す
      this.showStatus("error", "コピーできませんでした。メモ欄を選択して、手動でコピーしてください。")
    }
  }

  // 画面を離れたら、表示を消すためのタイマーも止める
  disconnect() {
    this.clearTimer()
  }

  // 文字の色は、ビューの data-[state=...] の指定で切り替わる
  showStatus(state, message) {
    this.statusTarget.dataset.state = state
    this.statusTarget.textContent = message
  }

  clearTimer() {
    if (this.timer) {
      clearTimeout(this.timer)
      this.timer = null
    }
  }
}
