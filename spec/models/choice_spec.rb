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

      it "50文字なら有効" do
        expect(build(:choice, content: "あ" * 50)).to be_valid
      end

      it "51文字だと無効" do
        choice = build(:choice, content: "あ" * 51)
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

      it "0だと無効" do
        choice = build(:choice, sort_order: 0)
        expect(choice).not_to be_valid
        expect(choice.errors[:sort_order]).to be_present
      end

      it "1と9999なら有効" do
        expect(build(:choice, sort_order: 1)).to be_valid
        expect(build(:choice, sort_order: 9999)).to be_valid
      end

      it "10000だと無効" do
        choice = build(:choice, sort_order: 10000)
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

    describe "エラーメッセージ" do
      it "日本語で出る" do
        choice = Choice.new(question: nil, content: "", sort_order: "abc")
        choice.valid?
        expect(choice.errors.full_messages).to contain_exactly(
          "質問を入力してください",
          "内容を入力してください",
          "並び順は数字で入力してください"
        )
      end

      it "範囲や長さのエラーも日本語で出る" do
        choice = build(:choice, content: "あ" * 51, sort_order: 0)
        choice.valid?
        expect(choice.errors.full_messages).to contain_exactly(
          "内容は50文字以内で入力してください",
          "並び順は1以上にしてください"
        )
      end

      it "自由入力の質問に作ろうとしたときのエラーも日本語で出る" do
        choice = build(:choice, question: create(:question, answer_type: :free_text))
        choice.valid?
        expect(choice.errors.full_messages).to eq [ "質問が自由入力のため、選択肢を登録できません" ]
      end
    end
  end

  describe ".next_sort_order" do
    let(:question) { create(:question) }

    it "質問の選択肢が1つもなければ1を返す" do
      expect(question.choices.next_sort_order).to eq 1
    end

    it "その質問の選択肢のいちばん大きい並び順の次の数を返し、ほかの質問の選択肢は数えない" do
      create(:choice, question: question, sort_order: 3)
      create(:choice, question: question, sort_order: 7)
      create(:choice, sort_order: 50)

      expect(question.choices.next_sort_order).to eq 8
    end
  end
end
