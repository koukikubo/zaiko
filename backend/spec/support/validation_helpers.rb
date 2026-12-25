# 検証を走らせ、指定した属性のエラーの種類（:taken など）を返す。
# 翻訳ファイルがなくても使えるよう、文言ではなく種類で比べる。
module ValidationHelpers
  def error_kinds(record, attribute)
    record.validate
    record.errors.details[attribute].pluck(:error)
  end
end

RSpec.configure { |config| config.include ValidationHelpers, type: :model }
