require "rails_helper"

RSpec.describe User, type: :model do
  describe "ファクトリー" do
    it "ファクトリーで作ったユーザーは有効" do
      expect(build(:user)).to be_valid
    end
  end

  describe "メールアドレス" do
    it "前後の空白を取り、小文字にそろえて保存する" do
      user = create(:user, email_address: "  Admin@Example.COM ")

      expect(user.email_address).to eq "admin@example.com"
    end

    describe "必須" do
      it "nilだと無効" do
        user = build(:user, email_address: nil)
        expect(user).not_to be_valid
        expect(user.errors.of_kind?(:email_address, :blank)).to be true
      end

      it "空の文字だと無効" do
        user = build(:user, email_address: "")
        expect(user).not_to be_valid
        expect(user.errors.of_kind?(:email_address, :blank)).to be true
      end

      it "空白だけだと、前後の空白を取って空になるので無効" do
        user = build(:user, email_address: "   ")
        expect(user).not_to be_valid
        expect(user.errors.of_kind?(:email_address, :blank)).to be true
      end
    end

    describe "形" do
      it "@がないと無効" do
        user = build(:user, email_address: "abc")
        expect(user).not_to be_valid
        expect(user.errors.of_kind?(:email_address, :invalid)).to be true
      end

      it "@のあとがないと無効" do
        user = build(:user, email_address: "admin@")
        expect(user).not_to be_valid
        expect(user.errors.of_kind?(:email_address, :invalid)).to be true
      end

      it "正しい形なら有効" do
        expect(build(:user, email_address: "admin@example.com")).to be_valid
      end
    end

    describe "重複" do
      before { create(:user, email_address: "admin@example.com") }

      it "同じメールアドレスだと無効" do
        user = build(:user, email_address: "admin@example.com")
        expect(user).not_to be_valid
        expect(user.errors.of_kind?(:email_address, :taken)).to be true
      end

      it "大文字・小文字が違っても、同じメールアドレスとみなして無効" do
        user = build(:user, email_address: "ADMIN@example.com")
        expect(user).not_to be_valid
        expect(user.errors.of_kind?(:email_address, :taken)).to be true
      end

      it "バリデーションを飛ばしても、データベースの一意インデックスが重複を止める" do
        user = build(:user, email_address: "admin@example.com")

        expect { user.save(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
      end
    end
  end

  describe "パスワード（has_secure_password）" do
    it "作るときにパスワードがないと無効" do
      user = build(:user, password: nil)
      expect(user).not_to be_valid
      expect(user.errors.of_kind?(:password, :blank)).to be true
    end

    it "72バイトなら有効" do
      expect(build(:user, password: "a" * 72)).to be_valid
    end

    it "73バイトだと無効" do
      user = build(:user, password: "a" * 73)
      expect(user).not_to be_valid
      expect(user.errors.of_kind?(:password, :password_too_long)).to be true
    end

    it "確認用パスワードが違うと無効" do
      user = build(:user, password: "password", password_confirmation: "different")
      expect(user).not_to be_valid
      expect(user.errors.of_kind?(:password_confirmation, :confirmation)).to be true
    end

    it "パスワードはそのまま保存せず、暗号化した形で保存する" do
      user = create(:user, password: "password")

      expect(user.password_digest).to be_present
      expect(user.password_digest).not_to eq "password"
      # データベースから読み直しても、正しいパスワードで確かめられる
      expect(User.find(user.id).authenticate("password")).to eq user
      expect(User.find(user.id).authenticate("wrong")).to be false
    end
  end

  describe "エラーメッセージ" do
    it "日本語で出る" do
      create(:user, email_address: "admin@example.com")

      expect(build(:user, email_address: "").tap(&:valid?).errors.full_messages).to include("メールアドレスを入力してください")
      expect(build(:user, email_address: "abc").tap(&:valid?).errors.full_messages).to include("メールアドレスの形が正しくありません")
      expect(build(:user, email_address: "admin@example.com").tap(&:valid?).errors.full_messages).to include("メールアドレスはすでに使われています")
      expect(build(:user, password: nil).tap(&:valid?).errors.full_messages).to include("パスワードを入力してください")
      expect(build(:user, password: "a" * 73).tap(&:valid?).errors.full_messages).to include("パスワードは半角72文字以内にしてください")
      expect(build(:user, password: "password", password_confirmation: "different").tap(&:valid?).errors.full_messages)
        .to include("確認用パスワードがパスワードと一致しません")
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

    it "登録されていないメールアドレスなら nil を返す" do
      expect(User.authenticate_by(email_address: "nobody@example.com", password: "password")).to be_nil
    end
  end

  describe "sessions との関係" do
    it "ユーザーを消すと、その人のログインの記録（sessions）も消え、ほかの人の記録は残る" do
      user = create(:user)
      user.sessions.create!
      user.sessions.create!
      other_session = create(:user).sessions.create!

      expect { user.destroy! }.to change(Session, :count).by(-2)
      expect(Session.exists?(other_session.id)).to be true
    end
  end
end
