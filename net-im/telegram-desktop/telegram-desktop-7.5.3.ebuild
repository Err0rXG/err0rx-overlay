# Copyright 2020-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES=""

PYTHON_COMPAT=( python3_{12..15} )
RUST_MIN_VER="1.96.1"

inherit xdg cargo cmake python-any-r1 optfeature flag-o-matic

DESCRIPTION="Official desktop client for Telegram"
HOMEPAGE="https://desktop.telegram.org https://github.com/telegramdesktop/tdesktop"

MY_P="tdesktop-${PV}"
# Upstream has published no full tarball for this release
GIT_SOURCES=(
	# Submodules of the tag, without those replaced by system libraries
	"${MY_P}/cmake=desktop-app/cmake_helpers/6fec0adc6d362cc536d296443e74fabcf745951d"
	"${MY_P}/Telegram/codegen=desktop-app/codegen/0696d380eceb19c64faeb3948f958c6bad655d04"
	"${MY_P}/Telegram/lib_base=desktop-app/lib_base/dad404d9ddc6e43f8977a19bc7ca0fa79d238118"
	"${MY_P}/Telegram/lib_crl=desktop-app/lib_crl/de724667d7bdfbf906f78fc405af1ee9f7723d49"
	"${MY_P}/Telegram/lib_lottie=desktop-app/lib_lottie/4b1e7c89e79aaae3ffd010acbf93d40cb38b067f"
	"${MY_P}/Telegram/lib_qr=desktop-app/lib_qr/6fdf60461444ba150e13ac36009c0ffce72c4c83"
	"${MY_P}/Telegram/lib_rpl=desktop-app/lib_rpl/11b92f816e99bbe085641a61a6db917e49bdd22c"
	"${MY_P}/Telegram/lib_spellcheck=desktop-app/lib_spellcheck/05f135f23546fc0ffa9453e39782463a3607c2b2"
	"${MY_P}/Telegram/lib_storage=desktop-app/lib_storage/159bddb3ccea6a9008b3fc837df7a4ddbe12cc71"
	"${MY_P}/Telegram/lib_tl=desktop-app/lib_tl/29746d31247c915a9ec870241399a9d103c39f87"
	"${MY_P}/Telegram/lib_translate=desktop-app/lib_translate/b23983df9dd87b6993afdcefb48daf890beb545e"
	"${MY_P}/Telegram/lib_ui=desktop-app/lib_ui/947266b0ffbc8624c20eac787cf7095fe4927530"
	"${MY_P}/Telegram/lib_webrtc=desktop-app/lib_webrtc/02b424229c2a77e77a6dfe8a6ae9d21c8c57cbe2"
	"${MY_P}/Telegram/lib_webview=desktop-app/lib_webview/e56d69e09908b4e41ebca99a6aeddb70bb10600e"
	"${MY_P}/Telegram/ThirdParty/libprisma=desktop-app/libprisma/94640c63c20eacdf70e37e23198d9ab53c802ebd"
	"${MY_P}/Telegram/ThirdParty/nova-safe=TelegramMessenger/nova-safe/a0d05eaabffd719627c9e7304604d60af04acb32"
	"${MY_P}/Telegram/ThirdParty/patches=desktop-app/patches/76c76d462a1942d6fc82d7c41ead032b2719890e"
	"${MY_P}/Telegram/ThirdParty/tgcalls=TelegramMessenger/tgcalls/dfd598e4397bd152e6a7910b535607a62de3abf6"
	"${MY_P}/Telegram/ThirdParty/twidget=TelegramMessenger/twidget/7716f61d092ffeeae66565481c45456bd4688825"
	"${MY_P}/Telegram/ThirdParty/widget-sandbox=TelegramMessenger/widget-sandbox/622dab155695d26588189033b751e893fe0b8318"
	"${MY_P}/Telegram/ThirdParty/xdg-desktop-portal=flatpak/xdg-desktop-portal/23a76c392170dbbd26230f85ef56c3a57e52b857"
	"${MY_P}/Telegram/ThirdParty/zxcvbn=tsyrogit/zxcvbn-c/4011582de2ee7885c8f29560f86716829cfdfd44"

	# Pinned by Telegram/build/prepare/prepare.py
	# tg_owt is built here and linked statically: a newer media-libs/tg_owt
	# would break the other packages bound to it with :=
	"tg_owt=desktop-app/tg_owt/b0f60203a4348eb4062346a18276170a499f9234"
	"tinylid=dkaraush/tinylid/dc720ee2289ff0cbf5959a888294be1b928ac072"
	"tlottie=dkaraush/tlottie/92df98dc209bc39b1e567ec74a8c86a0af5239de"
	"tmarkdown=desktop-app/tmarkdown/dd7cf4866be733acc1e22becc257143f4720c198"
	"tmath=desktop-app/tmath/07d318749f99f6fb876d94191fb816595eb32eb3"
	"wallet-engine=i582/wallet-engine/e59e0d89d7ee90c388bf36e3334c5b276f396697"

	# Submodules of tg_owt, apart from abseil-cpp
	"tg_owt/src/third_party/libsrtp=cisco/libsrtp/64e5ecf17f546428a3ecd23851489a959a8ba0dd"
	"tg_owt/src/third_party/sframe/src=cisco/sframe/6a37f061f4eda0c6594c91ecf99b5ff498c8c124"
)
# Submodule of tg_owt
LIBYUV_COMMIT="1e2e3a35993609da1d89ac170b907719d555f4b3"
# Pinned by prepare.py, the whole archive is 286 MiB of speech models
TINYASR_COMMIT="e034289132667fa8e87dd8d474a4dc59d447b2dc"
TINYASR_FILES=(
	Cargo.toml
	include/tinyasr.h
	src/{compat,fbank,ffi,file,kernels,lib,model,no_std_runtime,onnx,par,pool,session,text,vad}.rs
)
SRC_URI="
	https://github.com/telegramdesktop/tdesktop/archive/refs/tags/v${PV}.tar.gz
		-> ${MY_P}.tar.gz
	https://gitlab.com/chromiumsrc/libyuv/-/archive/${LIBYUV_COMMIT}/libyuv-${LIBYUV_COMMIT}.tar.bz2
	${CARGO_CRATE_URIS}

	https://github.com/Err0rXG/err0rx-overlay-distfiles/releases/download/${P}/${P}-crates.tar.xz
"
for x in "${GIT_SOURCES[@]}"; do
	x="${x#*=}" # owner/repository/commit
	MY_REPO="${x%/*}"
	SRC_URI+="
		https://github.com/${MY_REPO}/archive/${x##*/}.tar.gz
			-> ${MY_REPO#*/}-${x:(-40):10}.tar.gz
	"
done
for x in "${TINYASR_FILES[@]}"; do
	SRC_URI+="
		https://raw.githubusercontent.com/dkaraush/tinyasr/${TINYASR_COMMIT}/${x}
			-> tinyasr-${TINYASR_COMMIT:0:10}-${x//\//-}
	"
done
unset x MY_REPO
S="${WORKDIR}/${MY_P}"

LICENSE="Apache-2.0 BSD BSD-2 GPL-3 GPL-3+ GPL-3-with-openssl-exception ISC"
LICENSE+=" LGPL-2+ LGPL-3 MIT MPL-2.0 Unicode-3.0 fonts? ( OFL-1.1 )"
SLOT="0"
KEYWORDS="~amd64 ~arm64"
IUSE="dbus enchant +fonts screencast wayland webkit +X"

CDEPEND="
	!net-im/telegram-desktop-bin
	app-arch/lz4:=
	>=dev-cpp/abseil-cpp-20260107:=
	dev-cpp/cld3:=
	dev-cpp/toomanycooks
	dev-libs/glib:2
	dev-libs/libfido2:=
	dev-libs/openssl:=
	dev-libs/qr-code-generator:=
	dev-libs/xxhash
	>=dev-qt/qtbase-6.11:6=[dbus?,gui,network,opengl,ssl,wayland?,widgets]
	>=dev-qt/qtimageformats-6.11:6
	>=dev-qt/qtsvg-6.11:6
	kde-frameworks/kcoreaddons:6
	media-libs/dav1d:=
	media-libs/fontconfig:1.0
	media-libs/libjpeg-turbo:=
	>=media-libs/libvpx-1.10.0:=
	media-libs/openal
	media-libs/openh264:=
	>=media-libs/opus-1.5
	media-libs/rnnoise:=
	>=media-video/ffmpeg-6:=[opus,vpx,x264]
	net-libs/tdlib:=[tde2e]
	sys-apps/hwloc:=
	virtual/minizip:=
	x11-libs/cairo
	x11-libs/pango
	>=app-text/hunspell-1.7:=
	screencast? ( >=media-video/pipewire-1.0.7:= )
	webkit? ( wayland? (
		dev-libs/wayland
		>=dev-qt/qtdeclarative-6.11:6
		>=dev-qt/qtwayland-6.11:6[compositor(+),qml]
	) )
	X? (
		x11-libs/libX11
		x11-libs/libXcomposite
		x11-libs/libXdamage
		x11-libs/libXext
		x11-libs/libXfixes
		x11-libs/libXrandr
		x11-libs/libXrender
		x11-libs/libXtst
	)
"
RDEPEND="${CDEPEND}
	enchant? ( app-text/enchant:2 )
	webkit? ( || ( net-libs/webkit-gtk:4.1 net-libs/webkit-gtk:6 ) )
"
DEPEND="${CDEPEND}
	>=dev-cpp/cppgir-2.0_p20240315
	dev-cpp/expected
	dev-cpp/expected-lite
	>=dev-cpp/ms-gsl-4.1.0
	dev-cpp/range-v3
	>=dev-libs/protobuf-21.12
	screencast? (
		media-libs/libglvnd[X]
		media-libs/mesa
		x11-libs/libdrm
	)
	X? ( x11-base/xorg-proto )
"
BDEPEND="
	${PYTHON_DEPS}
	>=dev-build/cmake-3.16
	>=dev-cpp/cppgir-2.0_p20260226
	dev-qt/qtshadertools
	>=dev-util/gdbus-codegen-2.80.5-r1
	virtual/pkgconfig
	webkit? ( wayland? ( dev-util/wayland-scanner ) )
"
# NOTE: dev-cpp/expected-lite used indirectly by a dev-cpp/cppgir header file
# NOTE: sys-apps/hwloc is depended upon by dev-cpp/toomanycooks, but needs to
#       cause SLOT rebuilds here, as dev-cpp/toomanycooks is header-only

PATCHES=(
	"${FILESDIR}"/tdesktop-5.7.2-cstring.patch
	"${FILESDIR}"/tdesktop-5.8.3-cstdint.patch
	"${FILESDIR}"/tdesktop-5.14.3-system-cppgir.patch
)

pkg_pretend() {
	if [[ ${MERGE_TYPE} != binary ]]; then
		if has ccache ${FEATURES}; then
			ewarn "ccache does not work with ${PN} out of the box"
			ewarn "due to usage of precompiled headers"
			ewarn "check bug https://bugs.gentoo.org/715114 for more info"
			ewarn
		fi
	fi
}

pkg_setup() {
	rust_pkg_setup
	python-any-r1_pkg_setup
}

src_unpack() {
	cargo_src_unpack

	local x repo
	for x in "${GIT_SOURCES[@]}"; do
		repo="${x#*=}"
		repo="${repo#*/}"
		mv -T "${repo/\//-}" "${x%%=*}" || die
	done
	mv -T "libyuv-${LIBYUV_COMMIT}" tg_owt/src/third_party/libyuv || die

	mkdir -p tinyasr/{include,src} || die
	for x in "${TINYASR_FILES[@]}"; do
		cp "${DISTDIR}/tinyasr-${TINYASR_COMMIT:0:10}-${x//\//-}" "tinyasr/${x}" || die
	done
}

src_prepare() {
	local patches="${S}/Telegram/ThirdParty/patches"

	pushd "${WORKDIR}/wallet-engine" >/dev/null || die
	eapply "${patches}/wallet-engine.patch"
	popd >/dev/null || die

	# One staticlib for all the Rust libraries, as upstream does, because
	# two Rust staticlibs would each carry std and clash at link time.
	local umbrella="${WORKDIR}/tdesktop_rust"
	mkdir -p "${umbrella}/src" || die
	cp "${patches}"/tdesktop_rust/Cargo.{toml,lock} "${umbrella}/" || die
	printf 'pub use ::%s;\n' tinyasr tinylid tlottie tmarkdown_c tmath_c wallet_engine \
		> "${umbrella}/src/lib.rs" || die

	pushd "${WORKDIR}/tg_owt" >/dev/null || die
	eapply "${FILESDIR}"/tdesktop-7.5.3-tg_owt-abseil-20260107.patch
	popd >/dev/null || die

	# The system libsrtp is too old for tg_owt, and lacks security fixes that
	# the bundled copy has. Don't switch to a newer one automagically.
	sed -e '/pkg_check_modules(SRTP /d' \
		-i "${WORKDIR}/tg_owt/cmake/external.cmake" || die

	# Happily fail if libraries aren't found...
	find -type f \( -name 'CMakeLists.txt' -o -name '*.cmake' \) \
		\! -path './cmake/external/qt/package.cmake' \
		-print0 | xargs -0 sed -i \
		-e '/pkg_check_modules(/s/[^ ]*)/REQUIRED &/' \
		-e '/find_package(/s/)/ REQUIRED)/' \
		-e '/find_library(/s/)/ REQUIRED)/' \
		-e '/find_path(/s/)/ REQUIRED)/' || die
	# Make sure to check the excluded files for new
	# CMAKE_DISABLE_FIND_PACKAGE/CMAKE_REQUIRE_FIND_PACKAGE entries.

	# Some packages are found through pkg_check_modules, rather than find_package
	sed -e '/find_package(lz4 /d' -i cmake/external/lz4/CMakeLists.txt || die
	sed -e '/find_package(xxHash /d' -i cmake/external/xxhash/CMakeLists.txt || die
	sed -e '/find_package(minizip /d' -i cmake/external/minizip/CMakeLists.txt || die
	sed -e '/find_package(Opus /d' -i cmake/external/opus/CMakeLists.txt || die
	# KF6WindowSystem is only used with DESKTOP_APP_DISABLE_PRIVATE_QT_API
	sed -e '/find_package(KF${QT_VERSION_MAJOR}WindowSystem /d' \
		-i Telegram/lib_base/CMakeLists.txt || die

	# Greedily remove ThirdParty directories, keep only ones that interest us
	local keep=(
		libprisma  # Telegram-specific library, no stable releases
		tgcalls  # Telegram-specific library, no stable releases
		twidget  # Telegram-specific litehtml fork and renderer, no stable releases
		widget-sandbox  # Telegram-specific library with a QuickJS fork, no stable releases
		xdg-desktop-portal  # Only a few xml files are used with gdbus-codegen
		nova-safe  # Telegram-specific Nova JS engine fork, no stable releases
		zxcvbn  # Always bundled, see Telegram/cmake/lib_zxcvbn.cmake
	)
	for x in Telegram/ThirdParty/*; do
		has "${x##*/}" "${keep[@]}" || rm -r "${x}" || die
	done

	# These libraries are used only for bundled ffmpeg, and don't need to be
	# available during build.
	: > cmake/external/openh264/CMakeLists.txt || die
	: > cmake/external/vpx/CMakeLists.txt || die

	# The cppgir submodule is only needed for these data files
	sed -e "s|\${cppgir_loc}/data|${BROOT}/usr/share/cppgir|" \
		-i cmake/external/glib/generate_cppgir.cmake || die

	# Control libdispatch dependency from here, as there's no
	# CMAKE_DISABLE_FIND_PACKAGE for find_library
	: > cmake/external/dispatch/CMakeLists.txt || die

	# Control QtDBus dependency from here, to avoid messing with QtGui.
	# QtGui will use find_package to find QtDbus as well, which
	# conflicts with the -DCMAKE_DISABLE_FIND_PACKAGE method.
	if ! use dbus; then
		sed -e '/find_package(Qt[^ ]* OPTIONAL_COMPONENTS/s/DBus *//' \
			-i cmake/external/qt/package.cmake || die
	fi

	# Control automagic dep only needed when USE="webkit wayland"
	if ! use webkit || ! use wayland; then
		sed -e 's/QT_CONFIG(wayland_compositor_quick)/0/' \
			-i Telegram/lib_webview/webview/platform/linux/webview_linux_compositor.h || die
	fi

	cmake_src_prepare
	CMAKE_USE_DIR="${WORKDIR}/tg_owt" BUILD_DIR="${WORKDIR}/tg_owt-build" \
		cmake_prepare
}

src_configure() {
	# CMake reads the generated wallet_engine.cpp at configure time, so the
	# Rust part is built here.
	local rust_out="${WORKDIR}/tdesktop_rust-out"
	local rust_target="${WORKDIR}/tdesktop_rust/$(cargo_target_dir)"
	mkdir -p "${rust_out}"/{lib,include/wallet_engine} || die
	pushd "${WORKDIR}/tdesktop_rust" >/dev/null || die
	# The cdylib is for the bindgen.
	cargo_env "${CARGO}" rustc --lib $(usex debug "" --release) --offline --locked \
		--crate-type staticlib --crate-type cdylib \
		|| die "cargo rustc tdesktop_rust failed"
	cp "${rust_target}/libtdesktop_rust.a" "${rust_out}/lib/" || die
	local x
	for x in tinyasr tinylid tlottie tmarkdown tmath; do
		mkdir "${rust_out}/include/${x}" || die
		cp "${WORKDIR}/${x}/include/${x}.h" "${rust_out}/include/${x}/" || die
	done
	cp -r "${WORKDIR}"/tmath/replay/. "${rust_out}/include/tmath/" || die
	# The bindgen runs `cargo metadata` in the current directory.
	CARGO_TARGET_DIR="${WORKDIR}/bindgen-target" cargo_env "${CARGO}" run \
		$(usex debug "" --release) --offline --locked \
		--manifest-path "${WORKDIR}/wallet-engine/bindgen/cpp/bindgen/Cargo.toml" -- \
		--library --out-dir "${rust_out}/include/wallet_engine" \
		"${rust_target}/libtdesktop_rust.so" || die "wallet-engine bindgen failed"
	popd >/dev/null || die

	# Having user paths sneak into the build environment through the
	# XDG_DATA_DIRS variable causes all sorts of weirdness with cppgir:
	# - bug 909038: can't read from flatpak directories (fixed upstream)
	# - bug 920819: system-wide directories ignored when variable is set
	export XDG_DATA_DIRS="${ESYSROOT}/usr/share"

	# Evil flag (See https://bugs.gentoo.org/919201)
	filter-flags -fno-delete-null-pointer-checks

	# The ABI of tg_owt breaks if the -DNDEBUG flag doesn't keep the same
	# state across both projects.
	# See https://bugs.gentoo.org/866055
	append-cppflags -DNDEBUG

	# tdesktop uses tg_owt from its build directory.
	local tg_owt_build="${WORKDIR}/tg_owt-build"
	local mycmakeargs=(
		-DBUILD_SHARED_LIBS=OFF
		-DTG_OWT_USE_X11=$(usex X)
		-DTG_OWT_USE_PIPEWIRE=$(usex screencast)
	)
	CMAKE_USE_DIR="${WORKDIR}/tg_owt" BUILD_DIR="${tg_owt_build}" \
		cmake_src_configure

	local no_webkit_wayland=$(use webkit && use wayland && echo no || echo yes)
	local use_webkit_wayland=$(use webkit && use wayland && echo yes || echo no)
	mycmakeargs=(
		-DQT_VERSION_MAJOR=6

		# Override new cmake.eclass defaults (https://bugs.gentoo.org/921939)
		# Upstream never tests this any other way
		-DCMAKE_DISABLE_PRECOMPILE_HEADERS=OFF

		# Control automagic dependencies on certain packages
		## These libraries are only used in lib_webview, for wayland
		## See Telegram/lib_webview/webview/platform/linux/webview_linux_compositor.h
		-DCMAKE_DISABLE_FIND_PACKAGE_Qt6Quick=${no_webkit_wayland}
		-DCMAKE_DISABLE_FIND_PACKAGE_Qt6QuickWidgets=${no_webkit_wayland}
		-DCMAKE_DISABLE_FIND_PACKAGE_Qt6WaylandCompositor=${no_webkit_wayland}

		# Make sure dependencies that aren't patched to be REQUIRED in
		# src_prepare, are found.  This was suggested to me by the telegram
		# devs, in lieu of having explicit flags in the build system.
		-DCMAKE_REQUIRE_FIND_PACKAGE_Qt6DBus=$(usex dbus)
		-DCMAKE_REQUIRE_FIND_PACKAGE_Qt6Quick=${use_webkit_wayland}
		-DCMAKE_REQUIRE_FIND_PACKAGE_Qt6QuickWidgets=${use_webkit_wayland}
		-DCMAKE_REQUIRE_FIND_PACKAGE_Qt6WaylandCompositor=${use_webkit_wayland}

		-DDESKTOP_APP_DISABLE_QT_PLUGINS=ON
		## Hunspell is always built, enchant is loaded at runtime
		-DDESKTOP_APP_USE_HUNSPELL_ONLY=$(usex !enchant)
		## Use system fonts instead of bundled ones
		-DDESKTOP_APP_USE_PACKAGED_FONTS=$(usex !fonts)

		-Dtg_owt_DIR="${tg_owt_build}"
		-DCMAKE_PREFIX_PATH="${rust_out}"
		-DTDESKTOP_CARGO="${CARGO}"
	)

	if [[ -n ${MY_TDESKTOP_API_ID} && -n ${MY_TDESKTOP_API_HASH} ]]; then
		einfo "Found custom API credentials"
		mycmakeargs+=(
			-DTDESKTOP_API_ID="${MY_TDESKTOP_API_ID}"
			-DTDESKTOP_API_HASH="${MY_TDESKTOP_API_HASH}"
		)
	else
		# https://github.com/telegramdesktop/tdesktop/blob/dev/snap/snapcraft.yaml
		# Building with snapcraft API credentials by default
		# Custom API credentials can be obtained here:
		# https://github.com/telegramdesktop/tdesktop/blob/dev/docs/api_credentials.md
		# After getting credentials you can export variables:
		#  export MY_TDESKTOP_API_ID="17349""
		#  export MY_TDESKTOP_API_HASH="344583e45741c457fe1862106095a5eb"
		# and restart the build"
		# you can set above variables (without export) in /etc/portage/env/net-im/telegram-desktop
		# portage will use custom variable every build automatically
		mycmakeargs+=(
			-DTDESKTOP_API_ID="611335"
			-DTDESKTOP_API_HASH="d524b414d21f4d37f08684c1df41ac9c"
		)
	fi

	cmake_src_configure
}

src_compile() {
	BUILD_DIR="${WORKDIR}/tg_owt-build" cmake_build

	# The cppgir program causes the gen/gio/_types.hpp file to be updated.
	# Since this program can usually be invoked anywhere in the build process,
	# running it *after* some files depending on the header have been compiled
	# causes Telegram to be linked again during src_install().  This is a slow
	# process (especially with LTO), so we try to avoid it by running all
	# cppgir targets upfront.
	cmake_build $("${CMAKE_BINARY}" --build "${BUILD_DIR}" -t help | sed -n '/^[^/]*_cppgir:/s/:.*//p')
	cmake_build
	cmake_build  # Just in case, should say "no work to do"
}

pkg_postinst() {
	xdg_pkg_postinst
	if ! use X && ! use screencast; then
		ewarn "both the 'X' and 'screencast' USE flags are disabled, screen sharing won't work!"
		ewarn
	fi
	optfeature_header
	optfeature "AVIF, HEIF and JpegXL image support" kde-frameworks/kimageformats:6[avif,heif,jpegxl]
}
