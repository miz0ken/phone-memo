require "rails_helper"

# 管理者の流れ：サンプル → 質問 → 選択肢の順に作り、選択肢 → 質問 → サンプルの順に消す
# 入力エラー・404・消せない選択肢などの細かい確認は spec/requests/admin/ にある
#
# 削除ボタンには確認メッセージ（turbo_confirm）があるが、rack_test は JavaScript を動かさないので出ない。そのまま押せばよい
# rack_test は CSS を読まないので、画面読み上げ用に隠した文字（sr-only）も見える
# そのため削除ボタンは「〇〇を削除」、編集リンクは「〇〇を編集」という文字になる
RSpec.describe "管理画面でサンプル・質問・選択肢を作って消す", type: :system do
  it "ログインして、サンプル・質問・選択肢を作成し、選択肢・質問・サンプルの順に削除できる" do
    sign_in_with_form(create(:user))

    # サンプルを作る（公開状態は初めから「公開」、並び順は初めから数が入っている）
    click_link "新しいサンプルを作る"
    fill_in "タイトル", with: "注文受付"
    click_button "保存する"

    expect(page).to have_current_path(admin_root_path)
    expect(page).to have_content("サンプルを作成しました")

    # 質問を作る。必須にはチェックを入れない（公開中・必須だと、最後の選択肢は消せない決まりがあるため）
    # 「注文受付を編集」のリンクもあるので、exact: true で名前がちょうど同じリンクだけを押す
    click_link "注文受付", exact: true
    click_link "質問を追加"
    fill_in "質問文", with: "取引先の区分"
    click_button "保存する"

    expect(page).to have_css("h1", text: "注文受付")
    expect(page).to have_content("質問を追加しました")

    # 選択肢を作る
    click_link "取引先の区分", exact: true
    fill_in "内容", with: "新規"
    click_button "追加する"

    expect(page).to have_css("h1", text: "取引先の区分")
    expect(page).to have_content("選択肢を追加しました")
    expect(page).to have_button("新規を削除")

    # 選択肢を消す
    click_button "新規を削除"

    expect(page).to have_css("h1", text: "取引先の区分")
    expect(page).to have_content("選択肢を削除しました")
    expect(page).to have_no_button("新規を削除")

    # 質問を消す（サンプル詳細の質問の表から）
    click_link "サンプル詳細へ戻る"
    click_button "取引先の区分を削除"

    expect(page).to have_css("h1", text: "注文受付")
    expect(page).to have_content("質問を削除しました")
    expect(page).to have_no_link("取引先の区分", exact: true)

    # サンプルを消す
    click_button "注文受付を削除"

    expect(page).to have_current_path(admin_root_path)
    expect(page).to have_content("サンプルを削除しました")
    expect(page).to have_no_link("注文受付", exact: true)
  end
end
