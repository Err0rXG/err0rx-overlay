# Copyright 2020-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# Rust dependencies of Telegram's widget helper:
# Telegram/ThirdParty/twidget/rust/Cargo.lock
CRATES="
	autocfg@1.5.1
	num-integer@0.1.47
	phf@0.13.1
	phf_shared@0.13.1
	proc-macro2@1.0.107
	quote@1.0.47
	rustc-hash@2.1.3
	seq-macro@0.3.6
	serde@1.0.229
	serde_core@1.0.229
	serde_derive@1.0.229
	siphasher@1.0.4
	syn@2.0.119
	syn@3.0.10
	tinyvec@1.13.3
	unicode-ident@1.0.27
	xsum@0.1.6
"

PYTHON_COMPAT=( python3_{12..15} )

RUST_MIN_VER="1.96.0"

# cmake is inherited after cargo so its src_* phases take precedence.
inherit cargo xdg cmake python-any-r1 optfeature flag-o-matic

DESCRIPTION="Official desktop client for Telegram"
HOMEPAGE="
	https://desktop.telegram.org
	https://github.com/telegramdesktop/tdesktop
"

MY_P="tdesktop-${PV}-full"

SRC_URI="
	https://github.com/telegramdesktop/tdesktop/releases/download/v${PV}/${MY_P}.tar.gz
	${CARGO_CRATE_URIS}
"

S="${WORKDIR}/${MY_P}"

LICENSE="BSD GPL-3-with-openssl-exception LGPL-2+"
# Dependent widget-helper crate licenses
LICENSE+=" MIT Unicode-3.0"

SLOT="0"
KEYWORDS="~amd64"

IUSE="
	dbus
	enchant
	+fonts
	screencast
	wayland
	webkit
	+X
"

CDEPEND="
	!net-im/telegram-desktop-bin

	app-arch/lz4:=
	dev-cpp/abseil-cpp:=
	dev-cpp/ada:=
	dev-cpp/cld3:=
	dev-cpp/toomanycooks

	dev-libs/glib:2
	dev-libs/libfido2:=
	dev-libs/openssl:=
	dev-libs/qr-code-generator:=
	dev-libs/tmarkdown:=
	dev-libs/tmath:=
	dev-libs/xxhash

	>=dev-qt/qtbase-6.11:6=[dbus?,gui,network,opengl,ssl,wayland?,widgets]
	>=dev-qt/qtimageformats-6.11:6
	>=dev-qt/qtsvg-6.11:6

	gui-libs/tlottie:=

	kde-frameworks/kcoreaddons:6

	media-libs/libjpeg-turbo:=
	media-libs/openal
	media-libs/opus
	media-libs/rnnoise:=
	media-libs/tinyasr:=
	media-libs/tinylid:=

	# Telegram 7.5.3 pins tg_owt to upstream commit
	# b0f60203a4348eb4062346a18276170a499f9234.
	>=media-libs/tg_owt-0_pre20261209:=[screencast=,X=]

	# Require FFmpeg 8.1.2 or newer.
	# Older versions are excluded due to the December 2026
	# FFmpeg security issue affecting voice-message processing.
	>=media-video/ffmpeg-8.1.2:=[opus,vpx,x264]

	net-libs/tdlib:=[tde2e]
	>=net-libs/wallet-engine-telegram-0.0.7_p20261122:=

	sys-apps/hwloc:=
	virtual/minizip:=

	# Spellchecking
	>=app-text/hunspell-1.7:=
	enchant? ( app-text/enchant:= )

	# WebKit-based webview
	webkit? (
		wayland? (
			>=dev-qt/qtdeclarative-6.11:6
			>=dev-qt/qtwayland-6.11:6[compositor(+),qml]
		)
	)

	x11-libs/pango
"

RDEPEND="
	${CDEPEND}

	webkit? (
		|| (
			net-libs/webkit-gtk:4.1
			net-libs/webkit-gtk:6
		)
	)
"

DEPEND="
	${CDEPEND}

	>=dev-cpp/cppgir-2.0_p20240315
	dev-cpp/expected
	dev-cpp/expected-lite
	>=dev-cpp/ms-gsl-4.1.0
	dev-cpp/range-v3
	>=dev-libs/protobuf-21.12
"

BDEPEND="
	${PYTHON_DEPS}

	>=dev-build/cmake-3.16
	>=dev-cpp/cppgir-2.0_p20260226

	dev-qt/qtshadertools
	>=dev-util/gdbus-codegen-2.80.5-r1

	virtual/pkgconfig

	webkit? (
		wayland? (
			dev-util/wayland-scanner
		)
	)
"

# NOTE: dev-cpp/expected-lite is used indirectly by a dev-cpp/cppgir header.
#
# NOTE: sys-apps/hwloc is depended upon by dev-cpp/toomanycooks, but needs to
#       cause SLOT rebuilds here, as dev-cpp/toomanycooks is header-only.
#
# NOTE: media-libs/opus is linked by Telegram's tgcalls/WebRTC integration.
#
# NOTE: tmarkdown, tmath, tinyasr and tinylid are built as separate system
#       libraries instead of being included in the tdesktop_rust umbrella.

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
	# Unpack the source archive and prepare the offline Cargo environment.
	cargo_src_unpack
}

src_prepare() {
	# ---------------------------------------------------------------
	# Require system libraries instead of silently falling back to
	# bundled libraries.
	# ---------------------------------------------------------------

	find -type f \( -name 'CMakeLists.txt' -o -name '*.cmake' \) \
		\! -path './cmake/external/qt/package.cmake' \
		-print0 | xargs -0 sed -i \
		-e '/pkg_check_modules(/s/[^ ]*)/REQUIRED &/' \
		-e '/find_package(/s/)/ REQUIRED)/' \
		-e '/find_library(/s/)/ REQUIRED)/' \
		-e '/find_path(/s/)/ REQUIRED)/' || die

	# Some system libraries are discovered through pkg_check_modules()
	# rather than find_package().

	sed -e '/find_package(lz4 /d' \
		-i cmake/external/lz4/CMakeLists.txt || die

	sed -e '/find_package(xxHash /d' \
		-i cmake/external/xxhash/CMakeLists.txt || die

	sed -e '/find_package(minizip /d' \
		-i cmake/external/minizip/CMakeLists.txt || die

	# System Opus provides opus.pc rather than a CMake package config.
	sed -e '/find_package(Opus /d' \
		-i cmake/external/opus/CMakeLists.txt || die

	# ---------------------------------------------------------------
	# Retain only the upstream ThirdParty components needed by
	# Telegram's Gentoo system-library build.
	# ---------------------------------------------------------------

	local keep=(
		libprisma
		tgcalls
		xdg-desktop-portal
		zxcvbn

		# Telegram widget renderer and sandbox.
		twidget
		widget-sandbox
		nova-safe
	)

	for x in Telegram/ThirdParty/*; do
		has "${x##*/}" "${keep[@]}" || rm -r "${x}" || die
	done

	# ---------------------------------------------------------------
	# Disable unused bundled dependencies.
	# ---------------------------------------------------------------

	# Only required when using bundled FFmpeg.
	: > cmake/external/openh264/CMakeLists.txt || die
	: > cmake/external/vpx/CMakeLists.txt || die

	# No packaged libdispatch dependency.
	: > cmake/external/dispatch/CMakeLists.txt || die

	# Rust libraries are provided by separate Gentoo packages.
	# tdesktop_rust is only used by upstream's development build.
	: > cmake/external/tdesktop_rust/CMakeLists.txt || die

	# ---------------------------------------------------------------
	# Control optional QtDBus dependency.
	# ---------------------------------------------------------------

	if ! use dbus; then
		sed -e '/find_package(Qt[^ ]* OPTIONAL_COMPONENTS/s/DBus *//' \
			-i cmake/external/qt/package.cmake || die
	fi

	# ---------------------------------------------------------------
	# Control optional Qt WebKit / Wayland compositor dependencies.
	# ---------------------------------------------------------------

	if ! use webkit || ! use wayland; then
		sed -e 's/QT_CONFIG(wayland_compositor_quick)/0/' \
			-i Telegram/lib_webview/webview/platform/linux/webview_linux_compositor.h || die
	fi

	# ---------------------------------------------------------------
	# Disable unnecessary KWindowSystem dependency.
	# ---------------------------------------------------------------

	# KWindowSystem is only used for its KWaylandExtras module.
	# Keep it disabled until DESKTOP_APP_DISABLE_PRIVATE_QT_API
	# can be used without breaking the build.

	sed -e '/find_package(KF${QT_VERSION_MAJOR}WindowSystem /d' \
		-i Telegram/lib_base/CMakeLists.txt || die

	# ---------------------------------------------------------------
	# Prevent CMake 4 QA issues from unused CMakeLists files.
	# ---------------------------------------------------------------

	rm cmake/external/glib/cppgir/expected-lite/example/CMakeLists.txt || die
	rm cmake/external/glib/cppgir/expected-lite/test/CMakeLists.txt || die
	rm cmake/external/glib/cppgir/expected-lite/CMakeLists.txt || die

	# ---------------------------------------------------------------
	# Use Gentoo's Cargo environment for the widget helper.
	# ---------------------------------------------------------------

	sed -e "\:-DHELPER_CARGO_HOME=:s:\$[^\)]*:'${CARGO_HOME}':" \
		-i Telegram/cmake/lib_widget_helper_rust.cmake || die

	cmake_src_prepare
}

src_configure() {
	# Avoid user paths leaking into cppgir's build environment.
	export XDG_DATA_DIRS="${ESYSROOT}/usr/share"

	# Required compiler flag adjustment.
	filter-flags -fno-delete-null-pointer-checks

	# tg_owt ABI requires consistent NDEBUG state across both projects.
	append-cppflags -DNDEBUG

	local no_webkit_wayland
	local use_webkit_wayland

	no_webkit_wayland=$(use webkit && use wayland && echo no || echo yes)
	use_webkit_wayland=$(use webkit && use wayland && echo yes || echo no)

	local mycmakeargs=(
		-DQT_VERSION_MAJOR=6

		-DDESKTOP_APP_DISABLE_QT_PLUGINS=ON

		# Use system fonts instead of bundled fonts.
		-DDESKTOP_APP_USE_PACKAGED_FONTS=$(usex !fonts)

		# Override cmake.eclass precompiled-header default.
		-DCMAKE_DISABLE_PRECOMPILE_HEADERS=OFF

		# -----------------------------------------------------------
		# Control optional Qt WebKit / Wayland dependencies.
		# -----------------------------------------------------------

		-DCMAKE_DISABLE_FIND_PACKAGE_Qt6Quick=${no_webkit_wayland}
		-DCMAKE_DISABLE_FIND_PACKAGE_Qt6QuickWidgets=${no_webkit_wayland}
		-DCMAKE_DISABLE_FIND_PACKAGE_Qt6WaylandCompositor=${no_webkit_wayland}

		-DCMAKE_REQUIRE_FIND_PACKAGE_Qt6DBus=$(usex dbus)
		-DCMAKE_REQUIRE_FIND_PACKAGE_Qt6Quick=${use_webkit_wayland}
		-DCMAKE_REQUIRE_FIND_PACKAGE_Qt6QuickWidgets=${use_webkit_wayland}
		-DCMAKE_REQUIRE_FIND_PACKAGE_Qt6WaylandCompositor=${use_webkit_wayland}

		# -----------------------------------------------------------
		# System wallet-engine-telegram integration.
		# -----------------------------------------------------------

		-DDESKTOP_APP_WALLET_ENGINE_LIBRARY="${ESYSROOT}/usr/$(get_libdir)/libwallet_engine-telegram.so"

		-DDESKTOP_APP_WALLET_ENGINE_INCLUDE_DIR="${ESYSROOT}/usr/include/wallet_engine-telegram"
	)

	# ---------------------------------------------------------------
	# Telegram API credentials.
	# ---------------------------------------------------------------

	if [[ -n ${MY_TDESKTOP_API_ID} && -n ${MY_TDESKTOP_API_HASH} ]]; then
		einfo "Found custom API credentials"

		mycmakeargs+=(
			-DTDESKTOP_API_ID="${MY_TDESKTOP_API_ID}"
			-DTDESKTOP_API_HASH="${MY_TDESKTOP_API_HASH}"
		)
	else
		# Default Telegram Desktop API credentials.
		#
		# Custom credentials:
		# https://github.com/telegramdesktop/tdesktop/blob/dev/docs/api_credentials.md
		#
		# Set these environment variables in:
		# /etc/portage/env/net-im/telegram-desktop

		mycmakeargs+=(
			-DTDESKTOP_API_ID="611335"
			-DTDESKTOP_API_HASH="d524b414d21f4d37f08684c1df41ac9c"
		)
	fi

	cmake_src_configure
}

src_compile() {
	# cppgir targets modify gen/gio/_types.hpp.
	# Build them before the main application to avoid unnecessary relinking.

	cmake_build $("${CMAKE_BINARY}" --build "${BUILD_DIR}" -t help |
		sed -n '/^[^/]*_cppgir:/s/:.*//p')

	# The widget helper invokes Cargo from inside CMake.
	# Use Gentoo's Cargo environment for its offline vendored dependencies.

	cargo_env cmake_build
	cargo_env cmake_build
}

pkg_postinst() {
	xdg_pkg_postinst

	if ! use X && ! use screencast; then
		ewarn "Both the 'X' and 'screencast' USE flags are disabled."
		ewarn "Screen sharing will not work."
		ewarn
	fi

	optfeature_header

	optfeature \
		"AVIF, HEIF and JPEG XL image support" \
		kde-frameworks/kimageformats:6[avif,heif,jpegxl]
}
