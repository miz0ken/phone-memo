require 'rails_helper'

RSpec.describe Category, type: :model do
  describe "バリデーション" do
    it "factoryで作ったカテゴリは有効" do
      expect(build(:category)).to be_valid
    end

    describe "title" do
      it "nilだと無効" do
        category = build(:category, title: nil)
        expect(category).not_to be_valid
        expect(category.errors[:title]).to be_present
      end

      it "空文字だと無効" do
        category = build(:category, title: "")
        expect(category).not_to be_valid
        expect(category.errors[:title]).to be_present
      end

      it "50文字なら有効" do
        expect(build(:category, title: "あ" * 50)).to be_valid
      end

      it "51文字だと無効" do
        category = build(:category, title: "あ" * 51)
        expect(category).not_to be_valid
        expect(category.errors[:title]).to be_present
      end
    end

    describe "visibility" do
      it "nilだと無効で、エラーは1つだけ出る" do
        category = build(:category, visibility: nil)
        expect(category).not_to be_valid
        expect(category.errors[:visibility].size).to eq 1
      end

      it "unpublishedとpublished以外の値だと無効" do
        category = build(:category, visibility: "abc")
        expect(category).not_to be_valid
        expect(category.errors[:visibility]).to be_present
      end

      it "unpublishedなら有効" do
        expect(build(:category, visibility: :unpublished)).to be_valid
      end
    end

    describe "sort_order" do
      it "nilだと無効" do
        category = build(:category, sort_order: nil)
        expect(category).not_to be_valid
        expect(category.errors[:sort_order]).to be_present
      end

      it "文字だと無効" do
        category = build(:category, sort_order: "abc")
        expect(category).not_to be_valid
        expect(category.errors[:sort_order]).to be_present
      end

      it "小数だと無効" do
        category = build(:category, sort_order: 1.5)
        expect(category).not_to be_valid
        expect(category.errors[:sort_order]).to be_present
      end

      it "0だと無効" do
        category = build(:category, sort_order: 0)
        expect(category).not_to be_valid
        expect(category.errors[:sort_order]).to be_present
      end

      it "1と9999なら有効" do
        expect(build(:category, sort_order: 1)).to be_valid
        expect(build(:category, sort_order: 9999)).to be_valid
      end

      it "10000だと無効" do
        category = build(:category, sort_order: 10000)
        expect(category).not_to be_valid
        expect(category.errors[:sort_order]).to be_present
      end
    end

    describe "エラーメッセージ" do
      it "日本語で出る" do
        category = build(:category, title: "", sort_order: "abc")
        category.valid?
        expect(category.errors.full_messages).to contain_exactly(
          "タイトルを入力してください",
          "並び順は数字で入力してください"
        )
      end

      it "範囲や長さのエラーも日本語で出る" do
        category = build(:category, title: "あ" * 51, sort_order: 0)
        category.valid?
        expect(category.errors.full_messages).to contain_exactly(
          "タイトルは50文字以内で入力してください",
          "並び順は1以上にしてください"
        )
      end
    end
  end

  describe ".visibility_options" do
    it "「公開」「非公開」の順に、[表示する日本語, 保存する値] の組で返す" do
      expect(Category.visibility_options).to eq [ [ "公開", "published" ], [ "非公開", "unpublished" ] ]
    end
  end

  describe ".next_sort_order" do
    it "サンプルが1件もなければ1を返す" do
      expect(Category.next_sort_order).to eq 1
    end

    it "いちばん大きい並び順の次の数を返す" do
      create(:category, sort_order: 3)
      create(:category, sort_order: 8)
      create(:category, sort_order: 5)

      expect(Category.next_sort_order).to eq 9
    end
  end

  describe "初期値" do
    it "visibilityを指定しないとpublishedになる" do
      category = Category.new(title: "テスト", sort_order: 1)
      expect(category).to be_published
    end
  end

  describe "#visibility_label" do
    it "publishedなら「公開」を返す" do
      expect(build(:category, visibility: :published).visibility_label).to eq "公開"
    end

    it "unpublishedなら「非公開」を返す" do
      expect(build(:category, visibility: :unpublished).visibility_label).to eq "非公開"
    end
  end

  describe ".sorted" do
    it "sort_orderの小さい順に並ぶ" do
      third = create(:category, sort_order: 3)
      first = create(:category, sort_order: 1)
      second = create(:category, sort_order: 2)

      expect(Category.sorted).to eq [ first, second, third ]
    end

    it "sort_orderが同じならidの小さい順に並ぶ" do
      older = create(:category, sort_order: 1)
      newer = create(:category, sort_order: 1)

      expect(Category.sorted).to eq [ older, newer ]
    end
  end
end
