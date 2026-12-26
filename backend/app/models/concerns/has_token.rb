# ブラウザの Cookie に渡す、推測できない長い値（トークン）を持つ。
# DB にはハッシュだけを保存する。DB の中身が漏れても、Cookie を作れないようにするため。
# トークンは十分に長い乱数なので、パスワードと違って遅いハッシュ（bcrypt）は要らない。
module HasToken
  extend ActiveSupport::Concern

  included do
    attr_reader :token # 作った直後だけ読める

    before_create do
      @token = SecureRandom.urlsafe_base64(32)
      self.token_digest = self.class.digest_token(@token)
    end
  end

  class_methods do
    def digest_token(token) = OpenSSL::Digest::SHA256.hexdigest(token)

    def find_by_token(token) = token.present? ? find_by(token_digest: digest_token(token.to_s)) : nil
  end
end
