#ifndef ZB_DEB_ARCH_H
#define ZB_DEB_ARCH_H

// Default Debian architecture, used as a fallback when dpkg does not report
// one (and in the simulator). Defined in a header rather than via a
// string-valued GCC_PREPROCESSOR_DEFINITIONS, because Xcode strips the quotes
// from such build settings, which left DEB_ARCH expanding to the bare tokens
// `iphoneos` `-` `arm64`. Change the value to "iphoneos-arm64e" for arm64e
// (rootless) repos.
#ifndef DEB_ARCH
#define DEB_ARCH "iphoneos-arm64"
#endif

#endif
