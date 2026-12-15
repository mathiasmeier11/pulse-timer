# Adds the Apple Watch app target "PulseWatch" to ios/App/App.xcodeproj and embeds it in the iOS app.
# Run once with Homebrew Ruby + the xcodeproj gem:  /opt/homebrew/opt/ruby/bin/ruby scripts/add-watch-target.rb
require 'xcodeproj'

ROOT = File.expand_path('..', __dir__)
project = Xcodeproj::Project.open(File.join(ROOT, 'ios/App/App.xcodeproj'))
abort 'PulseWatch already exists' if project.targets.any? { |t| t.name == 'PulseWatch' }
app = project.targets.find { |t| t.name == 'App' }
VERSION = '1.2.0'
BUILD = '3'
TEAM = 'F55X6NVMDZ'

# iOS app: version, and the new PulseWatch plugin
app.build_configurations.each do |c|
  c.build_settings['MARKETING_VERSION'] = VERSION
  c.build_settings['CURRENT_PROJECT_VERSION'] = BUILD
end
app_group = project.main_group['App']
app.add_file_references([app_group.new_reference('PulseWatch.swift')])

# watch app target
watch = project.new_target(:application, 'PulseWatch', :watchos, '10.0', project.products_group, :swift)
watch.product_reference.name = 'PulseWatch.app'
group = project.main_group.new_group('PulseWatch', 'PulseWatch')
sources = []
Dir.chdir(File.join(ROOT, 'ios/App/PulseWatch')) do
  Dir['**/*.swift'].sort.each do |f|
    sub = File.dirname(f)
    g = sub == '.' ? group : (group[sub] || group.new_group(sub, sub))
    sources << g.new_reference(File.basename(f))
  end
end
watch.add_file_references(sources)
resources = [
  group.new_reference('Assets.xcassets'),
  group.new_reference('Localizable.xcstrings'),
  group.new_reference('InfoPlist.xcstrings'),
  group.new_reference('Sounds').tap { |r| r.last_known_file_type = 'folder' }
]
resources.each { |r| watch.resources_build_phase.add_file_reference(r) }
group.new_reference('Info.plist')
group.new_reference('PulseWatch.entitlements')

watch.build_configurations.each do |c|
  s = c.build_settings
  s['PRODUCT_NAME'] = '$(TARGET_NAME)'
  s['PRODUCT_BUNDLE_IDENTIFIER'] = 'ch.mathiasmeier.pulse.watchkitapp'
  s['DEVELOPMENT_TEAM'] = TEAM
  s['CODE_SIGN_STYLE'] = 'Automatic'
  s['CODE_SIGN_ENTITLEMENTS'] = 'PulseWatch/PulseWatch.entitlements'
  s['INFOPLIST_FILE'] = 'PulseWatch/Info.plist'
  s['GENERATE_INFOPLIST_FILE'] = 'YES'
  s['INFOPLIST_KEY_CFBundleDisplayName'] = 'Pulse Timer'
  s['INFOPLIST_KEY_UISupportedInterfaceOrientations'] = 'UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown'
  s['INFOPLIST_KEY_WKCompanionAppBundleIdentifier'] = 'ch.mathiasmeier.pulse'
  s['INFOPLIST_KEY_WKRunsIndependentlyOfCompanionApp'] = 'YES'
  s['MARKETING_VERSION'] = VERSION
  s['CURRENT_PROJECT_VERSION'] = BUILD
  s['SDKROOT'] = 'watchos'
  s['WATCHOS_DEPLOYMENT_TARGET'] = '10.0'
  s['TARGETED_DEVICE_FAMILY'] = '4'
  s['SWIFT_VERSION'] = '5.0'
  s['SWIFT_EMIT_LOC_STRINGS'] = 'YES'
  s['LOCALIZATION_PREFERS_STRING_CATALOGS'] = 'YES'
  s['ASSETCATALOG_COMPILER_APPICON_NAME'] = 'AppIcon'
  s['ENABLE_PREVIEWS'] = 'YES'
  s['SKIP_INSTALL'] = 'YES'
  s['LD_RUNPATH_SEARCH_PATHS'] = ['$(inherited)', '@executable_path/Frameworks']
  s['SWIFT_ACTIVE_COMPILATION_CONDITIONS'] = c.name == 'Debug' ? 'DEBUG' : ''
end

# embed the watch app in the iOS app
app.add_dependency(watch)
embed = app.new_copy_files_build_phase('Embed Watch Content')
embed.dst_subfolder_spec = '16'
embed.dst_path = '$(CONTENTS_FOLDER_PATH)/Watch'
bf = embed.add_file_reference(watch.product_reference, true)
bf.settings = { 'ATTRIBUTES' => ['RemoveHeaderOnCopy'] }

# languages of the watch app
%w[fr es it de].each { |l| project.root_object.known_regions << l unless project.root_object.known_regions.include?(l) }

# capability: HealthKit on the watch target
attrs = project.root_object.attributes['TargetAttributes'] ||= {}
attrs[watch.uuid] = { 'CreatedOnToolsVersion' => '26.2', 'SystemCapabilities' => { 'com.apple.HealthKit' => { 'enabled' => 1 } } }

project.save

# shared scheme for the watch app, with the StoreKit test configuration
scheme = Xcodeproj::XCScheme.new
scheme.configure_with_targets(watch, nil, launch_target: true)
path = File.join(ROOT, 'ios/App/App.xcodeproj/xcshareddata/xcschemes/PulseWatch.xcscheme')
scheme.save_as(File.join(ROOT, 'ios/App/App.xcodeproj'), 'PulseWatch', true)
xml = File.read(path)
xml.sub!('</LaunchAction>', "   <StoreKitConfigurationFileReference\n         identifier = \"../../App/Pulse.storekit\">\n      </StoreKitConfigurationFileReference>\n   </LaunchAction>")
File.write(path, xml)
puts 'PulseWatch target added'
