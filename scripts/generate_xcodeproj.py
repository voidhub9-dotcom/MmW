#!/usr/bin/env python3
"""Generates RocketProxy.xcodeproj (project.pbxproj + shared schemes) from the source tree.

Run from the repository root after adding or removing source files:

    python3 scripts/generate_xcodeproj.py

Object IDs are derived from stable names, so regenerating produces a minimal diff.
"""
import hashlib
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROJECT = "RocketProxy.xcodeproj"


def oid(*parts):
    return hashlib.md5("/".join(parts).encode()).hexdigest()[:24].upper()


def q(value):
    value = str(value)
    if value and all(c.isalnum() or c in "._/" for c in value):
        return value
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'


def swift_files(directory):
    found = []
    for base, _, files in os.walk(os.path.join(ROOT, directory)):
        for f in files:
            if f.endswith(".swift"):
                found.append(os.path.relpath(os.path.join(base, f), ROOT))
    return sorted(found)


app_sources = swift_files("App")
tunnel_sources = swift_files("PacketTunnel")
shared_sources = swift_files("Shared")
if not app_sources or not tunnel_sources or not shared_sources:
    sys.exit("source directories missing")

other_files = [
    "App/Assets.xcassets", "App/Info.plist", "App/RocketProxy.entitlements",
    "PacketTunnel/Info.plist", "PacketTunnel/PacketTunnel.entitlements", "Config/Signing.xcconfig",
]

FILE_TYPES = {
    ".swift": "sourcecode.swift", ".plist": "text.plist.xml", ".entitlements": "text.plist.entitlements",
    ".xcassets": "folder.assetcatalog", ".xcconfig": "text.xcconfig",
}

TARGETS = {
    "RocketProxy": {
        "product": "RocketProxy.app", "type": "com.apple.product-type.application", "ftype": "wrapper.application",
        "sources": app_sources + shared_sources, "resources": ["App/Assets.xcassets"],
    },
    "RocketProxyTunnel": {
        "product": "RocketProxyTunnel.appex", "type": "com.apple.product-type.app-extension",
        "ftype": "wrapper.app-extension", "sources": tunnel_sources + shared_sources, "resources": [],
    },
    "RocketProxyLite": {
        "product": "RocketProxyLite.app", "type": "com.apple.product-type.application", "ftype": "wrapper.application",
        "sources": app_sources + shared_sources, "resources": ["App/Assets.xcassets"],
    },
}

COMMON_APP = {
    "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
    "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "AccentColor",
    "GENERATE_INFOPLIST_FILE": "YES",
    "INFOPLIST_FILE": "App/Info.plist",
    "INFOPLIST_KEY_UIApplicationSceneManifest_Generation": "YES",
    "INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents": "YES",
    "INFOPLIST_KEY_UILaunchScreen_Generation": "YES",
    "INFOPLIST_KEY_UIUserInterfaceStyle": "Dark",
    "INFOPLIST_KEY_UISupportedInterfaceOrientations": "UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight",
    "INFOPLIST_KEY_NSLocalNetworkUsageDescription": "RocketProxy listens on your local network only when you enable \"Listen on all interfaces\", so other devices you own can use it as a debugging proxy.",
    "INFOPLIST_KEY_LSApplicationCategoryType": "public.app-category.developer-tools",
    "LD_RUNPATH_SEARCH_PATHS": "$(inherited) @executable_path/Frameworks",
    "SWIFT_EMIT_LOC_STRINGS": "NO",
    "ENABLE_PREVIEWS": "YES",
}

TARGET_SETTINGS = {
    "RocketProxy": dict(COMMON_APP, **{
        "PRODUCT_BUNDLE_IDENTIFIER": "$(ROCKET_BUNDLE_PREFIX).rocketproxy",
        "PRODUCT_NAME": "$(TARGET_NAME)",
        "INFOPLIST_KEY_CFBundleDisplayName": "RocketProxy",
        "CODE_SIGN_ENTITLEMENTS": "App/RocketProxy.entitlements",
    }),
    "RocketProxyTunnel": {
        "PRODUCT_BUNDLE_IDENTIFIER": "$(ROCKET_BUNDLE_PREFIX).rocketproxy.tunnel",
        "PRODUCT_NAME": "$(TARGET_NAME)",
        "GENERATE_INFOPLIST_FILE": "YES",
        "INFOPLIST_FILE": "PacketTunnel/Info.plist",
        "INFOPLIST_KEY_CFBundleDisplayName": "RocketProxy Tunnel",
        "CODE_SIGN_ENTITLEMENTS": "PacketTunnel/PacketTunnel.entitlements",
        "LD_RUNPATH_SEARCH_PATHS": "$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks",
        "SKIP_INSTALL": "YES",
        "SWIFT_EMIT_LOC_STRINGS": "NO",
    },
    "RocketProxyLite": dict(COMMON_APP, **{
        "PRODUCT_BUNDLE_IDENTIFIER": "$(ROCKET_BUNDLE_PREFIX).rocketproxy.lite",
        "PRODUCT_NAME": "$(TARGET_NAME)",
        "INFOPLIST_KEY_CFBundleDisplayName": "RocketProxy Lite",
        "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "$(inherited) ROCKETPROXY_LITE",
        "ROCKET_APP_GROUP": "",
    }),
}

PROJECT_COMMON = {
    "ALWAYS_SEARCH_USER_PATHS": "NO",
    "CLANG_ENABLE_MODULES": "YES",
    "CLANG_ENABLE_OBJC_ARC": "YES",
    "CODE_SIGN_STYLE": "Automatic",
    "COPY_PHASE_STRIP": "NO",
    "CURRENT_PROJECT_VERSION": "1",
    "ENABLE_STRICT_OBJC_MSGSEND": "YES",
    "ENABLE_USER_SCRIPT_SANDBOXING": "YES",
    "GCC_C_LANGUAGE_STANDARD": "gnu17",
    "IPHONEOS_DEPLOYMENT_TARGET": "17.0",
    "MARKETING_VERSION": "1.0.0",
    "SDKROOT": "iphoneos",
    "SWIFT_VERSION": "5.0",
    "TARGETED_DEVICE_FAMILY": "1",
}
PROJECT_CONFIG = {
    "Debug": dict(PROJECT_COMMON, **{
        "DEBUG_INFORMATION_FORMAT": "dwarf",
        "ENABLE_TESTABILITY": "YES",
        "GCC_OPTIMIZATION_LEVEL": "0",
        "ONLY_ACTIVE_ARCH": "YES",
        "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG $(inherited)",
        "SWIFT_OPTIMIZATION_LEVEL": "-Onone",
    }),
    "Release": dict(PROJECT_COMMON, **{
        "DEBUG_INFORMATION_FORMAT": "dwarf-with-dsym",
        "SWIFT_COMPILATION_MODE": "wholemodule",
        "VALIDATE_PRODUCT": "YES",
    }),
}

objects = {}  # id -> (isa, body lines)


def add(object_id, isa, fields):
    objects[object_id] = (isa, fields)


def ftype(path):
    return FILE_TYPES[os.path.splitext(path)[1]]


# File references (path relative to its group; groups mirror directories)
all_files = sorted(set(app_sources + tunnel_sources + shared_sources + other_files))
file_ref = {}
for path in all_files:
    rid = oid("file", path)
    file_ref[path] = rid
    add(rid, "PBXFileReference", [
        ("lastKnownFileType", ftype(path)),
        ("path", os.path.basename(path)),
        ("sourceTree", "<group>"),
    ])

product_ref = {}
for name, t in TARGETS.items():
    rid = oid("product", name)
    product_ref[name] = rid
    add(rid, "PBXFileReference", [
        ("explicitFileType", t["ftype"]),
        ("includeInIndex", "0"),
        ("path", t["product"]),
        ("sourceTree", "BUILT_PRODUCTS_DIR"),
    ])

# Groups
groups = {}


def group_for(directory):
    if directory in groups:
        return groups[directory]
    gid = oid("group", directory)
    groups[directory] = {"id": gid, "children": [], "name": os.path.basename(directory)}
    parent = os.path.dirname(directory)
    if parent:
        group_for(parent)["children"].append(gid)
    return groups[directory]


for path in all_files:
    group_for(os.path.dirname(path))["children"].append(file_ref[path])

main_group = oid("group", "<main>")
products_group = oid("group", "<products>")
top_level = [groups[d]["id"] for d in sorted(groups) if "/" not in d]
for directory, g in groups.items():
    add(g["id"], "PBXGroup", [("children", g["children"]), ("path", g["name"]), ("sourceTree", "<group>")])
add(products_group, "PBXGroup", [("children", list(product_ref.values())), ("name", "Products"), ("sourceTree", "<group>")])
add(main_group, "PBXGroup", [("children", top_level + [products_group]), ("sourceTree", "<group>")])

# Targets
target_ids = {name: oid("target", name) for name in TARGETS}
config_lists = {}
for name, t in TARGETS.items():
    phases = []
    src_files = []
    for path in t["sources"]:
        bid = oid("build", name, path)
        add(bid, "PBXBuildFile", [("fileRef", file_ref[path])])
        src_files.append(bid)
    sources_phase = oid("sources", name)
    add(sources_phase, "PBXSourcesBuildPhase", [("buildActionMask", "2147483647"), ("files", src_files), ("runOnlyForDeploymentPostprocessing", "0")])
    frameworks_phase = oid("frameworks", name)
    add(frameworks_phase, "PBXFrameworksBuildPhase", [("buildActionMask", "2147483647"), ("files", []), ("runOnlyForDeploymentPostprocessing", "0")])
    res_files = []
    for path in t["resources"]:
        bid = oid("build", name, path)
        add(bid, "PBXBuildFile", [("fileRef", file_ref[path])])
        res_files.append(bid)
    resources_phase = oid("resources", name)
    add(resources_phase, "PBXResourcesBuildPhase", [("buildActionMask", "2147483647"), ("files", res_files), ("runOnlyForDeploymentPostprocessing", "0")])
    phases = [sources_phase, frameworks_phase, resources_phase]
    dependencies = []

    if name == "RocketProxy":
        embed_file = oid("build", name, "embed-tunnel")
        add(embed_file, "PBXBuildFile", [("fileRef", product_ref["RocketProxyTunnel"]), ("settings", "{ATTRIBUTES = (RemoveHeadersOnCopy, ); }")])
        embed_phase = oid("embed", name)
        add(embed_phase, "PBXCopyFilesBuildPhase", [
            ("buildActionMask", "2147483647"), ("dstPath", ""), ("dstSubfolderSpec", "13"),
            ("files", [embed_file]), ("name", "Embed Foundation Extensions"), ("runOnlyForDeploymentPostprocessing", "0"),
        ])
        phases.append(embed_phase)
        proxy = oid("proxy", name, "RocketProxyTunnel")
        add(proxy, "PBXContainerItemProxy", [
            ("containerPortal", oid("project")), ("proxyType", "1"),
            ("remoteGlobalIDString", target_ids["RocketProxyTunnel"]), ("remoteInfo", "RocketProxyTunnel"),
        ])
        dep = oid("dependency", name, "RocketProxyTunnel")
        add(dep, "PBXTargetDependency", [("target", target_ids["RocketProxyTunnel"]), ("targetProxy", proxy)])
        dependencies.append(dep)

    configs = []
    for cfg in ("Debug", "Release"):
        cid = oid("config", name, cfg)
        add(cid, "XCBuildConfiguration", [("buildSettings", TARGET_SETTINGS[name]), ("name", cfg)])
        configs.append(cid)
    clist = oid("configlist", name)
    add(clist, "XCConfigurationList", [("buildConfigurations", configs), ("defaultConfigurationIsVisible", "0"), ("defaultConfigurationName", "Release")])

    add(target_ids[name], "PBXNativeTarget", [
        ("buildConfigurationList", clist), ("buildPhases", phases), ("buildRules", []),
        ("dependencies", dependencies), ("name", name), ("productName", name),
        ("productReference", product_ref[name]), ("productType", t["type"]),
    ])

project_configs = []
for cfg, settings in PROJECT_CONFIG.items():
    cid = oid("config", "<project>", cfg)
    add(cid, "XCBuildConfiguration", [
        ("baseConfigurationReference", file_ref["Config/Signing.xcconfig"]),
        ("buildSettings", settings), ("name", cfg),
    ])
    project_configs.append(cid)
project_clist = oid("configlist", "<project>")
add(project_clist, "XCConfigurationList", [("buildConfigurations", project_configs), ("defaultConfigurationIsVisible", "0"), ("defaultConfigurationName", "Release")])

target_attrs = "{" + " ".join(f"{target_ids[n]} = {{CreatedOnToolsVersion = 15.0; }};" for n in TARGETS) + "}"
add(oid("project"), "PBXProject", [
    ("attributes", "{BuildIndependentTargetsInParallel = 1; LastSwiftUpdateCheck = 1500; LastUpgradeCheck = 1500; TargetAttributes = " + target_attrs + "; }"),
    ("buildConfigurationList", project_clist),
    ("compatibilityVersion", "Xcode 14.0"),
    ("developmentRegion", "en"),
    ("hasScannedForEncodings", "0"),
    ("knownRegions", ["en", "Base"]),
    ("mainGroup", main_group),
    ("productRefGroup", products_group),
    ("projectDirPath", ""),
    ("projectRoot", ""),
    ("targets", [target_ids[n] for n in TARGETS]),
])


def render_value(value, indent):
    pad = "\t" * indent
    if isinstance(value, list):
        if not value:
            return "(\n" + pad + ")"
        inner = "".join(f"{pad}\t{q(v)},\n" for v in value)
        return "(\n" + inner + pad + ")"
    if isinstance(value, dict):
        inner = "".join(f"{pad}\t{q(k)} = {q(v)};\n" for k, v in sorted(value.items()))
        return "{\n" + inner + pad + "}"
    if isinstance(value, str) and value.startswith("{") and value.endswith("}"):
        return value  # pre-rendered dictionary
    return q(value)


lines = ["// !$*UTF8*$!", "{", "\tarchiveVersion = 1;", "\tclasses = {", "\t};", "\tobjectVersion = 56;", "\tobjects = {"]
by_isa = {}
for object_id, (isa, fields) in objects.items():
    by_isa.setdefault(isa, []).append((object_id, fields))
for isa in sorted(by_isa):
    lines.append("")
    lines.append(f"/* Begin {isa} section */")
    for object_id, fields in sorted(by_isa[isa]):
        lines.append(f"\t\t{object_id} = {{")
        lines.append(f"\t\t\tisa = {isa};")
        for key, value in fields:
            lines.append(f"\t\t\t{key} = {render_value(value, 3)};")
        lines.append("\t\t};")
    lines.append(f"/* End {isa} section */")
lines += ["\t};", f"\trootObject = {oid('project')};", "}", ""]

os.makedirs(os.path.join(ROOT, PROJECT), exist_ok=True)
with open(os.path.join(ROOT, PROJECT, "project.pbxproj"), "w") as f:
    f.write("\n".join(lines))

workspace_dir = os.path.join(ROOT, PROJECT, "project.xcworkspace")
os.makedirs(workspace_dir, exist_ok=True)
with open(os.path.join(workspace_dir, "contents.xcworkspacedata"), "w") as f:
    f.write('<?xml version="1.0" encoding="UTF-8"?>\n<Workspace\n   version = "1.0">\n   <FileRef\n      location = "self:">\n   </FileRef>\n</Workspace>\n')

scheme_dir = os.path.join(ROOT, PROJECT, "xcshareddata", "xcschemes")
os.makedirs(scheme_dir, exist_ok=True)


def buildable(name):
    return (f'<BuildableReference BuildableIdentifier = "primary" BlueprintIdentifier = "{target_ids[name]}" '
            f'BuildableName = "{TARGETS[name]["product"]}" BlueprintName = "{name}" ReferencedContainer = "container:{PROJECT}"></BuildableReference>')


for scheme in ("RocketProxy", "RocketProxyLite"):
    xml = f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion = "1500" version = "1.7">
   <BuildAction parallelizeBuildables = "YES" buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry buildForTesting = "YES" buildForRunning = "YES" buildForProfiling = "YES" buildForArchiving = "YES" buildForAnalyzing = "YES">
            {buildable(scheme)}
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction buildConfiguration = "Debug" selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv = "YES">
   </TestAction>
   <LaunchAction buildConfiguration = "Debug" selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle = "0" useCustomWorkingDirectory = "NO" ignoresPersistentStateOnLaunch = "NO" debugDocumentVersioning = "YES" debugServiceExtension = "internal" allowLocationSimulation = "YES">
      <BuildableProductRunnable runnableDebuggingMode = "0">
         {buildable(scheme)}
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction buildConfiguration = "Release" shouldUseLaunchSchemeArgsEnv = "YES" savedToolIdentifier = "" useCustomWorkingDirectory = "NO" debugDocumentVersioning = "YES">
      <BuildableProductRunnable runnableDebuggingMode = "0">
         {buildable(scheme)}
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction buildConfiguration = "Release" revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
'''
    with open(os.path.join(scheme_dir, f"{scheme}.xcscheme"), "w") as f:
        f.write(xml)

print(f"Generated {PROJECT}: {len(objects)} objects, "
      f"{len(app_sources)} app / {len(tunnel_sources)} tunnel / {len(shared_sources)} shared sources")
