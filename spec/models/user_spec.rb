require "rails_helper"

RSpec.describe User, type: :model do
  describe "メールアドレス" do
    it "前後の空白を取り、小文字にそろえて保存する" do
      user = create(:user, email_address: "  Admin@Example.COM ")

      expect(user.email_address).to eq "admin@example.com"
    end

    it "同じメールアドレスのユーザーは2人作れない" do
      create(:user, email_address: "admin@example.com")

      expect { create(:user, email_address: "ADMIN@example.com") }.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  describe ".authenticate_by" do
    let!(:user) { create(:user, email_address: "admin@example.com", password: "password") }

    it "メールアドレスとパスワードが合っていれば、そのユーザーを返す" do
      expect(User.authenticate_by(email_address: "admin@example.com", password: "password")).to eq user
    end

    it "メールアドレスの大文字・小文字や前後の空白が違っても、ログインできる" do
      expect(User.authenticate_by(email_address: " ADMIN@example.com ", password: "password")).to eq user
    end

    it "パスワードが違えば nil を返す" do
      expect(User.authenticate_by(email_address: "admin@example.com", password: "wrong")).to be_nil
    end
  end
end
