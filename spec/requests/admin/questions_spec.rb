require "rails_helper"

RSpec.describe "Admin::Questions", type: :request do
  let(:category) { create(:category, title: "注文受付") }

  # サンプル詳細の質問の表の各行から、質問名・種類・必須・並び順の4列の文字を取り出す（5列目の「操作」は除く）
  def question_rows(body)
    Nokogiri::HTML(body).css("#questions tbody tr").map { |tr| tr.css("td").first(4).map { |td| td.text.strip } }
  end

  describe "GET /admin/categories/:category_id/questions/new（作成フォーム）" do
    context "ログインしていないとき" do
      it "ログイン画面へ移る" do
        get new_admin_category_question_path(category)

        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログインしているとき" do
      before { sign_in_as(create(:user)) }

      it "4つの欄があり、選択式が選ばれ、必須にはチェックがなく、並び順にそのサンプルの最大＋1が入っている" do
        create(:question, category: category, sort_order: 4)
        create(:question, sort_order: 30) # 別のサンプルの質問は数えない

        get new_admin_category_question_path(category)

        expect(response).to have_http_status(:ok)
        html = Nokogiri::HTML(response.body)
        expect(html.at_css("h1").text).to eq "質問を追加する"
        expect(html.at_css("#category_title").text).to eq "サンプル：注文受付"

        form = html.at_css(%(form[action="#{admin_category_questions_path(category)}"]))
        expect(form).to be_present
        expect(form.at_css('input[name="question[content]"]')).to be_present
        expect(form.at_css('input[name="question[answer_type]"][value="selection"]')["checked"]).to eq "checked"
        expect(form.at_css('input[name="question[answer_type]"][value="free_text"]')["checked"]).to be_nil
        expect(form.at_css('input[type="checkbox"][name="question[required]"]')["checked"]).to be_nil
        expect(form.at_css('input[name="question[sort_order]"]')["value"]).to eq "5"
      end

      it "存在しないサンプルは404になる" do
        get new_admin_category_question_path(category_id: 0)

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "POST /admin/categories/:category_id/questions（作成）" do
    let(:valid_params) do
      { question: { content: "会社名", answer_type: "free_text", required: "1", sort_order: 2 } }
    end

    context "ログインしていないとき" do
      it "ログイン画面へ移り、質問は増えない" do
        expect { post admin_category_questions_path(category), params: valid_params }.not_to change(Question, :count)

        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログインしているとき" do
      before { sign_in_as(create(:user)) }

      it "正しく入力すると保存され、サンプル詳細へ戻ってメッセージと作った質問が表示される" do
        expect { post admin_category_questions_path(category), params: valid_params }.to change(Question, :count).by(1)

        question = Question.last
        expect(question).to have_attributes(category: category, content: "会社名", answer_type: "free_text", required: true, sort_order: 2)
        expect(response).to redirect_to(admin_category_path(category))

        follow_redirect!
        expect(Nokogiri::HTML(response.body).at_css("#notice").text).to eq "質問を追加しました"
        expect(question_rows(response.body)).to eq [ [ "会社名", "自由入力", "必須", "2" ] ]
      end

      it "必須のチェックを外して送ると、任意で保存される" do
        params = { question: { content: "そのほか", answer_type: "free_text", required: "0", sort_order: 1 } }

        post admin_category_questions_path(category), params: params

        expect(Question.last.required).to be false
      end

      it "質問文が空だと保存されず、日本語のエラーが出て、入力した内容は残る" do
        params = { question: { content: "", answer_type: "free_text", required: "1", sort_order: 7 } }

        expect { post admin_category_questions_path(category), params: params }.not_to change(Question, :count)

        expect(response).to have_http_status(:unprocessable_content)
        html = Nokogiri::HTML(response.body)
        expect(html.at_css("#error_explanation").text).to include("質問文を入力してください")
        expect(html.at_css('input[name="question[answer_type]"][value="free_text"]')["checked"]).to eq "checked"
        expect(html.at_css('input[type="checkbox"][name="question[required]"]')["checked"]).to eq "checked"
        expect(html.at_css('input[name="question[sort_order]"]')["value"]).to eq "7"
        # 出し直したフォームも、同じサンプルへ送る
        expect(html.at_css(%(form[action="#{admin_category_questions_path(category)}"]))).to be_present
      end

      it "並び順が範囲の外だと保存されず、日本語のエラーが出る" do
        params = { question: { content: "会社名", answer_type: "selection", required: "0", sort_order: 0 } }

        expect { post admin_category_questions_path(category), params: params }.not_to change(Question, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(Nokogiri::HTML(response.body).at_css("#error_explanation").text).to include("並び順は1以上にしてください")
      end

      it "存在しないサンプルは404になり、質問は増えない" do
        expect { post admin_category_questions_path(category_id: 0), params: valid_params }.not_to change(Question, :count)

        expect(response).to have_http_status(:not_found)
      end

      it "フォームに別のサンプルの category_id を混ぜて送っても、URL のサンプルの質問として作られる" do
        other = create(:category)
        params = { question: valid_params[:question].merge(category_id: other.id) }

        post admin_category_questions_path(category), params: params

        expect(Question.last.category).to eq category
        expect(other.questions).to be_empty
      end
    end
  end

  describe "GET /admin/questions/:id（詳細）" do
    let(:question) do
      create(:question, category: category, content: "ご用件", answer_type: :selection, required: true, sort_order: 3)
    end

    # 選択肢の表の各行から、選択肢・並び順の2列の文字を取り出す（3列目の「操作」は除く）
    def choice_rows(body)
      Nokogiri::HTML(body).css("#choices tbody tr").map { |tr| tr.css("td").first(2).map { |td| td.text.strip } }
    end

    context "ログインしていないとき" do
      it "ログイン画面へ移る" do
        get admin_question_path(question)

        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログインしているとき" do
      before { sign_in_as(create(:user)) }

      it "質問文・サンプル・種類・必須・並び順と、編集リンク・削除ボタン・サンプル詳細へ戻るリンクが出る" do
        get admin_question_path(question)

        expect(response).to have_http_status(:ok)
        html = Nokogiri::HTML(response.body)
        expect(html.at_css("h1").text).to eq "ご用件"
        expect(html.at_css("#question_category").text).to eq "注文受付"
        expect(html.at_css("#question_answer_type").text).to eq "選択式"
        expect(html.at_css("#question_required").text).to eq "必須"
        expect(html.at_css("#question_sort_order").text).to eq "3"

        expect(html.at_css(%(a[href="#{edit_admin_question_path(question)}"])).text.strip).to eq "ご用件を編集"
        delete_form = html.at_css(%(form[action="#{admin_question_path(question)}"]))
        expect(delete_form.at_css('input[name="_method"]')["value"]).to eq "delete"

        expect(html.at_css(%(a[href="#{admin_category_path(category)}"])).text).to eq "サンプル詳細へ戻る"
      end

      it "選択肢が並び順で出て、並び順が同じなら作った順に並び、ほかの質問の選択肢は出ない" do
        create(:choice, question: question, content: "見積もり", sort_order: 2)
        create(:choice, question: question, content: "注文", sort_order: 1)
        create(:choice, question: question, content: "問い合わせ", sort_order: 2)
        create(:choice, content: "別の質問の選択肢", sort_order: 1)

        get admin_question_path(question)

        expect(choice_rows(response.body)).to eq [ [ "注文", "1" ], [ "見積もり", "2" ], [ "問い合わせ", "2" ] ]
      end

      it "選択肢の表の各行に、その選択肢を消す削除ボタンがあり、送る前に確認メッセージが出る" do
        choice = create(:choice, question: question, content: "注文")

        get admin_question_path(question)

        # button_to が作るフォーム。DELETE /admin/choices/:id を送る
        form = Nokogiri::HTML(response.body).at_css(%(#choices form[action="#{admin_choice_path(choice)}"]))
        expect(form).to be_present
        expect(form.at_css('input[name="_method"]')["value"]).to eq "delete"
        expect(form["data-turbo-confirm"]).to eq "『注文』を削除します。よろしいですか？"

        # 画面に見えるのは「削除」。読み上げでは「注文を削除」になる
        button = form.at_css("button")
        expect(button.text.strip).to eq "注文を削除"
        expect(button.at_css(".sr-only").text).to eq "注文を"
      end

      it "選択式なら、選択肢の追加の欄が出る" do
        create(:choice, question: question)

        get admin_question_path(question)

        expect(Nokogiri::HTML(response.body).at_css("#new_choice h3").text).to eq "選択肢を追加"
      end

      it "追加の欄には、選択肢の保存へ送るフォームがあり、並び順にその質問の選択肢の最大＋1が入っている" do
        create(:choice, question: question, sort_order: 4)
        create(:choice, sort_order: 30) # 別の質問の選択肢は数えない

        get admin_question_path(question)

        form = Nokogiri::HTML(response.body).at_css(%(#new_choice form[action="#{admin_question_choices_path(question)}"]))
        expect(form).to be_present
        expect(form["method"]).to eq "post"
        expect(form.at_css('input[name="choice[content]"]')["value"]).to be_nil
        expect(form.at_css('input[name="choice[sort_order]"]')["value"]).to eq "5"
      end

      it "選択式で選択肢が0個なら、まだないことが出て、表はなく、追加の欄は出る" do
        get admin_question_path(question)

        html = Nokogiri::HTML(response.body)
        expect(response.body).to include("選択肢がまだありません。選択肢がないと、聞き取り画面で選べません")
        expect(html.at_css("#choices")).to be_nil
        expect(html.at_css("#new_choice")).to be_present
      end

      it "自由入力なら、登録できないことが出て、選択肢の表も追加の欄も出ない" do
        free_text_question = create(:question, category: category, answer_type: :free_text)

        get admin_question_path(free_text_question)

        html = Nokogiri::HTML(response.body)
        expect(response.body).to include("自由入力の質問には、選択肢を登録できません")
        expect(response.body).not_to include("選択肢がまだありません")
        expect(html.at_css("#choices")).to be_nil
        expect(html.at_css("#new_choice")).to be_nil
      end

      it "存在しないIDは404になる" do
        get admin_question_path(id: 0)

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "GET /admin/questions/:id/edit（編集フォーム）" do
    let(:question) do
      create(:question, category: category, content: "会社名", answer_type: :free_text, required: true, sort_order: 3)
    end

    context "ログインしていないとき" do
      it "ログイン画面へ移る" do
        get edit_admin_question_path(question)

        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログインしているとき" do
      before { sign_in_as(create(:user)) }

      it "今の値が入ったフォームが開き、送り先は更新（PATCH）になっている" do
        get edit_admin_question_path(question)

        expect(response).to have_http_status(:ok)
        html = Nokogiri::HTML(response.body)
        expect(html.at_css("h1").text).to eq "質問を編集する"
        expect(html.at_css("#category_title").text).to eq "サンプル：注文受付"

        form = html.at_css(%(form[action="#{admin_question_path(question)}"]))
        expect(form).to be_present
        expect(form.at_css('input[name="_method"]')["value"]).to eq "patch"
        expect(form.at_css('input[name="question[content]"]')["value"]).to eq "会社名"
        expect(form.at_css('input[name="question[answer_type]"][value="free_text"]')["checked"]).to eq "checked"
        expect(form.at_css('input[type="checkbox"][name="question[required]"]')["checked"]).to eq "checked"
        expect(form.at_css('input[name="question[sort_order]"]')["value"]).to eq "3"

        expect(html.at_css(%(a[href="#{admin_category_path(category)}"])).text).to eq "サンプル詳細へ戻る"
      end

      it "存在しないIDは404になる" do
        get edit_admin_question_path(id: 0)

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "PATCH /admin/questions/:id（更新）" do
    let!(:question) do
      create(:question, category: category, content: "会社名", answer_type: :selection, required: true, sort_order: 3)
    end
    let(:valid_params) do
      { question: { content: "ご担当者名", answer_type: "selection", required: "0", sort_order: 5 } }
    end

    context "ログインしていないとき" do
      it "ログイン画面へ移り、データは変わらない" do
        patch admin_question_path(question), params: valid_params

        expect(response).to redirect_to(new_session_path)
        expect(question.reload).to have_attributes(content: "会社名", required: true, sort_order: 3)
      end
    end

    context "ログインしているとき" do
      before { sign_in_as(create(:user)) }

      it "正しく入力すると更新され、その質問のサンプル詳細へ戻ってメッセージと新しい内容が表示される" do
        patch admin_question_path(question), params: valid_params

        expect(question.reload).to have_attributes(content: "ご担当者名", answer_type: "selection", required: false, sort_order: 5)
        expect(response).to redirect_to(admin_category_path(category))

        follow_redirect!
        expect(Nokogiri::HTML(response.body).at_css("#notice").text).to eq "質問を更新しました"
        expect(question_rows(response.body)).to eq [ [ "ご担当者名", "選択式", "任意", "5" ] ]
      end

      it "質問文が空だと更新されず、日本語のエラーが出て、入力した内容は残る" do
        params = { question: { content: "", answer_type: "free_text", required: "0", sort_order: 8 } }

        patch admin_question_path(question), params: params

        expect(response).to have_http_status(:unprocessable_content)
        expect(question.reload).to have_attributes(content: "会社名", answer_type: "selection", required: true, sort_order: 3)

        html = Nokogiri::HTML(response.body)
        expect(html.at_css("#error_explanation").text).to include("質問文を入力してください")
        expect(html.at_css('input[name="question[content]"]')["value"]).to be_blank
        expect(html.at_css('input[name="question[answer_type]"][value="free_text"]')["checked"]).to eq "checked"
        expect(html.at_css('input[type="checkbox"][name="question[required]"]')["checked"]).to be_nil
        expect(html.at_css('input[name="question[sort_order]"]')["value"]).to eq "8"
        # 出し直したフォームも、同じ質問の更新へ送る
        expect(html.at_css(%(form[action="#{admin_question_path(question)}"]))).to be_present
      end

      it "選択肢が残っている質問を自由入力に変えると、エラーが出て、種類も選択肢も変わらない" do
        choice = create(:choice, question: question)
        params = { question: { content: "会社名", answer_type: "free_text", required: "1", sort_order: 3 } }

        patch admin_question_path(question), params: params

        expect(response).to have_http_status(:unprocessable_content)
        expect(Nokogiri::HTML(response.body).at_css("#error_explanation").text)
          .to include("種類は選択肢が残っているため、自由入力に変更できません")
        expect(question.reload).to be_selection
        expect(Choice.exists?(choice.id)).to be true
      end

      it "自由入力の質問は、選択式に変えられる" do
        question.update!(answer_type: :free_text)
        params = { question: { content: "会社名", answer_type: "selection", required: "1", sort_order: 3 } }

        patch admin_question_path(question), params: params

        expect(response).to redirect_to(admin_category_path(category))
        expect(question.reload).to be_selection
      end

      it "フォームに別のサンプルの category_id を混ぜて送っても、質問のサンプルは変わらない" do
        other = create(:category)
        params = { question: valid_params[:question].merge(category_id: other.id) }

        patch admin_question_path(question), params: params

        expect(question.reload.category).to eq category
      end

      it "存在しないIDは404になる" do
        patch admin_question_path(id: 0), params: valid_params

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "DELETE /admin/questions/:id（削除）" do
    let!(:question) { create(:question, category: category, content: "取引先の区分", answer_type: :selection, required: true, sort_order: 1) }
    let!(:choice) { create(:choice, question: question, content: "新規") }
    let!(:other_question) { create(:question, category: category, content: "会社名", answer_type: :selection, required: true, sort_order: 2) }
    let!(:other_choice) { create(:choice, question: other_question, content: "株式会社") }

    context "ログインしていないとき" do
      it "ログイン画面へ移り、質問も選択肢も消えない" do
        delete admin_question_path(question)

        expect(response).to redirect_to(new_session_path)
        expect(Question.exists?(question.id)).to be true
        expect(Choice.exists?(choice.id)).to be true
      end
    end

    context "ログインしているとき" do
      before { sign_in_as(create(:user)) }

      it "質問とその選択肢が消え、ほかの質問は残り、その質問のサンプル詳細へ戻ってメッセージが出る" do
        expect { delete admin_question_path(question) }
          .to change(Question, :count).by(-1)
          .and change(Choice, :count).by(-1)

        expect(Question.exists?(question.id)).to be false
        expect(Choice.exists?(choice.id)).to be false
        expect(Question.exists?(other_question.id)).to be true
        expect(Choice.exists?(other_choice.id)).to be true

        # 303 でサンプル詳細へ戻る。Turbo は移った先を GET で開く
        expect(response).to have_http_status(:see_other)
        expect(response).to redirect_to(admin_category_path(category))

        follow_redirect!
        expect(Nokogiri::HTML(response.body).at_css("#notice").text).to eq "質問を削除しました"
        expect(question_rows(response.body)).to eq [ [ "会社名", "選択式", "必須", "2" ] ]
      end

      it "存在しないIDは404になり、何も消えない" do
        expect { delete admin_question_path(id: 0) }.not_to change(Question, :count)

        expect(response).to have_http_status(:not_found)
      end

      it "消した質問は、聞き取り画面からも消える" do
        # 消す前は、聞き取り画面に質問と選択肢が出ている
        get category_path(category)
        expect(response.body).to include("取引先の区分", "新規")

        delete admin_question_path(question)

        get category_path(category)
        expect(response).to have_http_status(:ok)
        expect(response.body).not_to include("取引先の区分")
        expect(response.body).not_to include("新規")
        expect(response.body).to include("会社名", "株式会社")
      end
    end
  end
end
