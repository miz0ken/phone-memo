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

      it "100文字なら有効" do
        expect(build(:question, content: "あ" * 100)).to be_valid
      end

      it "101文字だと無効" do
        question = build(:question, content: "あ" * 101)
        expect(question).not_to be_valid
        expect(question.errors[:content]).to be_present
      end
    end

    describe "answer_type" do
      it "nilだと無効で、エラーは1つだけ出る" do
        question = build(:question, answer_type: nil)
        expect(question).not_to be_valid
        expect(question.errors[:answer_type].size).to eq 1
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

      it "0だと無効" do
        question = build(:question, sort_order: 0)
        expect(question).not_to be_valid
        expect(question.errors[:sort_order]).to be_present
      end

      it "1と9999なら有効" do
        expect(build(:question, sort_order: 1)).to be_valid
        expect(build(:question, sort_order: 9999)).to be_valid
      end

      it "10000だと無効" do
        question = build(:question, sort_order: 10000)
        expect(question).not_to be_valid
        expect(question.errors[:sort_order]).to be_present
      end
    end

    describe "エラーメッセージ" do
      it "日本語で出る" do
        question = Question.new(category: nil, content: "", answer_type: nil, sort_order: "abc")
        question.valid?
        expect(question.errors.full_messages).to contain_exactly(
          "サンプルを入力してください",
          "質問文を入力してください",
          "種類は一覧にありません",
          "並び順は数字で入力してください"
        )
      end

      it "範囲や長さのエラーも日本語で出る" do
        question = build(:question, content: "あ" * 101, sort_order: 0)
        question.valid?
        expect(question.errors.full_messages).to contain_exactly(
          "質問文は100文字以内で入力してください",
          "並び順は1以上にしてください"
        )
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

      it "自由入力に変更できないときのエラーは日本語で出る" do
        create(:choice, question: question)
        question.answer_type = :free_text
        question.valid?
        expect(question.errors.full_messages).to eq [ "種類は選択肢が残っているため、自由入力に変更できません" ]
      end
    end

    describe "自由入力から選択式への変更" do
      it "できる" do
        question = create(:question, answer_type: :free_text)
        question.answer_type = :selection
        expect(question).to be_valid
      end
    end
  end

  describe "削除" do
    it "質問を消すと、その質問の選択肢も消え、ほかの質問とその選択肢は残る" do
      category = create(:category)
      question = create(:question, category: category)
      create_list(:choice, 2, question: question)
      other_question = create(:question, category: category)
      other_choice = create(:choice, question: other_question)

      expect { question.destroy! }
        .to change(Question, :count).by(-1)
        .and change(Choice, :count).by(-2)

      expect(Question.exists?(other_question.id)).to be true
      expect(Choice.exists?(other_choice.id)).to be true
    end
  end

  describe "初めの値" do
    it "種類は選択式、必須は false（任意）になる" do
      question = Question.new
      expect(question).to be_selection
      expect(question.required).to be false
    end
  end

  describe ".answer_type_options" do
    it "「選択式」「自由入力」の順に、[表示する日本語, 保存する値] の組で返す" do
      expect(Question.answer_type_options).to eq [ [ "選択式", "selection" ], [ "自由入力", "free_text" ] ]
    end
  end

  describe ".next_sort_order" do
    let(:category) { create(:category) }

    it "サンプルの質問が1つもなければ1を返す" do
      expect(category.questions.next_sort_order).to eq 1
    end

    it "そのサンプルの質問のいちばん大きい並び順の次の数を返し、ほかのサンプルの質問は数えない" do
      create(:question, category: category, sort_order: 3)
      create(:question, category: category, sort_order: 7)
      create(:question, sort_order: 50)

      expect(category.questions.next_sort_order).to eq 8
    end
  end

  describe "#answer_type_label" do
    it "選択式なら「選択式」を返す" do
      expect(build(:question, answer_type: :selection).answer_type_label).to eq "選択式"
    end

    it "自由入力なら「自由入力」を返す" do
      expect(build(:question, answer_type: :free_text).answer_type_label).to eq "自由入力"
    end
  end

  describe "#required_label" do
    it "必須なら「必須」を返す" do
      expect(build(:question, required: true).required_label).to eq "必須"
    end

    it "必須でなければ「任意」を返す" do
      expect(build(:question, required: false).required_label).to eq "任意"
    end
  end

  describe "#choices" do
    it "並び順の小さい順に並び、並び順が同じなら作った順（idの順）に並ぶ" do
      question = create(:question)
      # 並び順2の選択肢を3つ、作る順番をずらして作る。あとから作ったものほど id が大きい
      order2_first_made = create(:choice, question: question, sort_order: 2)
      order1 = create(:choice, question: question, sort_order: 1)
      order2_second_made = create(:choice, question: question, sort_order: 2)
      order2_third_made = create(:choice, question: question, sort_order: 2)

      expect(question.choices).to eq [ order1, order2_first_made, order2_second_made, order2_third_made ]
    end
  end

  describe "#accepts_choices?" do
    it "選択式なら true を返す" do
      expect(build(:question, answer_type: :selection).accepts_choices?).to be true
    end

    it "自由入力なら false を返す" do
      expect(build(:question, answer_type: :free_text).accepts_choices?).to be false
    end
  end

  describe "#missing_choices?" do
    it "選択式で選択肢が0個なら true を返す" do
      expect(create(:question, answer_type: :selection).missing_choices?).to be true
    end

    it "選択式で選択肢があれば false を返す" do
      question = create(:question, answer_type: :selection)
      create(:choice, question: question)

      expect(question.missing_choices?).to be false
    end

    it "自由入力なら false を返す" do
      expect(create(:question, answer_type: :free_text).missing_choices?).to be false
    end
  end
end
