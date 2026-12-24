# frozen_string_literal: true

require 'openssl'
require 'securerandom'

class ApiToken < ApplicationRecord
  TOKEN_PREFIX = 'ndl_'

  belongs_to :user

  attr_reader :plain_token

  validates :name, presence: true, length: { maximum: 100 }
  validates :token_digest, presence: true, uniqueness: true
  validates :token_prefix, presence: true

  before_validation :generate_token, on: :create

  scope :active, -> { where('expires_at IS NULL OR expires_at > ?', Time.current) }

  def self.digest(raw_token)
    OpenSSL::Digest::SHA256.hexdigest(raw_token.to_s)
  end

  def self.authenticate(raw_token)
    return nil if raw_token.blank?

    candidate_digest = digest(raw_token)
    token = active.includes(:user).find_by(token_digest: candidate_digest)
    return nil unless token
    return nil unless ActiveSupport::SecurityUtils.secure_compare(token.token_digest, candidate_digest)

    token.touch_last_used!
    token
  end

  def expired?
    expires_at.present? && expires_at <= Time.current
  end

  def touch_last_used!
    return if last_used_at.present? && last_used_at > 1.minute.ago

    update_column(:last_used_at, Time.current)
  end

  private

  def generate_token
    return if token_digest.present?

    @plain_token = "#{TOKEN_PREFIX}#{SecureRandom.hex(24)}"
    self.token_prefix = @plain_token[0, 12]
    self.token_digest = self.class.digest(@plain_token)
  end
end
