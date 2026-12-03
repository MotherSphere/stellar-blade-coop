# Copyright (C) 2026 MotherSphere and the Stellar Blade Online contributors
# SPDX-License-Identifier: LicenseRef-SBO-1.0-or-later
# SBO License 1.0 or later, in LICENSE and at github.com/MotherSphere/stellar-blade-coop; NOTICE adds a permission.
cmake_minimum_required(VERSION 3.20)
project(stellar_coop LANGUAGES CXX RC)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded") # No runtime DLL to ship.
add_compile_options(/Brepro "/clang:-ffile-prefix-map=${CMAKE_SOURCE_DIR}=native") # Same bytes from any checkout.
add_link_options(/Brepro)
add_library(StellarCoop SHARED src/glue/steam.cpp src/glue/tick.cpp src/glue/version.rc)
target_include_directories(StellarCoop PRIVATE src) # Includes name their folder: "fight/enemies/engine.h".
set_target_properties(StellarCoop PROPERTIES PREFIX "")
set(STELLARCOOP_VERSION "dev" CACHE STRING "Version baked into the DLL (tools/install.py passes git describe)")
target_compile_definitions(StellarCoop PRIVATE STELLARCOOP_VERSION="${STELLARCOOP_VERSION}")
# The owner's test build only (tools/install.py --auth-local, which --zip refuses): the SBO sign-in goes to
# http://127.0.0.1:8787 (online/auth/login.h's kEndpoint). A release never sets it.
option(SBO_AUTH_LOCAL "Owner's test build: the SBO sign-in talks to sbo-api on 127.0.0.1:8787" OFF)
if(SBO_AUTH_LOCAL)
  target_compile_definitions(StellarCoop PRIVATE SBO_AUTH_LOCAL)
endif()
