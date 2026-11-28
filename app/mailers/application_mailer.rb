class ApplicationMailer < ActionMailer::Base
  default from: ENV.fetch("MAILER_FROM", "alexandria@localhost")
  layout "mailer"
end
