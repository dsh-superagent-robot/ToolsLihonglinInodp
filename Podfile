platform :ios, '16.0'

target 'ToolsLihonglinInodp' do
  use_frameworks!

  pod 'AliyunOSSiOS', '~> 2.10.19'
  pod 'CryptoSwift', '~> 1.8.4'

  target 'ToolsLihonglinInodpTests' do
    inherit! :search_paths
  end
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '16.0'
      config.build_settings['ENABLE_BITCODE'] = 'NO'
      config.build_settings['SWIFT_VERSION'] = '5.0'
    end
  end
end
