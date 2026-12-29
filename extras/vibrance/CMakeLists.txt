cmake_minimum_required(VERSION 3.20)
project(vibrance)

set(QT_DEFAULT_MAJOR_VERSION 6)
set(CMAKE_CXX_STANDARD 20)

find_package(ECM REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})

include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)

find_package(Qt6 REQUIRED COMPONENTS Core Gui Widgets DBus)
find_package(KF6CoreAddons REQUIRED)
find_package(KF6Config REQUIRED)
find_package(KF6KCMUtils REQUIRED)
find_package(KWin REQUIRED)

kcoreaddons_add_plugin(vibrance
    SOURCES src/vibrance.cpp
    INSTALL_NAMESPACE "kwin/effects/plugins"
)

target_compile_options(vibrance PRIVATE -Wno-error)

target_link_libraries(vibrance PRIVATE
    KWin::kwin
    KF6::ConfigCore
)

kcoreaddons_add_plugin(vibrance_config
    SOURCES src/vibrance_config.cpp
    INSTALL_NAMESPACE "kwin/effects/configs"
)

target_link_libraries(vibrance_config PRIVATE
    KF6::KCMUtils
    KF6::ConfigCore
    Qt6::Widgets
    Qt6::DBus
)
