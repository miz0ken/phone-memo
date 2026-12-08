require "rails_helper"

# 利用者の流れ：TOPからサンプルを選んで、聞き取り画面を開く
# 並び順・非公開・404 などの細かい確認は spec/requests/categories_spec.rb と static_pages_spec.rb にある
RSpec.describe "聞き取り画面を開く", type: :system do
  it "TOPでサンプルのボタンを押すと聞き取り画面が開き、質問と選択肢が表示される" do
    category = create(:category, title: "注文受付", visibility: :published)
    question = create(:question, category: category, content: "取引先の区分", answer_type: :selection)
    create(:choice, question: question, content: "新規", sort_order: 1)
    create(:choice, question: question, content: "既存", sort_order: 2)

    visit root_path
    # ボタンは新しいタブで開くリンク（target="_blank"）だが、rack_test はタブを開かず、同じ画面のまま移る
    click_link "注文受付"

    expect(page).to have_current_path(category_path(category))
    expect(page).to have_css("h1", text: "注文受付")
    expect(page).to have_content("取引先の区分")
    expect(page).to have_field("新規", type: "radio")
    expect(page).to have_field("既存", type: "radio")
  end
end
