require "rails_helper"

RSpec.describe "Admin::Top", type: :request do
  describe "GET /admin" do
    context "ログインしていないとき" do
      it "ログイン画面へ移る" do
        get admin_root_path

        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログインしているとき" do
      before { sign_in_as(create(:user)) }

      it "管理画面トップが開き、ログアウトボタンがある" do
        get admin_root_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("管理画面")

        # button_to が作るフォーム。DELETE /session を送るログアウトボタンになっている
        form = Nokogiri::HTML(response.body).at_css(%(form[action="#{session_path}"]))
        expect(form).to be_present
        expect(form.at_css('input[name="_method"]')["value"]).to eq "delete"
        expect(form.at_css("button").text).to eq "ログアウト"
      end
    end
  end
end
