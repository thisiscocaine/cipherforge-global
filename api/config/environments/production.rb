require 'active_support/core_ext/integer/time'
Rails.application.configure do
  config.enable_reloading = false
  config.eager_load = true
  config.consider_all_requests_local = false
  config.action_controller.perform_caching = true
  config.cache_store = :memory_store, { size: 64.megabytes, expires_in: 30.minutes }
  config.force_ssl = false # TLS terminates at the ALB; the ALB redirects HTTP to HTTPS.
  config.log_level = :info
  config.log_tags = [:request_id]
  config.active_record.dump_schema_after_migration = false
  config.active_record.attributes_for_inspect = [:id]
  config.public_file_server.enabled = false
  config.secret_key_base = ENV.fetch('SECRET_KEY_BASE')
  config.action_dispatch.show_exceptions = :rescuable
end
