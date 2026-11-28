namespace :links do
  desc "Importa enlaces desde un archivo de texto, HTML o JSON: bin/rails 'links:import[ruta,email,tags]'"
  task :import, [ :path, :email, :tags ] => :environment do |_task, args|
    path = args[:path].to_s
    abort "Uso: bin/rails 'links:import[ruta/al/archivo,email@ejemplo.com,slack]'" if path.blank?
    abort "No existe el archivo #{path}" unless File.exist?(path)

    user = if args[:email].present?
      User.find_by(email_address: args[:email].to_s.strip.downcase)
    else
      User.first
    end
    abort "No encuentro el usuario. Pasa su email como segundo argumento." if user.nil?

    content = File.read(path, mode: "rb").force_encoding("UTF-8").scrub
    tags = args[:tags].to_s.split(",").map(&:strip).reject(&:blank?)
    result = LinkImporter.call(user, content: content, tags: tags)

    puts "Importación terminada para #{user.email_address}:"
    puts "  #{result.created.size} nuevos"
    puts "  #{result.duplicates} ya existían"
    puts "  #{result.failed} fallidos"
    puts "  Límite alcanzado: sí" if result.truncated
  end
end
