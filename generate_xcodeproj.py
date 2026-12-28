#!/usr/bin/env python3
"""Generate toolbox.xcodeproj/project.pbxproj from the file tree."""
import os, hashlib, uuid, json

PROJECT_NAME = "toolbox"
BUNDLE_ID = "com.rdiol12.toolbox"
DEPLOY_TARGET = "17.0"
BRIDGING_HEADER = "Bridge/Toolbox-Bridging-Header.h"
ENTITLEMENTS = "Config/toolbox.entitlements"

# Deterministic UUID from path
def make_id(seed):
    return hashlib.md5(seed.encode()).hexdigest()[:24].upper()

# Collect all source files
def collect_files(root):
    swift, objc, headers, resources, hwx = [], [], [], [], []
    for dirpath, _, filenames in os.walk(root):
        rel_dir = os.path.relpath(dirpath, root)
        if rel_dir.startswith('.') or rel_dir.startswith('build') or '.xcodeproj' in rel_dir:
            continue
        for f in sorted(filenames):
            rel = os.path.join(rel_dir, f) if rel_dir != '.' else f
            ext = os.path.splitext(f)[1].lower()
            if ext == '.swift':
                swift.append(rel)
            elif ext == '.m':
                objc.append(rel)
            elif ext == '.h':
                headers.append(rel)
            elif ext == '.hwx':
                hwx.append(rel)
            elif ext == '.strings':
                resources.append(rel)
            elif ext == '.plist' and rel == 'Info.plist':
                pass  # handled separately
            elif ext in ('.png', '.jpg', '.svg', '.json', '.txt', '.entitlements'):
                resources.append(rel)
    return swift, objc, headers, resources, hwx

def gen_project(root):
    swift_files, objc_files, header_files, resource_files, hwx_files = collect_files(root)
    all_sources = swift_files + objc_files
    all_resources = resource_files + hwx_files

    # IDs
    project_id = make_id("project")
    main_group_id = make_id("mainGroup")
    sources_group_id = make_id("sourcesGroup")
    resources_group_id = make_id("resourcesGroup")
    frameworks_group_id = make_id("frameworksGroup")
    products_group_id = make_id("productsGroup")
    target_id = make_id("target")
    product_id = make_id("product")
    build_config_list_project = make_id("buildConfigListProject")
    build_config_list_target = make_id("buildConfigListTarget")
    debug_config_project = make_id("debugConfigProject")
    release_config_project = make_id("releaseConfigProject")
    debug_config_target = make_id("debugConfigTarget")
    release_config_target = make_id("releaseConfigTarget")
    sources_phase_id = make_id("sourcesPhase")
    resources_phase_id = make_id("resourcesPhase")
    frameworks_phase_id = make_id("frameworksPhase")
    corenfc_id = make_id("CoreNFC")
    corenfc_build_id = make_id("CoreNFCBuild")

    # Build file refs and build files
    file_refs = {}
    build_files_sources = {}
    build_files_resources = {}

    for f in all_sources:
        ref_id = make_id(f"ref_{f}")
        build_id = make_id(f"build_{f}")
        file_refs[f] = ref_id
        build_files_sources[f] = build_id

    for f in all_resources:
        ref_id = make_id(f"ref_{f}")
        build_id = make_id(f"build_res_{f}")
        file_refs[f] = ref_id
        build_files_resources[f] = build_id

    for f in header_files:
        ref_id = make_id(f"ref_{f}")
        file_refs[f] = ref_id

    # Determine file type
    def file_type(path):
        ext = os.path.splitext(path)[1].lower()
        types = {
            '.swift': 'sourcecode.swift',
            '.m': 'sourcecode.c.objc',
            '.h': 'sourcecode.c.h',
            '.plist': 'text.plist.xml',
            '.strings': 'text.plist.strings',
            '.png': 'image.png',
            '.jpg': 'image.jpeg',
            '.svg': 'image.svg',
            '.json': 'text.json',
            '.txt': 'text',
            '.hwx': 'file',
            '.entitlements': 'text.plist.entitlements',
            '.sh': 'text.script.sh',
        }
        return types.get(ext, 'file')

    lines = []
    w = lines.append

    w('// !$*UTF8*$!')
    w('{')
    w('\tarchiveVersion = 1;')
    w('\tclasses = {')
    w('\t};')
    w('\tobjectVersion = 56;')
    w('\tobjects = {')
    w('')

    # PBXBuildFile
    w('/* Begin PBXBuildFile section */')
    for f, bid in build_files_sources.items():
        w(f'\t\t{bid} /* {os.path.basename(f)} */ = {{isa = PBXBuildFile; fileRef = {file_refs[f]}; }};')
    for f, bid in build_files_resources.items():
        w(f'\t\t{bid} /* {os.path.basename(f)} */ = {{isa = PBXBuildFile; fileRef = {file_refs[f]}; }};')
    w(f'\t\t{corenfc_build_id} /* CoreNFC.framework */ = {{isa = PBXBuildFile; fileRef = {corenfc_id}; settings = {{ATTRIBUTES = (Weak, ); }}; }};')
    w('/* End PBXBuildFile section */')
    w('')

    # PBXFileReference
    w('/* Begin PBXFileReference section */')
    for f, rid in file_refs.items():
        ft = file_type(f)
        w(f'\t\t{rid} /* {os.path.basename(f)} */ = {{isa = PBXFileReference; lastKnownFileType = {ft}; path = "{f}"; sourceTree = "<group>"; }};')
    w(f'\t\t{product_id} /* {PROJECT_NAME}.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = "{PROJECT_NAME}.app"; sourceTree = BUILT_PRODUCTS_DIR; }};')
    w(f'\t\t{corenfc_id} /* CoreNFC.framework */ = {{isa = PBXFileReference; lastKnownFileType = wrapper.framework; name = CoreNFC.framework; path = System/Library/Frameworks/CoreNFC.framework; sourceTree = SDKROOT; }};')
    w('/* End PBXFileReference section */')
    w('')

    # PBXGroup
    w('/* Begin PBXGroup section */')
    # Main group
    all_file_ids = [file_refs[f] for f in sorted(file_refs.keys())]
    children_str = '; '.join(all_file_ids)
    w(f'\t\t{main_group_id} = {{')
    w(f'\t\t\tisa = PBXGroup;')
    w(f'\t\t\tchildren = (')
    # Group by top-level folders
    top_dirs = sorted(set(f.split('/')[0] for f in file_refs.keys() if '/' in f))
    for d in top_dirs:
        gid = make_id(f"group_{d}")
        w(f'\t\t\t\t{gid} /* {d} */,')
    # Top-level files
    for f in sorted(f for f in file_refs.keys() if '/' not in f):
        w(f'\t\t\t\t{file_refs[f]} /* {f} */,')
    w(f'\t\t\t\t{products_group_id} /* Products */,')
    w(f'\t\t\t\t{frameworks_group_id} /* Frameworks */,')
    w(f'\t\t\t);')
    w(f'\t\t\tsourceTree = "<group>";')
    w(f'\t\t}};')

    # Products group
    w(f'\t\t{products_group_id} = {{')
    w(f'\t\t\tisa = PBXGroup;')
    w(f'\t\t\tchildren = ({product_id});')
    w(f'\t\t\tname = Products;')
    w(f'\t\t\tsourceTree = "<group>";')
    w(f'\t\t}};')

    # Frameworks group
    w(f'\t\t{frameworks_group_id} = {{')
    w(f'\t\t\tisa = PBXGroup;')
    w(f'\t\t\tchildren = ({corenfc_id});')
    w(f'\t\t\tname = Frameworks;')
    w(f'\t\t\tsourceTree = "<group>";')
    w(f'\t\t}};')

    # Subgroups for each top-level directory
    for d in top_dirs:
        gid = make_id(f"group_{d}")
        members = sorted(f for f in file_refs.keys() if f.startswith(d + '/'))
        w(f'\t\t{gid} = {{')
        w(f'\t\t\tisa = PBXGroup;')
        w(f'\t\t\tchildren = (')
        for f in members:
            w(f'\t\t\t\t{file_refs[f]} /* {os.path.basename(f)} */,')
        w(f'\t\t\t);')
        w(f'\t\t\tpath = "{d}";')
        w(f'\t\t\tsourceTree = "<group>";')
        w(f'\t\t}};')

    w('/* End PBXGroup section */')
    w('')

    # PBXNativeTarget
    w('/* Begin PBXNativeTarget section */')
    w(f'\t\t{target_id} = {{')
    w(f'\t\t\tisa = PBXNativeTarget;')
    w(f'\t\t\tbuildConfigurationList = {build_config_list_target};')
    w(f'\t\t\tbuildPhases = ({sources_phase_id}, {resources_phase_id}, {frameworks_phase_id});')
    w(f'\t\t\tbuildRules = ();')
    w(f'\t\t\tdependencies = ();')
    w(f'\t\t\tname = {PROJECT_NAME};')
    w(f'\t\t\tproductName = {PROJECT_NAME};')
    w(f'\t\t\tproductReference = {product_id};')
    w(f'\t\t\tproductType = "com.apple.product-type.application";')
    w(f'\t\t}};')
    w('/* End PBXNativeTarget section */')
    w('')

    # PBXProject
    w('/* Begin PBXProject section */')
    w(f'\t\t{project_id} = {{')
    w(f'\t\t\tisa = PBXProject;')
    w(f'\t\t\tbuildConfigurationList = {build_config_list_project};')
    w(f'\t\t\tcompatibilityVersion = "Xcode 14.0";')
    w(f'\t\t\tdevelopmentRegion = en;')
    w(f'\t\t\thasScannedForEncodings = 0;')
    w(f'\t\t\tknownRegions = (en, "zh-Hans", "zh-Hant");')
    w(f'\t\t\tmainGroup = {main_group_id};')
    w(f'\t\t\tproductRefGroup = {products_group_id};')
    w(f'\t\t\tprojectDirPath = "";')
    w(f'\t\t\tprojectRoot = "";')
    w(f'\t\t\ttargets = ({target_id});')
    w(f'\t\t}};')
    w('/* End PBXProject section */')
    w('')

    # PBXSourcesBuildPhase
    w('/* Begin PBXSourcesBuildPhase section */')
    w(f'\t\t{sources_phase_id} = {{')
    w(f'\t\t\tisa = PBXSourcesBuildPhase;')
    w(f'\t\t\tbuildActionMask = 2147483647;')
    w(f'\t\t\tfiles = (')
    for f, bid in sorted(build_files_sources.items()):
        w(f'\t\t\t\t{bid} /* {os.path.basename(f)} */,')
    w(f'\t\t\t);')
    w(f'\t\t\trunOnlyForDeploymentPostprocessing = 0;')
    w(f'\t\t}};')
    w('/* End PBXSourcesBuildPhase section */')
    w('')

    # PBXResourcesBuildPhase
    w('/* Begin PBXResourcesBuildPhase section */')
    w(f'\t\t{resources_phase_id} = {{')
    w(f'\t\t\tisa = PBXResourcesBuildPhase;')
    w(f'\t\t\tbuildActionMask = 2147483647;')
    w(f'\t\t\tfiles = (')
    for f, bid in sorted(build_files_resources.items()):
        w(f'\t\t\t\t{bid} /* {os.path.basename(f)} */,')
    w(f'\t\t\t);')
    w(f'\t\t\trunOnlyForDeploymentPostprocessing = 0;')
    w(f'\t\t}};')
    w('/* End PBXResourcesBuildPhase section */')
    w('')

    # PBXFrameworksBuildPhase
    w('/* Begin PBXFrameworksBuildPhase section */')
    w(f'\t\t{frameworks_phase_id} = {{')
    w(f'\t\t\tisa = PBXFrameworksBuildPhase;')
    w(f'\t\t\tbuildActionMask = 2147483647;')
    w(f'\t\t\tfiles = ({corenfc_build_id});')
    w(f'\t\t\trunOnlyForDeploymentPostprocessing = 0;')
    w(f'\t\t}};')
    w('/* End PBXFrameworksBuildPhase section */')
    w('')

    # XCBuildConfiguration
    w('/* Begin XCBuildConfiguration section */')
    # Project-level Debug
    w(f'\t\t{debug_config_project} = {{')
    w(f'\t\t\tisa = XCBuildConfiguration;')
    w(f'\t\t\tbuildSettings = {{')
    w(f'\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;')
    w(f'\t\t\t\tCLANG_CXX_LANGUAGE_STANDARD = "gnu++20";')
    w(f'\t\t\t\tCLANG_ENABLE_MODULES = YES;')
    w(f'\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;')
    w(f'\t\t\t\tCOPY_PHASE_STRIP = NO;')
    w(f'\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;')
    w(f'\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;')
    w(f'\t\t\t\tGCC_OPTIMIZATION_LEVEL = 0;')
    w(f'\t\t\t\tGCC_PREPROCESSOR_DEFINITIONS = ("DEBUG=1", "$(inherited)");')
    w(f'\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = {DEPLOY_TARGET};')
    w(f'\t\t\t\tMTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;')
    w(f'\t\t\t\tONLY_ACTIVE_ARCH = YES;')
    w(f'\t\t\t\tSDKROOT = iphoneos;')
    w(f'\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;')
    w(f'\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-Onone";')
    w(f'\t\t\t}};')
    w(f'\t\t\tname = Debug;')
    w(f'\t\t}};')

    # Project-level Release
    w(f'\t\t{release_config_project} = {{')
    w(f'\t\t\tisa = XCBuildConfiguration;')
    w(f'\t\t\tbuildSettings = {{')
    w(f'\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;')
    w(f'\t\t\t\tCLANG_CXX_LANGUAGE_STANDARD = "gnu++20";')
    w(f'\t\t\t\tCLANG_ENABLE_MODULES = YES;')
    w(f'\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;')
    w(f'\t\t\t\tCOPY_PHASE_STRIP = NO;')
    w(f'\t\t\t\tDEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";')
    w(f'\t\t\t\tENABLE_NS_ASSERTIONS = NO;')
    w(f'\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;')
    w(f'\t\t\t\tGCC_OPTIMIZATION_LEVEL = s;')
    w(f'\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = {DEPLOY_TARGET};')
    w(f'\t\t\t\tMTL_ENABLE_DEBUG_INFO = NO;')
    w(f'\t\t\t\tSDKROOT = iphoneos;')
    w(f'\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;')
    w(f'\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-O";')
    w(f'\t\t\t\tVALIDATE_PRODUCT = YES;')
    w(f'\t\t\t}};')
    w(f'\t\t\tname = Release;')
    w(f'\t\t}};')

    # Target-level Debug
    w(f'\t\t{debug_config_target} = {{')
    w(f'\t\t\tisa = XCBuildConfiguration;')
    w(f'\t\t\tbuildSettings = {{')
    w(f'\t\t\t\tASSTMGR_FILTER_WARNINGS_FOR_MISSING_ASSETS = NO;')
    w(f'\t\t\t\tCODE_SIGN_ENTITLEMENTS = "{ENTITLEMENTS}";')
    w(f'\t\t\t\tCODE_SIGN_STYLE = Manual;')
    w(f'\t\t\t\tCURRENT_PROJECT_VERSION = 1;')
    w(f'\t\t\t\tGENERATE_INFOPLIST_FILE = NO;')
    w(f'\t\t\t\tINFOPLIST_FILE = Info.plist;')
    w(f'\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = {DEPLOY_TARGET};')
    w(f'\t\t\t\tLD_RUNPATH_SEARCH_PATHS = "$(inherited) @executable_path/Frameworks";')
    w(f'\t\t\t\tMARKETING_VERSION = 1.0.0;')
    w(f'\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = "{BUNDLE_ID}";')
    w(f'\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";')
    w(f'\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;')
    w(f'\t\t\t\tSWIFT_OBJC_BRIDGING_HEADER = "{BRIDGING_HEADER}";')
    w(f'\t\t\t\tSWIFT_VERSION = 5.0;')
    w(f'\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";')
    w(f'\t\t\t}};')
    w(f'\t\t\tname = Debug;')
    w(f'\t\t}};')

    # Target-level Release
    w(f'\t\t{release_config_target} = {{')
    w(f'\t\t\tisa = XCBuildConfiguration;')
    w(f'\t\t\tbuildSettings = {{')
    w(f'\t\t\t\tASSTMGR_FILTER_WARNINGS_FOR_MISSING_ASSETS = NO;')
    w(f'\t\t\t\tCODE_SIGN_ENTITLEMENTS = "{ENTITLEMENTS}";')
    w(f'\t\t\t\tCODE_SIGN_STYLE = Manual;')
    w(f'\t\t\t\tCURRENT_PROJECT_VERSION = 1;')
    w(f'\t\t\t\tGENERATE_INFOPLIST_FILE = NO;')
    w(f'\t\t\t\tINFOPLIST_FILE = Info.plist;')
    w(f'\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = {DEPLOY_TARGET};')
    w(f'\t\t\t\tLD_RUNPATH_SEARCH_PATHS = "$(inherited) @executable_path/Frameworks";')
    w(f'\t\t\t\tMARKETING_VERSION = 1.0.0;')
    w(f'\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = "{BUNDLE_ID}";')
    w(f'\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";')
    w(f'\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;')
    w(f'\t\t\t\tSWIFT_OBJC_BRIDGING_HEADER = "{BRIDGING_HEADER}";')
    w(f'\t\t\t\tSWIFT_VERSION = 5.0;')
    w(f'\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";')
    w(f'\t\t\t}};')
    w(f'\t\t\tname = Release;')
    w(f'\t\t}};')
    w('/* End XCBuildConfiguration section */')
    w('')

    # XCConfigurationList
    w('/* Begin XCConfigurationList section */')
    w(f'\t\t{build_config_list_project} = {{')
    w(f'\t\t\tisa = XCConfigurationList;')
    w(f'\t\t\tbuildConfigurations = ({debug_config_project}, {release_config_project});')
    w(f'\t\t\tdefaultConfigurationIsVisible = 0;')
    w(f'\t\t\tdefaultConfigurationName = Release;')
    w(f'\t\t}};')
    w(f'\t\t{build_config_list_target} = {{')
    w(f'\t\t\tisa = XCConfigurationList;')
    w(f'\t\t\tbuildConfigurations = ({debug_config_target}, {release_config_target});')
    w(f'\t\t\tdefaultConfigurationIsVisible = 0;')
    w(f'\t\t\tdefaultConfigurationName = Release;')
    w(f'\t\t}};')
    w('/* End XCConfigurationList section */')
    w('')

    w('\t};')
    w(f'\trootObject = {project_id};')
    w('}')

    return '\n'.join(lines)

if __name__ == '__main__':
    root = os.path.dirname(os.path.abspath(__file__))
    proj_dir = os.path.join(root, f'{PROJECT_NAME}.xcodeproj')
    os.makedirs(proj_dir, exist_ok=True)

    # Scheme
    scheme_dir = os.path.join(proj_dir, 'xcshareddata', 'xcschemes')
    os.makedirs(scheme_dir, exist_ok=True)

    content = gen_project(root)
    with open(os.path.join(proj_dir, 'project.pbxproj'), 'w') as f:
        f.write(content)

    # Write scheme
    target_id = make_id("target")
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
   <TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES" shouldAutocreateTestPlan="YES">
   </TestAction>
   <LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES">
      <BuildableProductRunnable runnableDebuggingMode="0">
         <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{target_id}" BuildableName="{PROJECT_NAME}.app" BlueprintName="{PROJECT_NAME}" ReferencedContainer="container:{PROJECT_NAME}.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" savedToolIdentifier="" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES">
      <BuildableProductRunnable runnableDebuggingMode="0">
         <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{target_id}" BuildableName="{PROJECT_NAME}.app" BlueprintName="{PROJECT_NAME}" ReferencedContainer="container:{PROJECT_NAME}.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </ProfileAction>
   <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES">
   </ArchiveAction>
</Scheme>'''

    with open(os.path.join(scheme_dir, f'{PROJECT_NAME}.xcscheme'), 'w') as f:
        f.write(scheme)

    print(f"Generated {proj_dir}/project.pbxproj")
    print(f"Generated scheme: {PROJECT_NAME}.xcscheme")
    swift_count = len([f for f in collect_files(root)[0]])
    objc_count = len([f for f in collect_files(root)[1]])
    print(f"Sources: {swift_count} Swift + {objc_count} ObjC")
