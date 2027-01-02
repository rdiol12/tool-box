#!/usr/bin/env python3
"""Generate toolbox.xcodeproj/project.pbxproj from the file tree."""
import os, hashlib

PROJECT_NAME = "toolbox"
BUNDLE_ID = "com.rdiol12.toolbox"
DEPLOY_TARGET = "17.0"
BRIDGING_HEADER = "Bridge/Toolbox-Bridging-Header.h"
ENTITLEMENTS = "Config/toolbox.entitlements"

SKIP_DIRS = {'.git', '.github', 'build', 'toolbox.xcodeproj', '__pycache__', 'docs', 'Artwork', 'utils',
             'Simulator Resources', 'Zebra/Base.lproj'}
SKIP_FILES = {'generate_xcodeproj.py', 'build.sh', 'README.md', 'LICENSE', 'LICENSE.md',
              'Makefile', 'control', 'crowdin.yml', '.gitignore', '.gitmodules',
              'Zebra/Info.plist', 'Zebra/ZBAppDelegate.h', 'Zebra/ZBAppDelegate.m'}

FRAMEWORKS = ['CoreNFC', 'WebKit', 'SafariServices', 'MessageUI', 'UserNotifications', 'MobileCoreServices', 'IOKit', 'IOSurface']
LIBRARIES = ['sqlite3', 'z', 'bz2', 'compression']

HEADER_SEARCH_PATHS = [
    '"$(SRCROOT)/kexploit"',
    '"$(SRCROOT)/kexploit/pe"',
    '"$(SRCROOT)/kexploit/TaskRop"',
    '"$(SRCROOT)/kexploit/terminus_runtime"',
    '"$(SRCROOT)/Zebra"',
    '"$(SRCROOT)/Zebra/Headers"',
    '"$(SRCROOT)/Zebra/Headers/SDWebImage"',
    '"$(SRCROOT)/Zebra/Parsel"',
    '"$(SRCROOT)/Zebra/Extensions"',
    '"$(SRCROOT)/Zebra/Database"',
    '"$(SRCROOT)/Zebra/Downloads"',
    '"$(SRCROOT)/Zebra/Console"',
    '"$(SRCROOT)/Zebra/Queue"',
    '"$(SRCROOT)/Zebra/Theme"',
    '"$(SRCROOT)/Zebra/Tabs"',
    '"$(SRCROOT)/Zebra/Tabs/Home"',
    '"$(SRCROOT)/Zebra/Tabs/Sources"',
    '"$(SRCROOT)/Zebra/Tabs/Packages"',
    '"$(SRCROOT)/Zebra/Tabs/Search"',
    '"$(SRCROOT)/Zebra/Tabs/Changes"',
    '"$(SRCROOT)/Zebra/JSONParsing"',
    '"$(SRCROOT)/Zebra/Keychain"',
    '"$(SRCROOT)/Bridge"',
    '"$(SRCROOT)/Hooking"',
    '"$(SRCROOT)/tweaks"',
    '"$(SRCROOT)/Core"',
    '"$(SRCROOT)/Core/cyanide_home"',
]

def make_id(seed):
    return hashlib.md5(seed.encode()).hexdigest()[:24].upper()

def should_skip(rel_path):
    parts = rel_path.split('/')
    for p in parts:
        if p in SKIP_DIRS or p.startswith('.'):
            return True
    if rel_path in SKIP_FILES:
        return True
    return False

def collect_files(root):
    sources, resources, headers = [], [], []
    xcassets_found = set()
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS and not d.startswith('.') and '.xcodeproj' not in d]
        rel_dir = os.path.relpath(dirpath, root)
        # Skip anything inside .xcassets, .lproj within Zebra (use ours), storyboards/xibs dirs
        if '.xcassets' in rel_dir:
            # Record the xcassets root directory, skip individual files
            parts = rel_dir.split('/')
            xc_idx = next((i for i, p in enumerate(parts) if p.endswith('.xcassets')), None)
            if xc_idx is not None:
                xc_path = '/'.join(parts[:xc_idx+1])
                xcassets_found.add(xc_path)
            continue
        for f in sorted(filenames):
            rel = os.path.join(rel_dir, f) if rel_dir != '.' else f
            if should_skip(rel):
                continue
            ext = os.path.splitext(f)[1].lower()
            if ext in ('.swift', '.m', '.c'):
                sources.append(rel)
            elif ext == '.h':
                headers.append(rel)
            elif ext in ('.storyboard', '.xib', '.strings', '.hwx', '.pack', '.list'):
                resources.append(rel)
            elif ext in ('.png', '.jpg', '.jpeg') and '.xcassets' not in rel:
                resources.append(rel)
            elif ext == '.entitlements':
                pass
    # Add xcassets as folder references (one entry per .xcassets dir)
    for xc in sorted(xcassets_found):
        resources.append(xc)
    return sources, resources, headers

def file_type(path):
    ext = os.path.splitext(path)[1].lower()
    types = {
        '.swift': 'sourcecode.swift', '.m': 'sourcecode.c.objc', '.c': 'sourcecode.c.c',
        '.h': 'sourcecode.c.h', '.plist': 'text.plist.xml', '.strings': 'text.plist.strings',
        '.storyboard': 'file.storyboard', '.xib': 'file.xib',
        '.png': 'image.png', '.jpg': 'image.jpeg', '.pdf': 'image.pdf',
        '.json': 'text.json', '.hwx': 'file', '.xcassets': 'folder.assetcatalog',
        '.entitlements': 'text.plist.entitlements', '.pack': 'file', '.list': 'file',
    }
    return types.get(ext, 'file')

def gen_project(root):
    sources, resources, headers = collect_files(root)
    print(f"Sources: {len([s for s in sources if s.endswith('.swift')])} Swift + "
          f"{len([s for s in sources if s.endswith('.m')])} ObjC + "
          f"{len([s for s in sources if s.endswith('.c')])} C")
    print(f"Resources: {len(resources)}")
    print(f"Headers: {len(headers)}")

    # IDs
    project_id = make_id("project")
    main_group_id = make_id("mainGroup")
    products_group_id = make_id("productsGroup")
    frameworks_group_id = make_id("frameworksGroup")
    target_id = make_id("target")
    product_id = make_id("product")
    bcl_project = make_id("bclProject")
    bcl_target = make_id("bclTarget")
    debug_proj = make_id("debugProj")
    release_proj = make_id("releaseProj")
    debug_tgt = make_id("debugTgt")
    release_tgt = make_id("releaseTgt")
    sources_phase = make_id("sourcesPhase")
    resources_phase = make_id("resourcesPhase")
    frameworks_phase = make_id("frameworksPhase")

    file_refs = {}
    build_sources = {}
    build_resources = {}

    for f in sources:
        file_refs[f] = make_id(f"ref_{f}")
        build_sources[f] = make_id(f"build_{f}")
    for f in resources:
        file_refs[f] = make_id(f"ref_{f}")
        build_resources[f] = make_id(f"build_res_{f}")
    for f in headers:
        file_refs[f] = make_id(f"ref_{f}")

    # Framework refs
    fw_refs = {}
    fw_builds = {}
    for fw in FRAMEWORKS:
        fw_refs[fw] = make_id(f"fwref_{fw}")
        fw_builds[fw] = make_id(f"fwbuild_{fw}")

    lib_refs = {}
    lib_builds = {}
    for lib in LIBRARIES:
        lib_refs[lib] = make_id(f"libref_{lib}")
        lib_builds[lib] = make_id(f"libbuild_{lib}")

    L = []
    w = L.append

    w('// !$*UTF8*$!')
    w('{')
    w('\tarchiveVersion = 1;')
    w('\tclasses = {};')
    w('\tobjectVersion = 56;')
    w('\tobjects = {')

    # PBXBuildFile
    w('/* Begin PBXBuildFile section */')
    for f, bid in sorted(build_sources.items()):
        w(f'\t\t{bid} = {{isa = PBXBuildFile; fileRef = {file_refs[f]}; }};')
    for f, bid in sorted(build_resources.items()):
        w(f'\t\t{bid} = {{isa = PBXBuildFile; fileRef = {file_refs[f]}; }};')
    for fw in FRAMEWORKS:
        attr = ' settings = {ATTRIBUTES = (Weak, ); };' if fw == 'CoreNFC' else ''
        w(f'\t\t{fw_builds[fw]} = {{isa = PBXBuildFile; fileRef = {fw_refs[fw]};{attr} }};')
    for lib in LIBRARIES:
        w(f'\t\t{lib_builds[lib]} = {{isa = PBXBuildFile; fileRef = {lib_refs[lib]}; }};')
    w('/* End PBXBuildFile section */')

    # PBXFileReference — use SOURCE_ROOT so paths are absolute from project root
    w('/* Begin PBXFileReference section */')
    for f, rid in sorted(file_refs.items()):
        ft = file_type(f)
        name = os.path.basename(f)
        w(f'\t\t{rid} = {{isa = PBXFileReference; lastKnownFileType = {ft}; name = "{name}"; path = "{f}"; sourceTree = SOURCE_ROOT; }};')
    w(f'\t\t{product_id} = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = "{PROJECT_NAME}.app"; sourceTree = BUILT_PRODUCTS_DIR; }};')
    for fw in FRAMEWORKS:
        w(f'\t\t{fw_refs[fw]} = {{isa = PBXFileReference; lastKnownFileType = wrapper.framework; name = {fw}.framework; path = System/Library/Frameworks/{fw}.framework; sourceTree = SDKROOT; }};')
    for lib in LIBRARIES:
        w(f'\t\t{lib_refs[lib]} = {{isa = PBXFileReference; lastKnownFileType = "compiled.mach-o.dylib"; name = "lib{lib}.tbd"; path = "usr/lib/lib{lib}.tbd"; sourceTree = SDKROOT; }};')
    w('/* End PBXFileReference section */')

    # PBXGroup
    w('/* Begin PBXGroup section */')
    all_paths = list(file_refs.keys())
    top_dirs = sorted(set(p.split('/')[0] for p in all_paths if '/' in p))
    top_files = sorted(p for p in all_paths if '/' not in p)

    w(f'\t\t{main_group_id} = {{')
    w(f'\t\t\tisa = PBXGroup; children = (')
    for d in top_dirs:
        w(f'\t\t\t\t{make_id(f"group_{d}")},')
    for f in top_files:
        w(f'\t\t\t\t{file_refs[f]},')
    w(f'\t\t\t\t{products_group_id}, {frameworks_group_id},')
    w(f'\t\t\t); sourceTree = "<group>"; }};')

    w(f'\t\t{products_group_id} = {{ isa = PBXGroup; children = ({product_id}); name = Products; sourceTree = "<group>"; }};')

    fw_children = ', '.join(fw_refs[fw] for fw in FRAMEWORKS) + ', ' + ', '.join(lib_refs[lib] for lib in LIBRARIES)
    w(f'\t\t{frameworks_group_id} = {{ isa = PBXGroup; children = ({fw_children}); name = Frameworks; sourceTree = "<group>"; }};')

    for d in top_dirs:
        gid = make_id(f"group_{d}")
        members = sorted(f for f in all_paths if f.startswith(d + '/'))
        w(f'\t\t{gid} = {{ isa = PBXGroup; children = (')
        for m in members:
            w(f'\t\t\t{file_refs[m]},')
        w(f'\t\t); name = "{d}"; sourceTree = "<group>"; }};')

    w('/* End PBXGroup section */')

    # PBXNativeTarget
    w('/* Begin PBXNativeTarget section */')
    w(f'\t\t{target_id} = {{ isa = PBXNativeTarget; buildConfigurationList = {bcl_target}; buildPhases = ({sources_phase}, {resources_phase}, {frameworks_phase}); buildRules = (); dependencies = (); name = {PROJECT_NAME}; productName = {PROJECT_NAME}; productReference = {product_id}; productType = "com.apple.product-type.application"; }};')
    w('/* End PBXNativeTarget section */')

    # PBXProject
    w('/* Begin PBXProject section */')
    w(f'\t\t{project_id} = {{ isa = PBXProject; buildConfigurationList = {bcl_project}; compatibilityVersion = "Xcode 14.0"; developmentRegion = en; hasScannedForEncodings = 0; knownRegions = (en, "zh-Hans", "zh-Hant", Base); mainGroup = {main_group_id}; productRefGroup = {products_group_id}; projectDirPath = ""; projectRoot = ""; targets = ({target_id}); }};')
    w('/* End PBXProject section */')

    # Build phases
    w('/* Begin PBXSourcesBuildPhase section */')
    w(f'\t\t{sources_phase} = {{ isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = (')
    for f, bid in sorted(build_sources.items()):
        w(f'\t\t\t{bid},')
    w(f'\t\t); runOnlyForDeploymentPostprocessing = 0; }};')
    w('/* End PBXSourcesBuildPhase section */')

    w('/* Begin PBXResourcesBuildPhase section */')
    w(f'\t\t{resources_phase} = {{ isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = (')
    for f, bid in sorted(build_resources.items()):
        w(f'\t\t\t{bid},')
    w(f'\t\t); runOnlyForDeploymentPostprocessing = 0; }};')
    w('/* End PBXResourcesBuildPhase section */')

    w('/* Begin PBXFrameworksBuildPhase section */')
    fw_build_ids = ', '.join(fw_builds[fw] for fw in FRAMEWORKS) + ', ' + ', '.join(lib_builds[lib] for lib in LIBRARIES)
    w(f'\t\t{frameworks_phase} = {{ isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = ({fw_build_ids}); runOnlyForDeploymentPostprocessing = 0; }};')
    w('/* End PBXFrameworksBuildPhase section */')

    # Build settings — must be properly formatted multi-line plist
    hsp_items = ', '.join(HEADER_SEARCH_PATHS)

    def write_config(cid, name, settings):
        w(f'\t\t{cid} /* {name} */ = {{')
        w(f'\t\t\tisa = XCBuildConfiguration;')
        w(f'\t\t\tbuildSettings = {{')
        for k, v in settings:
            w(f'\t\t\t\t{k} = {v};')
        w(f'\t\t\t}};')
        w(f'\t\t\tname = {name};')
        w(f'\t\t}};')

    proj_common = [
        ('ALWAYS_SEARCH_USER_PATHS', 'NO'),
        ('CLANG_CXX_LANGUAGE_STANDARD', '"gnu++20"'),
        ('CLANG_ENABLE_MODULES', 'YES'),
        ('CLANG_ENABLE_OBJC_ARC', 'YES'),
        ('CLANG_WARN_UNREACHABLE_CODE', 'YES'),
        ('CLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF', 'YES'),
        ('COPY_PHASE_STRIP', 'NO'),
        ('ENABLE_STRICT_OBJC_MSGSEND', 'YES'),
        ('GCC_NO_COMMON_BLOCKS', 'YES'),
        ('GCC_WARN_ABOUT_RETURN_TYPE', 'YES'),
        ('GCC_WARN_UNINITIALIZED_AUTOS', 'YES_AGGRESSIVE'),
        ('IPHONEOS_DEPLOYMENT_TARGET', DEPLOY_TARGET),
        ('SDKROOT', 'iphoneos'),
        ('HEADER_SEARCH_PATHS', f'(\n\t\t\t\t\t{hsp_items},\n\t\t\t\t)'),
    ]

    tgt_common = [
        ('CODE_SIGN_ENTITLEMENTS', f'"{ENTITLEMENTS}"'),
        ('CODE_SIGN_STYLE', 'Manual'),
        ('CURRENT_PROJECT_VERSION', '1'),
        ('GENERATE_INFOPLIST_FILE', 'NO'),
        ('INFOPLIST_FILE', 'Info.plist'),
        ('IPHONEOS_DEPLOYMENT_TARGET', DEPLOY_TARGET),
        ('LD_RUNPATH_SEARCH_PATHS', '"$(inherited) @executable_path/Frameworks"'),
        ('MARKETING_VERSION', '1.0.0'),
        ('OTHER_LDFLAGS', '("-lsqlite3", "-lz", "-lbz2", "-lcompression")'),
        ('PRODUCT_BUNDLE_IDENTIFIER', f'"{BUNDLE_ID}"'),
        ('PRODUCT_NAME', '"$(TARGET_NAME)"'),
        ('SWIFT_EMIT_LOC_STRINGS', 'YES'),
        ('SWIFT_OBJC_BRIDGING_HEADER', f'"{BRIDGING_HEADER}"'),
        ('SWIFT_VERSION', '5.0'),
        ('TARGETED_DEVICE_FAMILY', '"1,2"'),
    ]

    w('/* Begin XCBuildConfiguration section */')
    write_config(debug_proj, 'Debug', proj_common + [
        ('DEBUG_INFORMATION_FORMAT', 'dwarf'),
        ('GCC_OPTIMIZATION_LEVEL', '0'),
        ('GCC_PREPROCESSOR_DEFINITIONS', '("DEBUG=1", "DEB_ARCH=\\"iphoneos-arm64\\"", "$(inherited)")'),
        ('MTL_ENABLE_DEBUG_INFO', 'INCLUDE_SOURCE'),
        ('ONLY_ACTIVE_ARCH', 'YES'),
        ('SWIFT_ACTIVE_COMPILATION_CONDITIONS', 'DEBUG'),
        ('SWIFT_OPTIMIZATION_LEVEL', '"-Onone"'),
    ])
    write_config(release_proj, 'Release', proj_common + [
        ('DEBUG_INFORMATION_FORMAT', '"dwarf-with-dsym"'),
        ('ENABLE_NS_ASSERTIONS', 'NO'),
        ('GCC_PREPROCESSOR_DEFINITIONS', '("DEB_ARCH=\\"iphoneos-arm64\\"", "$(inherited)")'),
        ('GCC_OPTIMIZATION_LEVEL', 's'),
        ('MTL_ENABLE_DEBUG_INFO', 'NO'),
        ('SWIFT_COMPILATION_MODE', 'wholemodule'),
        ('SWIFT_OPTIMIZATION_LEVEL', '"-O"'),
        ('VALIDATE_PRODUCT', 'YES'),
    ])
    write_config(debug_tgt, 'Debug', tgt_common)
    write_config(release_tgt, 'Release', tgt_common)
    w('/* End XCBuildConfiguration section */')

    w('/* Begin XCConfigurationList section */')
    w(f'\t\t{bcl_project} = {{ isa = XCConfigurationList; buildConfigurations = ({debug_proj}, {release_proj}); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; }};')
    w(f'\t\t{bcl_target} = {{ isa = XCConfigurationList; buildConfigurations = ({debug_tgt}, {release_tgt}); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; }};')
    w('/* End XCConfigurationList section */')

    w('\t};')
    w(f'\trootObject = {project_id};')
    w('}')
    return '\n'.join(L)

if __name__ == '__main__':
    root = os.path.dirname(os.path.abspath(__file__))
    proj_dir = os.path.join(root, f'{PROJECT_NAME}.xcodeproj')
    os.makedirs(proj_dir, exist_ok=True)

    content = gen_project(root)
    with open(os.path.join(proj_dir, 'project.pbxproj'), 'w') as f:
        f.write(content)

    # Scheme
    target_id = make_id("target")
    scheme_dir = os.path.join(proj_dir, 'xcshareddata', 'xcschemes')
    os.makedirs(scheme_dir, exist_ok=True)
    scheme = f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1620" version="1.7">
   <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES">
      <BuildActionEntries>
         <BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">
            <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{target_id}" BuildableName="{PROJECT_NAME}.app" BlueprintName="{PROJECT_NAME}" ReferencedContainer="container:{PROJECT_NAME}.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES">
      <BuildableProductRunnable runnableDebuggingMode="0">
         <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{target_id}" BuildableName="{PROJECT_NAME}.app" BlueprintName="{PROJECT_NAME}" ReferencedContainer="container:{PROJECT_NAME}.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES">
      <BuildableProductRunnable runnableDebuggingMode="0">
         <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{target_id}" BuildableName="{PROJECT_NAME}.app" BlueprintName="{PROJECT_NAME}" ReferencedContainer="container:{PROJECT_NAME}.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </ProfileAction>
   <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES" />
</Scheme>'''
    with open(os.path.join(scheme_dir, f'{PROJECT_NAME}.xcscheme'), 'w') as f:
        f.write(scheme)
    print(f"\nGenerated {proj_dir}")
