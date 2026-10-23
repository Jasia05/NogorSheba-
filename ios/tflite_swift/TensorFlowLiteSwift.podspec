# Local copy of TensorFlowLiteSwift 2.12.0 (tensorflow/lite/swift only), used so
# `pod install` doesn't clone the full ~1.4 GB tensorflow repo. Required by tflite_flutter.
#
# The native runtime (TensorFlowLiteC) is pinned to a NEWER version than this pod's
# own version: tflite_flutter requires `TensorFlowLiteSwift = 2.12.0`, but the 2.12 C
# runtime can't read models that store weights as external buffers (Buffer.offset),
# which recent Ultralytics/LiteRT exports use ("Input tensor N lacks data"). The C API
# used by tflite_flutter's FFI bindings is unchanged between these versions.
tflite_c_version = '2.17.0'

Pod::Spec.new do |s|
  s.name             = 'TensorFlowLiteSwift'
  s.version          = '2.12.0'
  s.authors          = 'Google Inc.'
  s.license          = { :type => 'Apache' }
  s.homepage         = 'https://github.com/tensorflow/tensorflow'
  s.source           = { :git => 'https://github.com/tensorflow/tensorflow.git', :tag => 'v2.12.0' }
  s.summary          = 'TensorFlow Lite for Swift'
  s.ios.deployment_target = '11.0'
  s.swift_version = '5.0'
  s.module_name = 'TensorFlowLite'
  s.static_framework = true

  swift_dir = 'tensorflow/lite/swift/'

  s.pod_target_xcconfig = { 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.user_target_xcconfig = { 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }

  s.default_subspec = 'Core'

  s.subspec 'Core' do |core|
    core.dependency 'TensorFlowLiteC', tflite_c_version
    core.source_files = swift_dir + 'Sources/*.swift'
    core.exclude_files = swift_dir + 'Sources/{CoreML,Metal}Delegate.swift'
  end

  s.subspec 'CoreML' do |coreml|
    coreml.source_files = swift_dir + 'Sources/CoreMLDelegate.swift'
    coreml.dependency 'TensorFlowLiteC/CoreML', tflite_c_version
    coreml.dependency 'TensorFlowLiteSwift/Core', "#{s.version}"
  end

  s.subspec 'Metal' do |metal|
    metal.source_files = swift_dir + 'Sources/MetalDelegate.swift'
    metal.dependency 'TensorFlowLiteC/Metal', tflite_c_version
    metal.dependency 'TensorFlowLiteSwift/Core', "#{s.version}"
  end
end
