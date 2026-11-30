# Derive ActiveRecord Encryption keys from the application's secret_key_base.
# This avoids storing separate encryption secrets: the Rails master key already
# protects the encrypted credentials, and losing it would already break the app.
salt = Digest::SHA256.hexdigest("alexandria:active-record-encryption:#{Rails.application.secret_key_base}")

# The provider derives its key immediately, so the salt must be in place first.
ActiveRecord::Encryption.config.key_derivation_salt = salt
provider = ActiveRecord::Encryption::DerivedSecretKeyProvider.new(Rails.application.secret_key_base)

ActiveRecord::Encryption.configure(
  key_derivation_salt: salt,
  key_provider: provider
)
