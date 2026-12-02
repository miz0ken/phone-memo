require "rails_helper"

RSpec.describe "StaticPages", type: :request do
  describe "GET /" do
    it "TOPページが表示される" do
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("電話伝言メモ")
    end

    context "公開中のサンプルがあるとき" do
      it "サンプル名のボタンが、聞き取り画面を新しいタブで開くリンクとして表示される" do
        category = create(:category, title: "折り返しの依頼")

        get root_path

        expect(response.body).to include("折り返しの依頼")
        expect(response.body).to include(%(href="#{category_path(category)}"))
        expect(response.body).to include(%(target="_blank"))
        expect(response.body).to include(%(rel="noopener"))
        expect(response.body).not_to include("公開中のサンプルはありません")
      end

      it "非公開のサンプルは表示されない" do
        create(:category, title: "電話の取り次ぎ")
        hidden = create(:category, title: "非公開のサンプル", visibility: :unpublished)

        get root_path

        expect(response.body).to include("電話の取り次ぎ")
        expect(response.body).not_to include("非公開のサンプル")
        expect(response.body).not_to include(%(href="#{category_path(hidden)}"))
      end

      it "sort_orderの順に並ぶ" do
        create(:category, title: "三番目のサンプル", sort_order: 3)
        create(:category, title: "一番目のサンプル", sort_order: 1)
        create(:category, title: "二番目のサンプル", sort_order: 2)

        get root_path

        body = response.body
        expect(body.index("一番目のサンプル")).to be < body.index("二番目のサンプル")
        expect(body.index("二番目のサンプル")).to be < body.index("三番目のサンプル")
      end
    end

    context "公開中のサンプルが1つもないとき" do
      it "「公開中のサンプルはありません」と表示される" do
        create(:category, title: "非公開のサンプル", visibility: :unpublished)

        get root_path

        expect(response.body).to include("公開中のサンプルはありません")
        expect(response.body).not_to include("非公開のサンプル")
      end
    end
  end
end
