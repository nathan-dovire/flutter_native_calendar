#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint flutter_native_calendar.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'flutter_native_calendar'
  s.version          = '1.0.0'
  s.summary          = 'Add events to the native calendar on Android and iOS.'
  s.description      = <<-DESC
Opens the system event editor or inserts events directly with EventKit, with
typed results and errors.
                       DESC
  s.homepage         = 'https://github.com/Dovire/flutter_native_calendar'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Nathan Gill' => 'nathan.gill@dovireinfotech.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'flutter_native_calendar/Sources/flutter_native_calendar/**/*.swift'
  s.resource_bundles = {
    'flutter_native_calendar_privacy' => ['flutter_native_calendar/Sources/flutter_native_calendar/PrivacyInfo.xcprivacy']
  }
  s.dependency 'Flutter'
  s.frameworks       = 'EventKit', 'EventKitUI', 'CoreLocation'
  s.platform         = :ios, '13.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'
end
