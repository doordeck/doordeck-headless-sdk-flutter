# [Doordeck] this is an internal podspec that is not published so we don't need to add extra info.
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint doordeck_headless_sdk_flutter.podspec` to validate before publishing.
#

# Native Doordeck SDK for iOS. Keep the version in step with doordeckSdkVersion in
# android/build.gradle.kts. The checksum is the SHA-256 of the zip, the same value
# doordeck-headless-sdk-spm publishes as `checksum` in its Package.swift.
doordeck_sdk_version = '2.16.0'
doordeck_sdk_sha256 = '7ffaaacaabca0c3a8224ceca9dc42063c08f464868a04b31af2549a884b3bc78'
doordeck_sdk_url = "https://cdn.doordeck.com/xcframework/v#{doordeck_sdk_version}/DoordeckSDK.xcframework.zip"
# Relative to this file, outside Classes/ so the framework is not swept into source_files.
# Ignored by git and by pub, so it is never committed or published.
doordeck_sdk_dir = 'Frameworks'

ensure_doordeck_sdk = lambda do
  require 'digest'
  require 'fileutils'
  require 'tmpdir'

  dir = File.join(__dir__, doordeck_sdk_dir)
  framework = File.join(dir, 'DoordeckSDK.xcframework')
  stamp = File.join(dir, '.doordeck-sdk-sha256')
  return if File.directory?(framework) && File.exist?(stamp) && File.read(stamp).strip == doordeck_sdk_sha256

  log = defined?(Pod::UI) ? Pod::UI.method(:puts) : method(:puts)
  log.call "[Doordeck] Downloading DoordeckSDK #{doordeck_sdk_version} from #{doordeck_sdk_url}"

  Dir.mktmpdir('doordeck-sdk') do |tmp|
    zip = File.join(tmp, 'DoordeckSDK.xcframework.zip')
    system('curl', '--fail', '--silent', '--show-error', '--location', '--retry', '3', '--output', zip, doordeck_sdk_url) or
      raise "[Doordeck] Could not download #{doordeck_sdk_url}"

    actual = Digest::SHA256.file(zip).hexdigest
    unless actual == doordeck_sdk_sha256
      raise "[Doordeck] Checksum mismatch for #{doordeck_sdk_url}: expected #{doordeck_sdk_sha256}, got #{actual}"
    end

    system('unzip', '-q', zip, '-d', tmp) or raise "[Doordeck] Could not unpack #{zip}"
    unpacked = File.join(tmp, 'DoordeckSDK.xcframework')
    raise "[Doordeck] #{doordeck_sdk_url} does not contain DoordeckSDK.xcframework" unless File.directory?(unpacked)

    FileUtils.mkdir_p(dir)
    FileUtils.rm_rf(framework)
    FileUtils.mv(unpacked, framework)
    File.write(stamp, "#{doordeck_sdk_sha256}\n")
  end
end

Pod::Spec.new do |s|
  s.name             = 'doordeck_headless_sdk_flutter'
  s.version          = '0.0.0'
  s.summary          = 'Doordeck SDK Headless Flutter'
  s.description      = <<-DESC
Flutter plugin wrapping the Doordeck Headless SDK.
                       DESC
  s.homepage         = 'https://github.com/doordeck/doordeck-headless-sdk-flutter'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Doordeck' => 'developers@doordeck.com' }
  s.source           = { :git => 'https://github.com/doordeck/doordeck-headless-sdk-flutter.git', :tag => "#{s.version}" }
  s.source_files     = 'Classes/**/*'
  s.dependency 'Flutter'
  s.platform = :ios, '15.6'

  # The native Doordeck SDK is a binary xcframework published for SPM only
  # (doordeck/doordeck-headless-sdk-spm): the DoordeckSDK pod stopped at 0.224.0.
  # It is fetched from the same CDN location the SPM package points at, checked
  # against the pinned checksum and vendored. The download runs while the podspec
  # is evaluated because Flutter installs plugins as development pods (`:path`),
  # for which CocoaPods does not run `prepare_command`.
  ensure_doordeck_sdk.call
  s.vendored_frameworks = "#{doordeck_sdk_dir}/DoordeckSDK.xcframework"

  # The xcframework ships an arm64 simulator slice only, and Flutter.framework has no i386 slice.
  # Apps must exclude x86_64 from simulator builds as well: see the README.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386 x86_64' }
  s.swift_version = '5.0'
end
