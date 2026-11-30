module AppUrl
  module_function

  def path(path)
    host = ENV.fetch("APP_HOST", "alexandria.tupis.net").to_s.sub(%r{\Ahttps?://}, "")
    "https://#{host}#{path}"
  end
end
