import { Controller } from "@hotwired/stimulus"

// 聞き取り画面の回答から、メモの文章を組み立てる。
// 入力内容はブラウザの中だけで使い、サーバーには送らない。
export default class extends Controller {
  static targets = ["question", "output"]
  static values = { title: String }

  // 画面を開いた直後にも、何も答えていない状態のメモを表示する
  connect() {
    this.update()
  }

  update() {
    const lines = [`【${this.titleValue}】`]

    this.questionTargets.forEach((question) => {
      lines.push(`${question.dataset.label}：${this.answerOf(question)}`)
    })

    this.outputTarget.value = lines.join("\n")
  }

  // 質問1つ分のまとまりから、回答を取り出す（答えていなければ空文字）
  answerOf(question) {
    const checked = question.querySelector("input[type=radio]:checked")
    if (checked) return checked.value

    const textField = question.querySelector("input[type=text]")
    if (textField) return textField.value

    return ""
  }
}
