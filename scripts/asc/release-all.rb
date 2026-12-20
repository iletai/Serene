# Ends the phased release of the live 1.2.0 version so every user gets it now.
require "spaceship"
Spaceship::ConnectAPI.token = Spaceship::ConnectAPI::Token.from(filepath: ENV.fetch("ASC_KEY_JSON"))
app = Spaceship::ConnectAPI::App.find(ENV.fetch("APP_IDENTIFIER"))
v = app.get_app_store_versions.find { |x| x.version_string == "1.2.0" } or abort "1.2.0 not found"
pr = v.fetch_app_store_version_phased_release or abort "no phased release"
puts "before: #{pr.phased_release_state} day=#{pr.current_day_number}"
Spaceship::ConnectAPI.patch_app_store_version_phased_release(app_store_version_phased_release_id: pr.id, attributes: { phasedReleaseState: "COMPLETE" }) unless pr.phased_release_state == "COMPLETE"
after = v.fetch_app_store_version_phased_release
puts "after: #{after&.phased_release_state.inspect}"
