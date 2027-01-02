#!/usr/bin/env ruby
# Idempotent configuration of the dev/stg/prod shared schemes.
require 'xcodeproj'
require 'fileutils'
require 'rexml/document'

root = File.expand_path('..', __dir__)
project_path = File.join(root, 'ios/Runner.xcodeproj')
project = Xcodeproj::Project.open(project_path)
runner = project.targets.find { |target| target.name == 'Runner' }
flutter_group = project.main_group.find_subpath('Flutter', false)
# Match the reference project's CocoaPods integration instead of template SPM.
runner.frameworks_build_phase.files.to_a.each do |file|
  if file.product_ref && file.product_ref.product_name == 'FlutterGeneratedPluginSwiftPackage'
    file.remove_from_project
  end
end
runner.package_product_dependencies.to_a.each do |dependency|
  dependency.remove_from_project if dependency.product_name == 'FlutterGeneratedPluginSwiftPackage'
end
project.root_object.package_references.to_a.each do |reference|
  if reference.respond_to?(:relative_path) && reference.relative_path.to_s.include?('FlutterGeneratedPluginSwiftPackage')
    reference.remove_from_project
  end
end
project.files.to_a.each do |file|
  file.remove_from_project if file.path.to_s.include?('FlutterGeneratedPluginSwiftPackage')
end
scheme_path = File.join(project_path, 'xcshareddata/xcschemes/Runner.xcscheme')
scheme_document = REXML::Document.new(File.read(scheme_path))
REXML::XPath.each(scheme_document, '//ExecutionAction') do |action|
  content = action.elements['ActionContent']
  action.parent.delete_element(action) if content && content.attributes['title'] == 'Run Prepare Flutter Framework Script'
end
File.write(scheme_path, scheme_document.to_s)
base_bundle = 'com.mutanttech.one11group' 
flavors = {'dev' => '.dev', 'stg' => '.stg', 'prod' => ''}

flavors.each do |flavor, suffix|
  %w[Debug Profile Release].each do |mode|
    name = "#{mode}-#{flavor}"
    containers = [project] + project.targets
    containers.each do |container|
      original = container.build_configurations.find { |config| config.name == mode }
      raise "Missing #{mode} configuration" unless original
      config = container.build_configurations.find { |item| item.name == name }
      unless config
        config = project.new(Xcodeproj::Project::Object::XCBuildConfiguration)
        config.name = name
        config.build_settings = Marshal.load(Marshal.dump(original.build_settings))
        config.base_configuration_reference = original.base_configuration_reference
        container.build_configuration_list.build_configurations << config
      end
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '15.0'
      next if container == project
      bundle = "#{base_bundle}#{suffix}"
      config.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = container == runner ? bundle : "#{bundle}.#{container.name}"
      config.build_settings['APP_DISPLAY_NAME'] = flavor == 'prod' ? 'One11 Group' : "One11 Group #{flavor.capitalize}"
      next unless container == runner
      xcconfig_path = "Flutter/#{name}.xcconfig"
      File.write(File.join(root, 'ios', xcconfig_path), <<~CONFIG)
        #include? "Pods/Target Support Files/Pods-Runner/Pods-Runner.#{name.downcase}.xcconfig"
        #include "Generated.xcconfig"
      CONFIG
      reference = flutter_group.files.find { |file| file.path == xcconfig_path } || flutter_group.new_file(xcconfig_path)
      config.base_configuration_reference = reference
    end
  end
  original_scheme = REXML::Document.new(File.read(scheme_path))
  REXML::XPath.each(original_scheme, '//*[@buildConfiguration]') do |element|
    mode = element.attributes['buildConfiguration']
    element.attributes['buildConfiguration'] = "#{mode}-#{flavor}"
  end
  File.write(File.join(project_path, "xcshareddata/xcschemes/#{flavor}.xcscheme"), original_scheme.to_s)
end
# Only development supports background notification processing.
dev_info = File.read(File.join(root, 'ios/Runner/Info.plist')).sub(
  "</dict>\n</plist>",
  "\t<key>UIBackgroundModes</key>\n\t<array><string>remote-notification</string></array>\n</dict>\n</plist>"
)
dev_info.sub!('<string>LaunchScreen</string>', '<string>LaunchScreenDev</string>')
File.write(File.join(root, 'ios/Runner/Info-dev.plist'), dev_info)
# Keep the default Runner scheme buildable too.
runner.build_configurations.each do |config|
  config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '15.0'
  config.build_settings['APP_DISPLAY_NAME'] ||= 'One11 Group'
  if config.name.end_with?('-dev')
    config.build_settings['APP_DISPLAY_NAME'] = '111'
    config.build_settings['ASSETCATALOG_COMPILER_APPICON_NAME'] = 'AppIconDev'
    config.build_settings['INFOPLIST_FILE'] = 'Runner/Info-dev.plist'
  end
  config.build_settings['CODE_SIGN_ENTITLEMENTS'] = config.name.end_with?('-dev') ? 'Runner/Runner-dev.entitlements' : 'Runner/Runner.entitlements'
  if %w[Debug Profile Release].include?(config.name)
    config.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = base_bundle
  end
end
phase_name = 'Copy flavor Firebase configuration'
phase = runner.shell_script_build_phases.find { |item| item.name == phase_name } || runner.new_shell_script_build_phase(phase_name)
phase.shell_script = <<~'SCRIPT'
  set -e
  FLAVOR="${CONFIGURATION##*-}"
  case "$FLAVOR" in dev|stg|prod) ;; *) FLAVOR=prod ;; esac
  SOURCE="${PROJECT_DIR}/firebase/${FLAVOR}/GoogleService-Info.plist"
  DESTINATION="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}/GoogleService-Info.plist"
  if [ -f "$SOURCE" ]; then
    cp "$SOURCE" "$DESTINATION"
  fi
SCRIPT
phase.always_out_of_date = '1'
runner.build_configurations.each { |config| config.build_settings['ENABLE_USER_SCRIPT_SANDBOXING'] = 'NO' }
runner_group = project.main_group.find_subpath('Runner', false)
usage_strings = runner_group.children.find { |item| item.isa == 'PBXVariantGroup' && item.name == 'InfoPlist.strings' }
usage_strings ||= runner_group.new_variant_group('InfoPlist.strings')
%w[en ar].each do |language|
  file = usage_strings.files.find { |item| item.name == language }
  unless file
    file = usage_strings.new_file("#{language}.lproj/InfoPlist.strings")
    file.name = language
  end
end
unless runner.resources_build_phase.files_references.include?(usage_strings)
  runner.resources_build_phase.add_file_reference(usage_strings)
end
project.root_object.known_regions |= ['ar']
project.save
puts 'Configured iOS dev/stg/prod schemes and build configurations.'
