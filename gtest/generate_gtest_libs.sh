#!/usr/bin/env bash

# Run from an empty scratch directory with Git, CMake and a C++ compiler.
# Windows requires Git Bash and Visual Studio 2022 with the v142 x64 toolset.

set -euo pipefail

GOOGLETEST_REF="v1.18.0"

case "$OSTYPE" in
    linux*)
        platform=linux
        prefix=lib
        extension=a
        generator=(-G "Unix Makefiles")
        ;;
    msys*|cygwin*)
        platform=v10
        prefix=
        extension=lib
        generator=(-G "Visual Studio 17 2022" -A x64 -T v142)
        ;;
    *)
        echo "Unsupported platform: $OSTYPE (Windows and Linux only)." >&2
        exit 1
        ;;
esac

work_dir=$(pwd -P)
source_dir="$work_dir/googletest"
package_dir="$work_dir/googletest_$platform/$platform"

if [[ -e "$work_dir/googletest_$platform" ]]; then
    echo "Package directory already exists: $work_dir/googletest_$platform" >&2
    exit 1
fi

cmake_path() {
    if [[ "$platform" == v10 ]]; then
        cygpath -am "$1"
    else
        printf '%s\n' "$1"
    fi
}

git clone https://github.com/google/googletest.git -b "$GOOGLETEST_REF" "$source_dir"

for configuration in Release Debug; do
    build_dir="$source_dir/build-$configuration"
    install_dir="$build_dir/install"
    cmake -S "$(cmake_path "$source_dir")" -B "$(cmake_path "$build_dir")" \
        "${generator[@]}" \
        -DCMAKE_BUILD_TYPE="$configuration" \
        -DCMAKE_INSTALL_PREFIX="$(cmake_path "$install_dir")" \
        -DCMAKE_INSTALL_LIBDIR=lib \
        -DCMAKE_CXX_STANDARD=17 \
        -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
        -DBUILD_SHARED_LIBS=OFF \
        -Dgtest_force_shared_crt=ON
    cmake --build "$(cmake_path "$build_dir")" --config "$configuration" --parallel
    cmake --install "$(cmake_path "$build_dir")" --config "$configuration"
done

mkdir -p "$package_dir/include" "$package_dir/lib"
cp -R "$source_dir/build-Release/install/include/." "$package_dir/include/"
for configuration in Release Debug; do
    suffix=
    [[ "$configuration" != Debug ]] || suffix=d
    for library in gtest gtest_main gmock gmock_main; do
        cp "$source_dir/build-$configuration/install/lib/${prefix}${library}.${extension}" \
            "$package_dir/lib/${prefix}${library}${suffix}.${extension}"
    done
done

echo "Created package: $package_dir"