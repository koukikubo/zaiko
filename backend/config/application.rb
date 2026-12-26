require_relative "boot"

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_mailbox/engine"
require "action_text/engine"
require "action_view/railtie"
require "action_cable/engine"
# require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)
require_relative "../lib/middleware/api_error_middleware"

module Backend
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks middleware])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    config.time_zone = "Asia/Tokyo"
    # DB上の日時はUTCで扱う
    config.active_record.default_timezone = :utc

    # CHECK 制約・部分一意インデックス・トリガーを残すため、スキーマは db/structure.sql で持つ
    # （schema.rb にはトリガーが出ず、テストの DB に入らない）
    config.active_record.schema_format = :sql

    # Railsの既定ロケールを日本語にする
    config.i18n.default_locale = :ja
    # config.eager_load_paths << Rails.root.join("extras")

    # Only loads a smaller set of middleware suitable for API only apps.
    # Middleware like session, flash, cookies can be added back manually.
    # Skip views, helpers and assets when generating a new resource.
    config.api_only = true
    config.middleware.use ActionDispatch::Cookies
    config.middleware.use ApiErrorMiddleware

    # 書き込みを受け付ける画面のオリジン（カンマ区切り）。未設定なら、本番ではすべて拒否する
    origins = ENV.fetch("APP_ORIGINS") { Rails.env.production? ? "" : "http://localhost:3001" }
    config.x.allowed_origins = origins.split(",").map(&:strip)
  end
end
