require 'test_helper'

class EmailMeJobTest < ActiveJob::TestCase
  test 'skips sending SES email outside production' do
    called = false
    original_new = Aws::SES::Client.method(:new)
    Aws::SES::Client.define_singleton_method(:new) do |*|
      called = true
      raise 'should not instantiate SES client outside production'
    end

    EmailMeJob.perform_now(subject: 'Escargot issue', body: 'https://example.com')
    assert_not called
  ensure
    Aws::SES::Client.define_singleton_method(:new, original_new)
  end

  test 'enqueues via ActiveJob and sends SES email wrapped in safely in production' do
    assert_enqueued_with(job: EmailMeJob, args: [{ subject: 'Escargot issue', body: 'https://example.com' }]) do
      EmailMeJob.perform_later(subject: 'Escargot issue', body: 'https://example.com')
    end

    sent_payloads = []
    fake_client = Object.new
    fake_client.define_singleton_method(:send_email) { |payload| sent_payloads << payload }

    original_new = Aws::SES::Client.method(:new)
    original_env = Rails.method(:env)
    prod_env = ActiveSupport::EnvironmentInquirer.new('production')
    original_raise_envs = Safely.raise_envs
    Safely.raise_envs = []

    Aws::SES::Client.define_singleton_method(:new) { |*| fake_client }
    Rails.define_singleton_method(:env) { prod_env }

    EmailMeJob.perform_now(subject: 'Escargot issue', body: 'https://example.com/recipe')
    assert_equal 1, sent_payloads.size
    payload = sent_payloads.first
    assert_equal ['noodles@lachlanjc.com'], payload.dig(:destination, :to_addresses)
    assert_equal 'Escargot issue', payload.dig(:message, :subject, :data)
    assert_equal 'Noodles <production@getnoodl.es>', payload[:source]
    assert_includes payload.dig(:message, :body, :html, :data), 'https://example.com/recipe'

    fake_client.define_singleton_method(:send_email) { |_payload| raise 'transient SES failure' }
    assert_nothing_raised do
      EmailMeJob.perform_now(subject: 'Escargot issue', body: 'https://example.com/error')
    end
  ensure
    Safely.raise_envs = original_raise_envs
    Rails.define_singleton_method(:env, original_env) if original_env
    Aws::SES::Client.define_singleton_method(:new, original_new) if original_new
  end
end
