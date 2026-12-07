require "rails_helper"

RSpec.describe "Admin::Categories", type: :request do
  # 一覧の表の各行から、名前・公開状態・並び順の3列の文字を取り出す（4列目の「操作」は除く）
  def table_rows(body)
    Nokogiri::HTML(body).css("tbody tr").map { |tr| tr.css("td").first(3).map { |td| td.text.strip } }
  end

  describe "GET /admin（サンプル一覧）" do
    context "ログインしていないとき" do
      it "ログイン画面へ移る" do
        get admin_root_path

        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログインしているとき" do
      before { sign_in_as(create(:user)) }

      it "サンプル一覧が開き、見出しとログアウトボタンがある" do
        get admin_root_path

        expect(response).to have_http_status(:ok)
        html = Nokogiri::HTML(response.body)
        expect(html.at_css("h1").text).to eq "サンプル一覧"

        # button_to が作るフォーム。DELETE /session を送るログアウトボタンになっている
        form = html.at_css(%(form[action="#{session_path}"]))
        expect(form).to be_present
        expect(form.at_css('input[name="_method"]')["value"]).to eq "delete"
        expect(form.at_css("button").text).to eq "ログアウト"
      end

      it "非公開のサンプルも表示され、公開状態が日本語で出る" do
        create(:category, title: "公開のサンプル", visibility: :published, sort_order: 1)
        create(:category, title: "非公開のサンプル", visibility: :unpublished, sort_order: 2)

        get admin_root_path

        expect(table_rows(response.body)).to eq [
          [ "公開のサンプル", "公開", "1" ],
          [ "非公開のサンプル", "非公開", "2" ]
        ]
      end

      it "並び順（sort_order）の小さい順に並ぶ" do
        create(:category, title: "三番目", sort_order: 3)
        create(:category, title: "一番目", sort_order: 1)
        create(:category, title: "二番目", sort_order: 2)

        get admin_root_path

        rows = table_rows(response.body)
        expect(rows.map(&:first)).to eq %w[一番目 二番目 三番目]
        expect(rows.map(&:last)).to eq %w[1 2 3]
      end

      it "サンプルが1件もないときは、そのことが表示される" do
        get admin_root_path

        expect(response.body).to include("サンプルはまだありません")
        expect(Nokogiri::HTML(response.body).at_css("table")).to be_nil
      end

      it "作成フォームへのリンクがある" do
        get admin_root_path

        link = Nokogiri::HTML(response.body).at_css(%(a[href="#{new_admin_category_path}"]))
        expect(link.text).to eq "新しいサンプルを作る"
      end

      it "各行のサンプル名が、そのサンプルの詳細ページへのリンクになっている" do
        first = create(:category, title: "注文受付", sort_order: 1)
        second = create(:category, title: "予約受付", visibility: :unpublished, sort_order: 2)

        get admin_root_path

        html = Nokogiri::HTML(response.body)
        [ first, second ].each do |category|
          link = html.at_css(%(tbody a[href="#{admin_category_path(category)}"]))
          expect(link.text.strip).to eq category.title
        end
      end

      it "各行に、そのサンプルの編集フォームへの「編集」リンクがある" do
        first = create(:category, title: "注文受付", sort_order: 1)
        second = create(:category, title: "予約受付", visibility: :unpublished, sort_order: 2)

        get admin_root_path

        html = Nokogiri::HTML(response.body)
        [ first, second ].each do |category|
          link = html.at_css(%(a[href="#{edit_admin_category_path(category)}"]))
          # 画面に見えるのは「編集」。読み上げでは、画面に出ない部分も合わせて「〇〇を編集」になる
          expect(link.text.strip).to eq "#{category.title}を編集"
          expect(link.at_css(".sr-only").text).to eq "#{category.title}を"
        end
      end

      it "各行に、そのサンプルを消す削除ボタンがあり、送る前に確認メッセージが出る" do
        category = create(:category, title: "注文受付")

        get admin_root_path

        # button_to が作るフォーム。DELETE /admin/categories/:id を送る
        form = Nokogiri::HTML(response.body).at_css(%(form[action="#{admin_category_path(category)}"]))
        expect(form).to be_present
        expect(form.at_css('input[name="_method"]')["value"]).to eq "delete"
        expect(form["data-turbo-confirm"]).to eq "『注文受付』を削除します。中の質問と選択肢もすべて消えます。よろしいですか？"

        # 画面に見えるのは「削除」。読み上げでは「注文受付を削除」になる
        button = form.at_css("button")
        expect(button.text.strip).to eq "注文受付を削除"
        expect(button.at_css(".sr-only").text).to eq "注文受付を"
      end
    end
  end

  describe "GET /admin/categories/:id（詳細）" do
    let(:category) { create(:category, title: "注文受付", visibility: :published, sort_order: 3) }

    # 質問の表の各行から、質問名・種類・必須・並び順の4列の文字を取り出す（5列目の「操作」は除く）
    def question_rows(body)
      Nokogiri::HTML(body).css("#questions tbody tr").map { |tr| tr.css("td").first(4).map { |td| td.text.strip } }
    end

    context "ログインしていないとき" do
      it "ログイン画面へ移る" do
        get admin_category_path(category)

        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログインしているとき" do
      before { sign_in_as(create(:user)) }

      it "タイトル・公開状態・並び順と、「編集」リンク・削除ボタン・一覧へ戻るリンクがある" do
        get admin_category_path(category)

        expect(response).to have_http_status(:ok)
        html = Nokogiri::HTML(response.body)
        expect(html.at_css("h1").text).to eq "注文受付"
        expect(html.at_css("#category_visibility").text).to eq "公開"
        expect(html.at_css("#category_sort_order").text).to eq "3"

        expect(html.at_css(%(a[href="#{edit_admin_category_path(category)}"])).text.strip).to eq "注文受付を編集"

        form = html.at_css(%(form[action="#{admin_category_path(category)}"]))
        expect(form.at_css('input[name="_method"]')["value"]).to eq "delete"
        expect(form["data-turbo-confirm"]).to eq "『注文受付』を削除します。中の質問と選択肢もすべて消えます。よろしいですか？"

        expect(html.at_css(%(a[href="#{admin_root_path}"])).text).to eq "サンプル一覧へ戻る"
      end

      it "非公開のサンプルも開け、「非公開」と出る" do
        hidden = create(:category, visibility: :unpublished)

        get admin_category_path(hidden)

        expect(response).to have_http_status(:ok)
        expect(Nokogiri::HTML(response.body).at_css("#category_visibility").text).to eq "非公開"
      end

      it "質問が並び順で出て、種類と必須が日本語で出る" do
        create(:question, category: category, content: "会社名", answer_type: :free_text, required: true, sort_order: 2)
        create(:question, category: category, content: "そのほか", answer_type: :free_text, required: false, sort_order: 3)
        create(:question, category: category, content: "取引先の区分", answer_type: :selection, required: true, sort_order: 1)

        get admin_category_path(category)

        expect(question_rows(response.body)).to eq [
          [ "取引先の区分", "選択式", "必須", "1" ],
          [ "会社名", "自由入力", "必須", "2" ],
          [ "そのほか", "自由入力", "任意", "3" ]
        ]
        expect(response.body).not_to include("質問はまだありません")
      end

      it "別のサンプルの質問は出ない" do
        create(:question, category: category, content: "会社名")
        create(:question, content: "別のサンプルの質問")

        get admin_category_path(category)

        expect(question_rows(response.body).map(&:first)).to eq [ "会社名" ]
      end

      it "質問の表の質問名が、その質問の詳細へのリンクになっている" do
        question = create(:question, category: category, content: "会社名")

        get admin_category_path(category)

        link = Nokogiri::HTML(response.body).at_css(%(#questions a[href="#{admin_question_path(question)}"]))
        expect(link.text.strip).to eq "会社名"
      end

      it "質問の表の各行に、その質問の編集フォームへの「編集」リンクがある" do
        question = create(:question, category: category, content: "会社名")

        get admin_category_path(category)

        link = Nokogiri::HTML(response.body).at_css(%(#questions a[href="#{edit_admin_question_path(question)}"]))
        # 画面に見えるのは「編集」。読み上げでは「会社名を編集」になる
        expect(link.text.strip).to eq "会社名を編集"
        expect(link.at_css(".sr-only").text).to eq "会社名を"
      end

      it "質問の表の各行に、その質問を消す削除ボタンがあり、送る前に確認メッセージが出る" do
        question = create(:question, category: category, content: "会社名")

        get admin_category_path(category)

        # button_to が作るフォーム。DELETE /admin/questions/:id を送る
        form = Nokogiri::HTML(response.body).at_css(%(#questions form[action="#{admin_question_path(question)}"]))
        expect(form).to be_present
        expect(form.at_css('input[name="_method"]')["value"]).to eq "delete"
        expect(form["data-turbo-confirm"]).to eq "『会社名』を削除します。この質問の選択肢もすべて消えます。よろしいですか？"

        # 画面に見えるのは「削除」。読み上げでは「会社名を削除」になる
        button = form.at_css("button")
        expect(button.text.strip).to eq "会社名を削除"
        expect(button.at_css(".sr-only").text).to eq "会社名を"
      end

      it "そのサンプルの質問の作成フォームへの「質問を追加」リンクがある（質問が0件のときも出る）" do
        get admin_category_path(category)

        link = Nokogiri::HTML(response.body).at_css(%(a[href="#{new_admin_category_question_path(category)}"]))
        expect(link.text).to eq "質問を追加"
      end

      it "質問が1つもないときは「質問はまだありません」と出て、表はない" do
        get admin_category_path(category)

        expect(response.body).to include("質問はまだありません")
        expect(Nokogiri::HTML(response.body).at_css("#questions")).to be_nil
      end

      it "存在しないIDは404になる" do
        get admin_category_path(id: 0)

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "GET /admin/categories/new（作成フォーム）" do
    context "ログインしていないとき" do
      it "ログイン画面へ移る" do
        get new_admin_category_path

        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログインしているとき" do
      before { sign_in_as(create(:user)) }

      it "タイトル・公開状態・並び順の欄があり、初めから「公開」が選ばれている" do
        get new_admin_category_path

        expect(response).to have_http_status(:ok)
        html = Nokogiri::HTML(response.body)
        expect(html.at_css("h1").text).to eq "新しいサンプルを作る"
        expect(html.at_css(%(form[action="#{admin_categories_path}"]))).to be_present
        expect(html.at_css('input[name="category[title]"]')).to be_present
        expect(html.at_css('input[name="category[sort_order]"]')).to be_present
        expect(html.at_css('input[name="category[visibility]"][value="published"]')["checked"]).to eq "checked"
        expect(html.at_css('input[name="category[visibility]"][value="unpublished"]')["checked"]).to be_nil
      end

      it "並び順には、いちばん大きい並び順の次の数が入っている" do
        create(:category, sort_order: 5)

        get new_admin_category_path

        expect(Nokogiri::HTML(response.body).at_css('input[name="category[sort_order]"]')["value"]).to eq "6"
      end
    end
  end

  describe "POST /admin/categories（作成）" do
    let(:valid_params) { { category: { title: "予約受付", visibility: "unpublished", sort_order: 2 } } }

    context "ログインしていないとき" do
      it "ログイン画面へ移り、サンプルは増えない" do
        expect { post admin_categories_path, params: valid_params }.not_to change(Category, :count)

        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログインしているとき" do
      before { sign_in_as(create(:user)) }

      it "正しく入力すると保存され、一覧へ戻ってメッセージと作ったサンプルが表示される" do
        expect { post admin_categories_path, params: valid_params }.to change(Category, :count).by(1)

        category = Category.last
        expect(category).to have_attributes(title: "予約受付", visibility: "unpublished", sort_order: 2)
        expect(response).to redirect_to(admin_root_path)

        follow_redirect!
        expect(Nokogiri::HTML(response.body).at_css("#notice").text).to eq "サンプルを作成しました"
        expect(table_rows(response.body)).to eq [ [ "予約受付", "非公開", "2" ] ]
      end

      it "タイトルが空だと保存されず、日本語のエラーが出て、入力した内容は残る" do
        params = { category: { title: "", visibility: "unpublished", sort_order: 7 } }

        expect { post admin_categories_path, params: params }.not_to change(Category, :count)

        expect(response).to have_http_status(:unprocessable_content)
        html = Nokogiri::HTML(response.body)
        expect(html.at_css("#error_explanation").text).to include("タイトルを入力してください")
        expect(html.at_css('input[name="category[sort_order]"]')["value"]).to eq "7"
        expect(html.at_css('input[name="category[visibility]"][value="unpublished"]')["checked"]).to eq "checked"
      end

      it "並び順が数字でないと保存されず、エラーが出る" do
        params = { category: { title: "予約受付", visibility: "published", sort_order: "abc" } }

        expect { post admin_categories_path, params: params }.not_to change(Category, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(Nokogiri::HTML(response.body).at_css("#error_explanation").text).to include("並び順は数字で入力してください")
      end
    end
  end

  describe "GET /admin/categories/:id/edit（編集フォーム）" do
    let(:category) { create(:category, title: "注文受付", visibility: :published, sort_order: 3) }

    context "ログインしていないとき" do
      it "ログイン画面へ移る" do
        get edit_admin_category_path(category)

        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログインしているとき" do
      before { sign_in_as(create(:user)) }

      it "今の値が入ったフォームが開き、送り先は更新（PATCH）になっている" do
        get edit_admin_category_path(category)

        expect(response).to have_http_status(:ok)
        html = Nokogiri::HTML(response.body)
        expect(html.at_css("h1").text).to eq "サンプルを編集する"

        form = html.at_css(%(form[action="#{admin_category_path(category)}"]))
        expect(form).to be_present
        expect(form.at_css('input[name="_method"]')["value"]).to eq "patch"
        expect(form.at_css('input[name="category[title]"]')["value"]).to eq "注文受付"
        expect(form.at_css('input[name="category[sort_order]"]')["value"]).to eq "3"
        expect(form.at_css('input[name="category[visibility]"][value="published"]')["checked"]).to eq "checked"
      end

      it "非公開のサンプルも開ける" do
        hidden = create(:category, visibility: :unpublished)

        get edit_admin_category_path(hidden)

        expect(response).to have_http_status(:ok)
        expect(Nokogiri::HTML(response.body).at_css('input[name="category[visibility]"][value="unpublished"]')["checked"]).to eq "checked"
      end

      it "存在しないIDは404になる" do
        get edit_admin_category_path(id: 0)

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "PATCH /admin/categories/:id（更新）" do
    let!(:category) { create(:category, title: "注文受付", visibility: :published, sort_order: 3) }
    let(:valid_params) { { category: { title: "予約受付", visibility: "published", sort_order: 5 } } }

    context "ログインしていないとき" do
      it "ログイン画面へ移り、データは変わらない" do
        patch admin_category_path(category), params: valid_params

        expect(response).to redirect_to(new_session_path)
        expect(category.reload).to have_attributes(title: "注文受付", sort_order: 3)
      end
    end

    context "ログインしているとき" do
      before { sign_in_as(create(:user)) }

      it "正しく入力すると更新され、一覧へ戻ってメッセージと新しい内容が表示される" do
        patch admin_category_path(category), params: valid_params

        expect(category.reload).to have_attributes(title: "予約受付", visibility: "published", sort_order: 5)
        expect(response).to redirect_to(admin_root_path)

        follow_redirect!
        expect(Nokogiri::HTML(response.body).at_css("#notice").text).to eq "サンプルを更新しました"
        expect(table_rows(response.body)).to eq [ [ "予約受付", "公開", "5" ] ]
      end

      it "タイトルが空だと更新されず、日本語のエラーが出て、入力した内容は残る" do
        params = { category: { title: "", visibility: "unpublished", sort_order: 8 } }

        patch admin_category_path(category), params: params

        expect(response).to have_http_status(:unprocessable_content)
        expect(category.reload).to have_attributes(title: "注文受付", visibility: "published", sort_order: 3)

        html = Nokogiri::HTML(response.body)
        expect(html.at_css("#error_explanation").text).to include("タイトルを入力してください")
        expect(html.at_css('input[name="category[title]"]')["value"]).to be_blank
        expect(html.at_css('input[name="category[sort_order]"]')["value"]).to eq "8"
        expect(html.at_css('input[name="category[visibility]"][value="unpublished"]')["checked"]).to eq "checked"
      end

      it "存在しないIDは404になる" do
        patch admin_category_path(id: 0), params: valid_params

        expect(response).to have_http_status(:not_found)
      end

      it "公開から非公開に変えると、TOPのボタンが消え、聞き取り画面も開けなくなる" do
        # 変える前は、TOPにボタンがある
        get root_path
        expect(response.body).to include(%(href="#{category_path(category)}"))

        patch admin_category_path(category), params: { category: { title: "注文受付", visibility: "unpublished", sort_order: 3 } }
        expect(category.reload).to be_unpublished

        get root_path
        expect(response.body).not_to include("注文受付")
        expect(response.body).not_to include(%(href="#{category_path(category)}"))

        get category_path(category)
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "DELETE /admin/categories/:id（削除）" do
    let!(:category) { create(:category, title: "注文受付", sort_order: 1) }
    let!(:question) { create(:question, category: category) }
    let!(:choice) { create(:choice, question: question) }

    context "ログインしていないとき" do
      it "ログイン画面へ移り、サンプル・質問・選択肢は消えない" do
        delete admin_category_path(category)

        expect(response).to redirect_to(new_session_path)
        expect(Category.exists?(category.id)).to be true
        expect(Question.exists?(question.id)).to be true
        expect(Choice.exists?(choice.id)).to be true
      end
    end

    context "ログインしているとき" do
      before { sign_in_as(create(:user)) }

      it "サンプルと中の質問・選択肢が消え、一覧へ戻ってメッセージが出る" do
        create(:category, title: "予約受付", sort_order: 2)

        expect { delete admin_category_path(category) }
          .to change(Category, :count).by(-1)
          .and change(Question, :count).by(-1)
          .and change(Choice, :count).by(-1)

        # 303 で一覧へ戻る。Turbo は移った先を GET で開く
        expect(response).to have_http_status(:see_other)
        expect(response).to redirect_to(admin_root_path)

        follow_redirect!
        expect(Nokogiri::HTML(response.body).at_css("#notice").text).to eq "サンプルを削除しました"
        expect(table_rows(response.body)).to eq [ [ "予約受付", "公開", "2" ] ]
      end

      it "存在しないIDは404になる" do
        expect { delete admin_category_path(id: 0) }.not_to change(Category, :count)

        expect(response).to have_http_status(:not_found)
      end

      it "公開中のサンプルを消すと、TOPのボタンが消え、聞き取り画面も開けなくなる" do
        # 消す前は、TOPにボタンがある
        get root_path
        expect(response.body).to include(%(href="#{category_path(category)}"))

        delete admin_category_path(category)

        get root_path
        expect(response.body).not_to include("注文受付")
        expect(response.body).not_to include(%(href="#{category_path(category)}"))

        get category_path(category)
        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
