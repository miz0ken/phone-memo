import { Controller } from "@hotwired/stimulus"

// 聞き取り画面の回答から、メモの文章を組み立てる。
// 入力内容はブラウザの中だけで使い、サーバーには送らない。
export default class extends Controller {
  static targets = ["question", "output", "progress"]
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
    this.updateProgress()
  }

  // 必須の質問のうち何項目に答えたかを「必須：4/12」の形で表示する
  // 全部答えたら data-state="complete" を付けて、ビュー側の指定で緑にする
  updateProgress() {
    const required = this.questionTargets.filter((question) => this.isRequired(question))
    const answered = required.filter((question) => this.isAnswered(question))
    const complete = answered.length === required.length

    let text = `必須：${answered.length}/${required.length}`
    if (complete) text += " すべて聴取済み"

    // 同じ文字のまま書き換えると、画面読み上げソフトが入力のたびに読み上げてしまうので、変わったときだけ書き換える
    if (this.progressTarget.textContent !== text) {
      this.progressTarget.textContent = text
    }

    if (complete) {
      this.progressTarget.dataset.state = "complete"
    } else {
      delete this.progressTarget.dataset.state
    }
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
