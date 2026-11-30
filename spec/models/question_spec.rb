require 'rails_helper'

RSpec.describe Question, type: :model do
  describe "バリデーション" do
    it "factoryで作った質問は有効" do
      expect(build(:question)).to be_valid
    end

    describe "content" do
      it "nilだと無効" do
        question = build(:question, content: nil)
        expect(question).not_to be_valid
        expect(question.errors[:content]).to be_present
      end

      it "空文字だと無効" do
        question = build(:question, content: "")
        expect(question).not_to be_valid
        expect(question.errors[:content]).to be_present
      end
    end

    describe "answer_type" do
      it "nilだと無効" do
        question = build(:question, answer_type: nil)
        expect(question).not_to be_valid
        expect(question.errors[:answer_type]).to be_present
      end

      it "selectionとfree_text以外の値だと無効" do
        question = build(:question, answer_type: "abc")
        expect(question).not_to be_valid
        expect(question.errors[:answer_type]).to be_present
      end

      it "free_textなら有効" do
        expect(build(:question, answer_type: :free_text)).to be_valid
      end
    end

    describe "required" do
      it "trueなら有効" do
        expect(build(:question, required: true)).to be_valid
      end

      it "falseなら有効" do
        expect(build(:question, required: false)).to be_valid
      end

      it "nilだと無効" do
        question = build(:question, required: nil)
        expect(question).not_to be_valid
        expect(question.errors[:required]).to be_present
      end
    end

    describe "sort_order" do
      it "nilだと無効" do
        question = build(:question, sort_order: nil)
        expect(question).not_to be_valid
        expect(question.errors[:sort_order]).to be_present
      end

      it "文字だと無効" do
        question = build(:question, sort_order: "abc")
        expect(question).not_to be_valid
        expect(question.errors[:sort_order]).to be_present
      end

      it "小数だと無効" do
        question = build(:question, sort_order: 1.5)
        expect(question).not_to be_valid
        expect(question.errors[:sort_order]).to be_present
      end
    end

    describe "選択肢が残っている質問の自由入力への変更" do
      let(:question) { create(:question, answer_type: :selection) }

      it "選択肢が残っていると、自由入力に変更できない" do
        create(:choice, question: question)
        question.answer_type = :free_text
        expect(question).not_to be_valid
        expect(question.errors[:answer_type]).to be_present
      end

      it "選択肢がなければ、自由入力に変更できる" do
        question.answer_type = :free_text
        expect(question).to be_valid
      end

      it "選択肢を全部消せば、自由入力に変更できる" do
        create(:choice, question: question)
        question.choices.destroy_all
        question.answer_type = :free_text
        expect(question).to be_valid
      end

      it "選択肢が残っていても、content だけの変更はできる" do
        create(:choice, question: question)
        question.content = "変更後の質問"
        expect(question).to be_valid
      end
    end
  end
end
