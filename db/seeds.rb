# 注文受付のサンプル（README「利用例：注文の電話を1件受ける」をもとにしたデータ）
# カテゴリが1つもないときだけ作成する。何回実行しても二重にならない。

ORDER_QUESTIONS = [
  { content: "取引先の区分", answer_type: :selection, required: true, choices: %w[新規 既存 不明] },
  { content: "会社名", answer_type: :free_text, required: true },
  { content: "ご担当者名", answer_type: :free_text, required: true },
  { content: "折り返し先の電話番号", answer_type: :free_text, required: true },
  { content: "商品名", answer_type: :free_text, required: true },
  { content: "数量", answer_type: :free_text, required: true },
  { content: "単位", answer_type: :selection, required: true, choices: %w[本 枚 袋 箱] },
  { content: "受け取り方法", answer_type: :selection, required: true, choices: %w[配達 店頭で受け取り] },
  { content: "配達先の住所", answer_type: :free_text, required: true },
  { content: "希望日", answer_type: :selection, required: true, choices: %w[本日 明日 日付を指定] },
  { content: "希望日の日付", answer_type: :free_text, required: false },
  { content: "希望の時間帯", answer_type: :selection, required: true, choices: %w[午前 午後 指定なし] },
  { content: "現場の連絡先（受け取る人）", answer_type: :free_text, required: false },
  { content: "決済方法", answer_type: :selection, required: true, choices: %w[掛け（月末締め） 現金 振込] },
  { content: "伝える相手", answer_type: :selection, required: false, choices: %w[担当営業 社長 配送担当] },
  { content: "そのほか", answer_type: :free_text, required: false }
].freeze

if Category.exists?
  puts "カテゴリがすでにあるため、seedをスキップしました"
else
  # 途中で失敗したら全部取り消して、中途半端なデータを残さない
  ActiveRecord::Base.transaction do
    category = Category.create!(title: "注文受付", sort_order: 1)

    ORDER_QUESTIONS.each.with_index(1) do |attrs, question_order|
      question = category.questions.create!(
        content: attrs[:content],
        answer_type: attrs[:answer_type],
        required: attrs[:required],
        sort_order: question_order
      )

      attrs.fetch(:choices, []).each.with_index(1) do |choice_content, choice_order|
        question.choices.create!(content: choice_content, sort_order: choice_order)
      end
    end
  end

  puts "注文受付のデータを作成しました"
end
