# Prints App Store Connect state for the app: versions, attached build, screenshot sets per locale.
require "spaceship"
Spaceship::ConnectAPI.token = Spaceship::ConnectAPI::Token.from(filepath: ENV.fetch("ASC_KEY_JSON"))
app = Spaceship::ConnectAPI::App.find(ENV.fetch("APP_IDENTIFIER"))
puts "app #{app.name} primary_locale=#{app.primary_locale}"
app.get_app_store_versions(includes: "build").first(2).each do |v|
  b = v.build
  puts "version #{v.version_string} state=#{v.app_store_state} release_type=#{v.release_type} created=#{v.created_date} build=#{b&.version} build_uploaded=#{b&.uploaded_date}"
  puts "  build icon: #{b&.icon_asset_token.inspect}" if b.respond_to?(:icon_asset_token)
  begin
    pr = v.fetch_app_store_version_phased_release
    puts "  phased: #{pr&.phased_release_state} day=#{pr&.current_day_number} start=#{pr&.start_date}"
  rescue => e
    puts "  phased: n/a (#{e.class})"
  end
  v.get_app_store_version_localizations.each do |loc|
    loc.get_app_screenshot_sets.each do |s|
      puts "  #{loc.locale} #{s.screenshot_display_type}"
      (s.app_screenshots || []).each { |sh| puts "    #{sh.file_name} #{sh.asset_delivery_state&.dig('state')} #{sh.image_asset&.dig('width')}x#{sh.image_asset&.dig('height')}" }
    end
  end
end
