require "rails_helper"

RSpec.describe "StaticPages", type: :request do
  describe "GET /" do
    it "TOPページが表示される" do
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("電話伝言メモ")
    end

    it "ログインしていなくても開ける（ログイン画面へ移らない）" do
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response).not_to redirect_to(new_session_path)
    end

    context "公開中のサンプルがあるとき" do
      it "サンプル名のボタンが、聞き取り画面を新しいタブで開くリンクとして表示される" do
        category = create(:category, title: "折り返しの依頼")

        get root_path

        # ページにはGitHubのリンク（target="_blank"）もあるので、サンプルのリンクそのものを取り出して確かめる
        link = Nokogiri::HTML(response.body).at_css(%(a[href="#{category_path(category)}"]))

        expect(link).to be_present
        expect(link.text).to eq "折り返しの依頼"
        expect(link["target"]).to eq "_blank"
        expect(link["rel"]).to eq "noopener"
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

    describe "データの扱い" do
      before { get root_path }

      it "見出しが表示される" do
        expect(response.body).to include("データの扱い")
      end

      it "READMEの表と同じ内容が表示される（DBはデータベースと書く）" do
        expect(response.body).to include(
          "質問項目・選択肢", "サーバー（データベース）", "送る（管理者が登録）",
          "電話で聞いた内容（メモの文章・相手の名前や連絡先）", "利用者のブラウザ内だけ", "送らない・保存しない"
        )
        expect(response.body).not_to include("サーバー（DB）")
      end

      it "GitHubのリポジトリへのリンクが、新しいタブで開くように表示される" do
        link = Nokogiri::HTML(response.body).at_css('a[href="https://github.com/miz0ken/phone-memo"]')

        expect(link).to be_present
        expect(link["target"]).to eq "_blank"
        expect(link["rel"]).to eq "noopener"
      end

      it "共有文を貼ったあとの管理は、会社のルールに従うことが表示される" do
        expect(response.body).to include("コピーした共有文をチャットやメールに貼ったあとの管理は、ご利用の会社のルールに従ってください。")
      end
    end

    it "感想フォームへのリンクが、新しいタブで開くように表示される" do
      get root_path

      link = Nokogiri::HTML(response.body).at_css('a[href="https://forms.gle/Ubj4RBYUVqjKm4qJ6"]')

      expect(link).to be_present
      expect(link.text).to eq "感想を送る（Googleフォーム）"
      expect(link["target"]).to eq "_blank"
      expect(link["rel"]).to eq "noopener"
    end
  end
end
