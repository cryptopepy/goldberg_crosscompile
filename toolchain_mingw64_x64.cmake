# CMake toolchain file for cross compiling this project for windows x64 from linux.
# Requires the mingw-w64 gcc C/C++ cross compilers (debian/ubuntu: g++-mingw-w64-x86-64-posix).
#
# Usage:
#   cmake -DCMAKE_TOOLCHAIN_FILE=../toolchain_mingw64_x64.cmake \
#         -DCMAKE_PREFIX_PATH=/path/to/windows/x64/protobuf ...
set(CMAKE_SYSTEM_NAME Windows)
set(CMAKE_SYSTEM_PROCESSOR x86_64)

set(CMAKE_C_COMPILER   x86_64-w64-mingw32-gcc)
set(CMAKE_CXX_COMPILER x86_64-w64-mingw32-g++)
set(CMAKE_RC_COMPILER  x86_64-w64-mingw32-windres)
set(CMAKE_AR           x86_64-w64-mingw32-ar)
set(CMAKE_RANLIB       x86_64-w64-mingw32-ranlib)
set(CMAKE_STRIP        x86_64-w64-mingw32-strip)

# Look for headers and libraries in the target sysroot, never in the host's.
set(CMAKE_FIND_ROOT_PATH /usr/x86_64-w64-mingw32)
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)
