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

  // 答えが入っていれば「質問：回答」、必須で空なら「質問：未聴取」、任意で空なら行を出さない
  update() {
    const lines = [`【${this.titleValue}】`]

    this.questionTargets.forEach((question) => {
      const label = question.dataset.label

      if (this.isAnswered(question)) {
        lines.push(`${label}：${this.answerOf(question)}`)
      } else if (this.isRequired(question)) {
        lines.push(`${label}：未聴取`)
      }
    })

    this.outputTarget.value = lines.join("\n")
  }

  // 質問1つ分のまとまりから、回答を取り出す（答えていなければ空文字）
  // 自由入力は前後の空白（全角スペース・タブ・改行も）を取り除くので、空白だけなら空文字になる
  answerOf(question) {
    const checked = question.querySelector("input[type=radio]:checked")
    if (checked) return checked.value

    const textField = question.querySelector("input[type=text]")
    if (textField) return textField.value.trim()

    return ""
  }

  // 答えが入っているか（#42 で聴取済みの数を数えるときにも使う）
  isAnswered(question) {
    return this.answerOf(question) !== ""
  }

  // 必須の質問か。ビューの data-required="true" / "false" から読み取る
  isRequired(question) {
    return question.dataset.required === "true"
  }
}
