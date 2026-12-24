# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CMAKE_MAKEFILE_GENERATOR="ninja"

inherit cmake xdg

DESCRIPTION="A lightweight Qt6/QML file manager for Hyprland"
HOMEPAGE="https://github.com/soyeb-jim285/hyprfm"

# quill-icons and quill are git submodules, which GitHub tag archives do not
# include, so each is fetched at the commit pinned by the v${PV} tag.
# On a version bump, get the new pins with:
#   git ls-tree -r v<version> | grep ^160000
QUILL_ICONS_COMMIT="69b653672ece8652cfef52c1c228abe9e2c4fce0"
QUILL_COMMIT="e1c72888099afd2a1e88efa02c17e8b281c0f402"

SRC_URI="
	https://github.com/soyeb-jim285/${PN}/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
	https://github.com/soyeb-jim285/quill-icons/archive/${QUILL_ICONS_COMMIT}.tar.gz -> ${PN}-quill-icons-${QUILL_ICONS_COMMIT}.tar.gz
	https://github.com/soyeb-jim285/quill/archive/${QUILL_COMMIT}.tar.gz -> ${PN}-quill-${QUILL_COMMIT}.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"

IUSE="+kwindowsystem +pdf +gvfs +fd bat clipboard exif ffmpeg gphoto2 markdown mtp rclone terminal test"
REQUIRED_USE="
    gphoto2? ( gvfs )
    mtp? ( gvfs )
"

RESTRICT="
	!test? ( test )
	terminal? ( network-sandbox )
"

# Qt Test is part of dev-qt/qtbase:6.
DEPEND="
	dev-libs/glib:2
	dev-qt/qtbase:6[concurrent,dbus,gui,network]
	dev-qt/qtdeclarative:6
	dev-qt/qtsvg:6
	kwindowsystem? ( kde-frameworks/kwindowsystem:6 )
"
RDEPEND="
	${DEPEND}
	dev-qt/qtwayland:6
	fd? ( sys-apps/fd )
	gvfs? ( gnome-base/gvfs )
	x11-misc/xdg-utils
	bat? ( sys-apps/bat )
	clipboard? ( gui-apps/wl-clipboard )
	exif? ( media-libs/exiftool )
	ffmpeg? ( media-video/ffmpeg )
	gphoto2? ( gnome-base/gvfs[gphoto2] )
	markdown? ( dev-libs/md4c[md2html] )
	mtp? ( gnome-base/gvfs[mtp] )
	pdf? ( app-text/poppler[utils] )
	rclone? (
		net-misc/rclone
		sys-fs/fuse:3
	)
"
BDEPEND="
	virtual/pkgconfig
	terminal? ( dev-lang/zig:0.17 )
"

src_unpack() {
	default

	rmdir "${S}/src/qml/icons" "${S}/src/qml/Quill" 2>/dev/null
	mv "${WORKDIR}/quill-icons-${QUILL_ICONS_COMMIT}" \
		"${S}/src/qml/icons" || die
	mv "${WORKDIR}/quill-${QUILL_COMMIT}" \
		"${S}/src/qml/Quill" || die
}

src_configure() {

	local mycmakeargs=(
		-DBUILD_TESTS=$(usex test)
		-DHYPRFM_DATA_DIR="${EPREFIX}/usr/share/hyprfm"
		-DHYPRFM_ENABLE_QML_CACHEGEN=ON
		-DHYPRFM_TERMINAL=$(usex terminal)
		#-DCMAKE_DISABLE_FIND_PACKAGE_KF6WindowSystem=$(usex !kwindowsystem)
		$(cmake_use_find_package kwindowsystem KF6WindowSystem)
	)

	if use terminal; then
		local zig=$(best_version -b dev-lang/zig:0.17)
		zig=${zig#dev-lang/zig-}
		export ZIG_GLOBAL_CACHE_DIR="${T}/zig-cache"

		mycmakeargs+=(
			-DHYPRFM_ZIG="${BROOT}/usr/bin/zig-${zig%-r*}"
			# cmake.eclass blocks FetchContent downloads by default
			-DFETCHCONTENT_FULLY_DISCONNECTED=OFF
		)
	fi

	cmake_src_configure
}

src_test() {
	local -x QT_QPA_PLATFORM=offscreen
	cmake_src_test
}

pkg_postinst() {
	xdg_pkg_postinst

	elog "To use HyprFM as the file chooser (needs sys-apps/xdg-desktop-portal),"
	elog "add this under [preferred] in your portals.conf:"
	elog "  org.freedesktop.impl.portal.FileChooser=hyprfm"
}
