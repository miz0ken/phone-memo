require "rails_helper"

RSpec.describe "Admin::Choices", type: :request do
  let(:question) { create(:question, content: "ご用件", answer_type: :selection) }

  # 質問詳細の選択肢の表の各行から、選択肢・並び順の2列の文字を取り出す
  def choice_rows(body)
    Nokogiri::HTML(body).css("#choices tbody tr").map { |tr| tr.css("td").map { |td| td.text.strip } }
  end

  describe "POST /admin/questions/:question_id/choices（作成）" do
    let(:valid_params) { { choice: { content: "注文", sort_order: 1 } } }

    context "ログインしていないとき" do
      it "ログイン画面へ移り、選択肢は増えない" do
        expect { post admin_question_choices_path(question), params: valid_params }.not_to change(Choice, :count)

        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログインしているとき" do
      before { sign_in_as(create(:user)) }

      it "正しく入力すると保存され、質問詳細へ戻ってメッセージと作った選択肢が表示される" do
        expect { post admin_question_choices_path(question), params: valid_params }.to change(Choice, :count).by(1)

        expect(response).to redirect_to(admin_question_path(question))
        follow_redirect!
        expect(response.body).to include("選択肢を追加しました")
        expect(choice_rows(response.body)).to eq [ [ "注文", "1" ] ]
      end

      it "内容が空だと保存されず、422で日本語のエラーが出て、入力した並び順は残り、今ある選択肢だけが一覧に出る" do
        create(:choice, question: question, content: "見積もり", sort_order: 1)

        expect {
          post admin_question_choices_path(question), params: { choice: { content: "", sort_order: 7 } }
        }.not_to change(Choice, :count)

        expect(response).to have_http_status(:unprocessable_content)
        html = Nokogiri::HTML(response.body)
        expect(html.at_css("#error_explanation").text).to include("内容を入力してください")
        expect(html.at_css('#new_choice input[name="choice[sort_order]"]')["value"]).to eq "7"
        # 保存できなかった選択肢は、一覧に混ざらない
        expect(choice_rows(response.body)).to eq [ [ "見積もり", "1" ] ]
      end

      it "内容が51文字だと保存されず、日本語のエラーが出て、入力した内容は残る" do
        expect {
          post admin_question_choices_path(question), params: { choice: { content: "あ" * 51, sort_order: 1 } }
        }.not_to change(Choice, :count)

        expect(response).to have_http_status(:unprocessable_content)
        html = Nokogiri::HTML(response.body)
        expect(html.at_css("#error_explanation").text).to include("内容は50文字以内で入力してください")
        expect(html.at_css('#new_choice input[name="choice[content]"]')["value"]).to eq "あ" * 51
      end

      it "並び順が範囲の外だと保存されず、日本語のエラーが出る" do
        expect {
          post admin_question_choices_path(question), params: { choice: { content: "注文", sort_order: 10000 } }
        }.not_to change(Choice, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(Nokogiri::HTML(response.body).at_css("#error_explanation").text).to include("並び順は9999以下にしてください")
      end

      it "自由入力の質問には、フォームを使わずに送っても追加できない" do
        free_text_question = create(:question, answer_type: :free_text)

        expect {
          post admin_question_choices_path(free_text_question), params: valid_params
        }.not_to change(Choice, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("自由入力の質問には、選択肢を登録できません")
      end

      it "存在しない質問は404になり、選択肢は増えない" do
        expect { post admin_question_choices_path(question_id: 0), params: valid_params }.not_to change(Choice, :count)

        expect(response).to have_http_status(:not_found)
      end

      it "フォームに別の質問の question_id を混ぜて送っても、URL の質問の選択肢として作られる" do
        other_question = create(:question, answer_type: :selection)

        post admin_question_choices_path(question),
             params: { choice: { content: "注文", sort_order: 1, question_id: other_question.id } }

        expect(Choice.last.question).to eq question
        expect(other_question.choices).to be_empty
      end
    end
  end
end
