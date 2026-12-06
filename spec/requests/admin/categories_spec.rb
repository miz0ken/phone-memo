require "rails_helper"

RSpec.describe "Admin::Categories", type: :request do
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

        rows = Nokogiri::HTML(response.body).css("tbody tr").map { |tr| tr.css("td").map { |td| td.text.strip } }
        expect(rows).to eq [
          [ "公開のサンプル", "公開", "1" ],
          [ "非公開のサンプル", "非公開", "2" ]
        ]
      end

      it "並び順（sort_order）の小さい順に並ぶ" do
        create(:category, title: "三番目", sort_order: 3)
        create(:category, title: "一番目", sort_order: 1)
        create(:category, title: "二番目", sort_order: 2)

        get admin_root_path

        rows = Nokogiri::HTML(response.body).css("tbody tr").map { |tr| tr.css("td").map { |td| td.text.strip } }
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
        html = Nokogiri::HTML(response.body)
        expect(html.at_css("#notice").text).to eq "サンプルを作成しました"
        expect(html.css("tbody tr td").map { |td| td.text.strip }).to eq [ "予約受付", "非公開", "2" ]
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
end
