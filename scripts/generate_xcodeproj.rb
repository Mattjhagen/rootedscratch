require 'xcodeproj'
require 'fileutils'

# Directories
workspace_dir = '/Users/matty/Git Repos/Rooted_Daily'
project_dir = File.join(workspace_dir, 'Rooted')
project_path = File.join(workspace_dir, 'Rooted.xcodeproj')

# Delete existing project if it exists
FileUtils.rm_rf(project_path) if Dir.exist?(project_path)

# Create a new Xcode project
project = Xcodeproj::Project.new(project_path)

# Create App Target
app_target = project.new_target(:application, 'Rooted', :ios, '18.0')

# Create Test Target
test_target = project.new_target(:bundle, 'RootedTests', :ios, '18.0')
test_target.add_dependency(app_target)

# Setup Target Build Settings
app_target.build_configurations.each do |config|
  config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '18.0'
  config.build_settings['SDKROOT'] = 'iphoneos'
  config.build_settings['SWIFT_VERSION'] = '6.0'
  config.build_settings['GENERATE_INFOPLIST_FILE'] = 'YES'
  config.build_settings['INFOPLIST_KEY_UILaunchScreen_Generation'] = 'YES'
  config.build_settings['INFOPLIST_KEY_UIMainStoryboardFile'] = ''
  config.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = 'com.rooted.app'
  config.build_settings['ASSETCATALOG_COMPILER_APPICON_NAME'] = 'AppIcon'
  config.build_settings['TARGETED_DEVICE_FAMILY'] = '1,2' # iPhone and iPad
  config.build_settings['SWIFT_ACTIVE_COMPILATION_CONDITIONS'] = 'DEBUG' if config.name == 'Debug'
end

test_target.build_configurations.each do |config|
  config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '18.0'
  config.build_settings['SDKROOT'] = 'iphoneos'
  config.build_settings['SWIFT_VERSION'] = '6.0'
  config.build_settings['GENERATE_INFOPLIST_FILE'] = 'YES'
  config.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = 'com.rooted.app.tests'
  config.build_settings['BUNDLE_LOADER'] = '$(TEST_HOST)'
  config.build_settings['TEST_HOST'] = '$(BUILT_PRODUCTS_DIR)/Rooted.app/Rooted'
end

# Create Groups and Add Files
def add_files_to_group(project, parent_group, directory, app_target, test_target, is_test_dir = false)
  Dir.foreach(directory) do |entry|
    next if entry == '.' || entry == '..' || entry.start_with?('.')
    
    full_path = File.join(directory, entry)
    if File.directory?(full_path)
      # Create group
      new_group = parent_group.new_group(entry, entry)
      # Check if we are inside a test directory
      in_test = is_test_dir || (entry == 'Tests')
      add_files_to_group(project, new_group, full_path, app_target, test_target, in_test)
    else
      # File
      file_ref = parent_group.new_file(full_path)
      
      ext = File.extname(entry).downcase
      if ext == '.swift'
        if is_test_dir
          test_target.source_build_phase.add_file_reference(file_ref)
        else
          app_target.source_build_phase.add_file_reference(file_ref)
        end
      elsif ext == '.json' || ext == '.sqlite' || ext == '.xcassets'
        # Add to resources
        app_target.resources_build_phase.add_file_reference(file_ref)
      end
    end
  end
end

# Make sure Rooted directory exists
FileUtils.mkdir_p(project_dir)

# Make sure Rooted group exists and add files
rooted_group = project.main_group.new_group('Rooted', 'Rooted')
add_files_to_group(project, rooted_group, project_dir, app_target, test_target)

# Save the project
project.save
puts "Successfully generated Rooted.xcodeproj with all source files linked!"
