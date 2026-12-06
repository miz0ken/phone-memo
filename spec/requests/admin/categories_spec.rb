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
    end
  end
end
