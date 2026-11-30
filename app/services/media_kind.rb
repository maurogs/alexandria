class MediaKind
  def self.call(content_type, filename)
    type = content_type.to_s.downcase
    extension = File.extname(filename.to_s).delete_prefix(".").downcase

    return "pdf" if type == "application/pdf" || extension == "pdf"
    return "image" if type.start_with?("image/")
    return "audio" if type.start_with?("audio/")
    return "video" if type.start_with?("video/")

    "document"
  end
end
