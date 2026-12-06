require "rails_helper"

RSpec.describe "Admin::Questions", type: :request do
  let(:category) { create(:category, title: "注文受付") }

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
        html = Nokogiri::HTML(response.body)
        expect(html.at_css("#notice").text).to eq "質問を追加しました"
        rows = html.css("#questions tbody tr").map { |tr| tr.css("td").map { |td| td.text.strip } }
        expect(rows).to eq [ [ "会社名", "自由入力", "必須", "2" ] ]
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
end
