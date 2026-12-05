require "rails_helper"

RSpec.describe "db/seeds.rb" do
  # seed を実行し、画面に出したメッセージを文字列で返す
  # （テストの結果表示にメッセージが混ざらないよう、出力を横取りする）
  def run_seed
    original_stdout = $stdout
    $stdout = StringIO.new
    Rails.application.load_seed
    $stdout.string
  ensure
    $stdout = original_stdout
  end

  # 環境変数 ADMIN_EMAIL / ADMIN_PASSWORD の値を、テストの中だけ差しかえる
  # （それ以外の環境変数は本物の値を返す）
  def stub_admin_env(email:, password:)
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("ADMIN_EMAIL").and_return(email)
    allow(ENV).to receive(:[]).with("ADMIN_PASSWORD").and_return(password)
  end

  describe "管理者アカウント" do
    context "環境変数があるとき" do
      before { stub_admin_env(email: "admin@example.com", password: "password") }

      it "管理者を作成する" do
        output = run_seed

        expect(User.count).to eq 1
        expect(User.first.authenticate("password")).to be_truthy
        expect(output).to include "管理者を作成しました"
      end

      it "2回流しても管理者は1人だけ" do
        run_seed
        output = run_seed

        expect(User.count).to eq 1
        expect(output).to include "管理者はすでにあるため、作成をスキップしました"
      end

      it "大文字のメールアドレスで同じ人がいても、二重に作らない" do
        create(:user, email_address: "ADMIN@example.com")

        run_seed

        expect(User.count).to eq 1
      end

      it "ログにパスワードを出さない" do
        expect(run_seed).not_to include "password"
      end
    end

    context "環境変数がないとき" do
      before { stub_admin_env(email: nil, password: nil) }

      it "管理者を作らずに飛ばし、そのことを出力する" do
        output = nil

        expect { output = run_seed }.not_to raise_error
        expect(User.count).to eq 0
        expect(output).to include "ADMIN_EMAIL / ADMIN_PASSWORD が設定されていないため、管理者の作成をスキップしました"
      end
    end

    context "環境変数が空文字のとき" do
      before { stub_admin_env(email: "", password: "") }

      it "管理者を作らずに飛ばす" do
        expect(run_seed).to include "管理者の作成をスキップしました"
        expect(User.count).to eq 0
      end
    end

    context "パスワードだけがないとき" do
      before { stub_admin_env(email: "admin@example.com", password: nil) }

      it "管理者を作らずに飛ばす" do
        run_seed

        expect(User.count).to eq 0
      end
    end
  end

  describe "注文受付のサンプル" do
    before { stub_admin_env(email: nil, password: nil) }

    it "管理者の作成を飛ばしても、サンプルは作られる" do
      run_seed

      expect(Category.find_by(title: "注文受付")).to be_present
    end

    it "2回流しても、注文受付のカテゴリは1つだけ" do
      run_seed
      run_seed

      expect(Category.where(title: "注文受付").count).to eq 1
      expect(Question.count).to eq 16
    end
  end
end
