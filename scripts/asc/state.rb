# Prints App Store Connect state for the app: versions, attached build, screenshot sets per locale.
require "spaceship"
Spaceship::ConnectAPI.token = Spaceship::ConnectAPI::Token.from(filepath: ENV.fetch("ASC_KEY_JSON"))
app = Spaceship::ConnectAPI::App.find(ENV.fetch("APP_IDENTIFIER"))
puts "app #{app.name} primary_locale=#{app.primary_locale}"
app.get_app_store_versions(includes: "build").first(4).each do |v|
  b = v.build
  puts "version #{v.version_string} state=#{v.app_store_state} build=#{b&.version}"
  v.get_app_store_version_localizations.each do |loc|
    sets = loc.get_app_screenshot_sets
    desc = sets.map { |s| "#{s.screenshot_display_type}:#{(s.app_screenshots || []).size}" }.join(", ")
    puts "  #{loc.locale}: #{desc.empty? ? 'no screenshots' : desc}"
  end
end
app.get_builds(sort: "-uploadedDate", limit: 4).each { |b| puts "build #{b.app_version} (#{b.version}) #{b.processing_state} uploaded=#{b.uploaded_date}" }
