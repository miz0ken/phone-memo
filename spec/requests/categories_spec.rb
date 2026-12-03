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

    it "ログインしていなくても開ける（ログイン画面へ移らない）" do
      category = create(:category)

      get category_path(category)

      expect(response).to have_http_status(:ok)
      expect(response).not_to redirect_to(new_session_path)
    end

    it "ログインしているときも、入力内容を送信するフォームはない（ログアウトボタンは置かない）" do
      sign_in_as(create(:user))
      category = create(:category)
      create(:question, category: category)

      get category_path(category)

      expect(response.body).not_to include("<form")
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

    describe "入力内容の扱いの表示" do
      let(:notice) { "この画面で入力した内容は、サーバーに送られず、保存もされません" }

      before do
        category = create(:category)
        create(:question, category: category, content: "会社名", answer_type: :free_text)
        get category_path(category)
      end

      it "サーバーに送らないことが、最初の入力欄より上に表示される" do
        body = response.body
        expect(body).to include(notice)
        expect(body.index(notice)).to be < body.index("<input")
      end

      it "入力内容を送信するフォームがない" do
        expect(response.body).not_to include("<form")
      end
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

    it "質問ごとに必須かどうかがHTMLに入っている" do
      category = create(:category)
      create(:question, category: category, content: "必須の選択", answer_type: :selection, required: true)
      create(:question, category: category, content: "任意の選択", answer_type: :selection, required: false)
      create(:question, category: category, content: "必須の自由入力", answer_type: :free_text, required: true)
      create(:question, category: category, content: "任意の自由入力", answer_type: :free_text, required: false)

      get category_path(category)

      body = response.body
      expect(body).to include('<fieldset data-memo-target="question" data-label="必須の選択" data-required="true">')
      expect(body).to include('<fieldset data-memo-target="question" data-label="任意の選択" data-required="false">')
      expect(body).to include('<div data-memo-target="question" data-label="必須の自由入力" data-required="true">')
      expect(body).to include('<div data-memo-target="question" data-label="任意の自由入力" data-required="false">')
    end

    describe "必須の質問の表示" do
      let(:category) { create(:category) }

      before do
        create(:question, category: category, content: "必須の選択", answer_type: :selection, required: true, sort_order: 1)
        create(:question, category: category, content: "必須の自由入力", answer_type: :free_text, required: true, sort_order: 2)
        create(:question, category: category, content: "任意の自由入力", answer_type: :free_text, required: false, sort_order: 3)
        get category_path(category)
      end

      it "必須のうち何項目に答えたかの表示があり、最初は0になっている" do
        progress = response.body[%r{<p[^>]*data-memo-target="progress"[^>]*>[^<]*</p>}]
        expect(progress).to include('role="status"', 'aria-live="polite"', "必須：0/2")
        expect(progress).not_to include('data-state="complete"')
      end

      it "数の表示は質問の一覧より上にある" do
        body = response.body
        expect(body.index('data-memo-target="progress"')).to be < body.index('data-memo-target="question"')
      end

      it "「必須」の印は必須の質問だけに付く" do
        body = response.body
        expect(body.scan(%r{>必須</span>}).size).to eq 2
        expect(body).to match(%r{<legend[^>]*>\s*必須の選択\s*<span[^>]*>必須</span>})
        expect(body).to match(%r{<label[^>]*>\s*必須の自由入力\s*<span[^>]*>必須</span>})
        expect(body).to match(%r{<label[^>]*>\s*任意の自由入力\s*</label>})
      end
    end

    it "必須の質問がないときは、最初から全部答えた表示になる" do
      category = create(:category)
      create(:question, category: category, required: false)

      get category_path(category)

      progress = response.body[%r{<p[^>]*data-memo-target="progress"[^>]*>[^<]*</p>}]
      expect(progress).to include('data-state="complete"', "必須：0/0 すべて聴取済み")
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

    describe "メモのコピー" do
      let(:category) { create(:category) }

      before do
        create(:question, category: category)
        get category_path(category)
      end

      it "メモ欄のまわりにコピー用のコントローラーが付いている" do
        expect(response.body).to match(/<section[^>]*id="memo"[^>]*data-controller="clipboard"/)
      end

      it "メモ欄はメモの組み立てとコピーの両方で使われる" do
        textarea = response.body[/<textarea[^>]*>/]
        expect(textarea).to include('data-memo-target="output"', 'data-clipboard-target="source"')
      end

      it "コピーボタンがあり、押してもどこにも送信されない" do
        button = response.body[%r{<button[^>]*>\s*メモをコピー\s*</button>}]
        expect(button).to be_present
        expect(button).to include('type="button"', 'data-action="clipboard#copy"')
        expect(response.body).not_to include("<form")
      end

      it "コピーの結果を表示する場所がある" do
        status = response.body[/<p[^>]*data-clipboard-target="status"[^>]*>/]
        expect(status).to include('role="status"', 'aria-live="polite"')
      end

      it "メモ欄・コピーボタン・結果の表示の順に並んでいる" do
        body = response.body
        textarea_at = body.index("<textarea")
        button_at = body.index("メモをコピー")
        status_at = body.index('data-clipboard-target="status"')

        expect(textarea_at).to be < button_at
        expect(button_at).to be < status_at
      end
    end

    describe "感想フォームへのリンク" do
      let(:form_url) { "https://forms.gle/Ubj4RBYUVqjKm4qJ6" }

      before do
        category = create(:category)
        create(:question, category: category)
        get category_path(category)
      end

      it "新しいタブで開くように表示される" do
        link = Nokogiri::HTML(response.body).at_css(%(a[href="#{form_url}"]))

        expect(link).to be_present
        expect(link.text).to eq "感想を送る（Googleフォーム）"
        expect(link["target"]).to eq "_blank"
        expect(link["rel"]).to eq "noopener"
      end

      it "入力やコピーの邪魔にならないよう、コピーボタンより下にある" do
        body = response.body
        expect(body.index("メモをコピー")).to be < body.index(form_url)
      end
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
