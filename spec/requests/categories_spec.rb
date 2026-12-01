require "rails_helper"

RSpec.describe "Categories", type: :request do
  describe "GET /categories/:id" do
    it "公開のサンプルは開けて、質問と選択肢が表示される" do
      category = create(:category, title: "注文受付", visibility: :published)
      question = create(:question, category: category, content: "取引先の区分", answer_type: :selection)
      create(:choice, question: question, content: "新規")
      create(:question, category: category, content: "会社名", answer_type: :free_text)

      get category_path(category)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("注文受付", "取引先の区分", "新規", "会社名")
    end

    it "非公開のサンプルは404になる" do
      category = create(:category, visibility: :unpublished)

      get category_path(category)

      expect(response).to have_http_status(:not_found)
    end

    it "存在しないIDは404になる" do
      get category_path(id: 0)

      expect(response).to have_http_status(:not_found)
    end

    it "メモを組み立てるための材料がHTMLに入っている" do
      category = create(:category, title: "注文受付")
      question = create(:question, category: category, content: "取引先の区分", answer_type: :selection)
      create(:choice, question: question, content: "新規")
      create(:question, category: category, content: "会社名", answer_type: :free_text)

      get category_path(category)

      body = response.body
      expect(body).to include('data-controller="memo"')
      expect(body).to include('data-memo-title-value="注文受付"')
      expect(body).to include('data-label="取引先の区分"', 'data-label="会社名"')
      expect(body).to include('value="新規"')
      expect(body).to match(/<textarea[^>]*data-memo-target="output"/)
    end

    it "メモ欄は手で直せる（readonlyが付いていない）" do
      category = create(:category)
      create(:question, category: category)

      get category_path(category)

      textarea = response.body[/<textarea[^>]*>/]
      expect(textarea).to include('data-memo-target="output"')
      expect(textarea).not_to include("readonly")
    end

    it "メモ欄の上に注意書きが表示される" do
      category = create(:category)
      create(:question, category: category)
      notice = "質問の回答を変えると、手で直した内容は消えます。通話中に書き足したいことは『そのほか』に入力してください。" \
               "言い回しを直すのは、回答がすべて決まってからにしてください。"

      get category_path(category)

      body = response.body
      expect(body).to include(notice)
      expect(body.index(notice)).to be < body.index("<textarea")
      expect(body).to include('aria-describedby="memo_notice"')
    end

    it "質問と選択肢がsort_orderの順に表示される" do
      category = create(:category)
      create(:question, category: category, content: "二番目の質問", sort_order: 2)
      question = create(:question, category: category, content: "一番目の質問", sort_order: 1)
      create(:choice, question: question, content: "二番目の選択肢", sort_order: 2)
      create(:choice, question: question, content: "一番目の選択肢", sort_order: 1)

      get category_path(category)

      body = response.body
      expect(body.index("一番目の質問")).to be < body.index("二番目の質問")
      expect(body.index("一番目の選択肢")).to be < body.index("二番目の選択肢")
    end
  end
end
