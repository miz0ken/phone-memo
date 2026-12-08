# system spec（spec/system）は、ブラウザを使わない rack_test で動かす
# 何も決めないと rspec-rails はブラウザ（selenium）で動かそうとするので、ここで決めておく
# rack_test は JavaScript を動かさないので、JavaScript が必要なテストは別に用意する
RSpec.configure do |config|
  config.before(type: :system) do
    driven_by :rack_test
  end
end
