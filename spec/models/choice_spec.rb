require 'rails_helper'

RSpec.describe Choice, type: :model do
  describe "バリデーション" do
    it "factoryで作った選択肢は有効" do
      expect(build(:choice)).to be_valid
    end

    describe "content" do
      it "nilだと無効" do
        choice = build(:choice, content: nil)
        expect(choice).not_to be_valid
        expect(choice.errors[:content]).to be_present
      end

      it "空文字だと無効" do
        choice = build(:choice, content: "")
        expect(choice).not_to be_valid
        expect(choice.errors[:content]).to be_present
      end
    end

    describe "sort_order" do
      it "nilだと無効" do
        choice = build(:choice, sort_order: nil)
        expect(choice).not_to be_valid
        expect(choice.errors[:sort_order]).to be_present
      end

      it "文字だと無効" do
        choice = build(:choice, sort_order: "abc")
        expect(choice).not_to be_valid
        expect(choice.errors[:sort_order]).to be_present
      end

      it "小数だと無効" do
        choice = build(:choice, sort_order: 1.5)
        expect(choice).not_to be_valid
        expect(choice.errors[:sort_order]).to be_present
      end
    end

    describe "question" do
      it "nilだと無効" do
        choice = build(:choice, question: nil)
        expect(choice).not_to be_valid
        expect(choice.errors[:question]).to be_present
      end
    end

    describe "親の質問の種類" do
      let(:selection_question) { create(:question, answer_type: :selection) }
      let(:free_text_question) { create(:question, answer_type: :free_text) }

      it "保存済みの選択肢のcontentを変えられる（親は選択式）" do
        choice = create(:choice, question: selection_question)
        choice.content = "変更後の選択肢"
        expect(choice).to be_valid
      end

      it "別の選択式の質問へ付け替えられる" do
        choice = create(:choice, question: selection_question)
        choice.question = create(:question, answer_type: :selection)
        expect(choice).to be_valid
      end

      it "保存済みの自由入力の質問には、選択肢を作れない" do
        choice = build(:choice, question: free_text_question)
        expect(choice).not_to be_valid
        expect(choice.errors[:question]).to be_present
      end

      it "まだ保存していない自由入力の質問にも、選択肢を作れない" do
        choice = build(:choice, question: build(:question, answer_type: :free_text))
        expect(choice).not_to be_valid
        expect(choice.errors[:question]).to be_present
      end

      it "保存済みの選択肢を、自由入力の質問へ付け替えられない" do
        choice = create(:choice, question: selection_question)
        choice.question = free_text_question
        expect(choice).not_to be_valid
        expect(choice.errors[:question]).to be_present
      end
    end
  end
end
