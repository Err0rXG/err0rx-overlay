# Copyright 2026 Err0rXG
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop xdg-utils

DESCRIPTION="Zen Browser - A fast, privacy-focused Firefox fork"
HOMEPAGE="https://zen-browser.app/"

SRC_URI="
	amd64? (
		https://github.com/zen-browser/desktop/releases/download/${PV}/zen.linux-x86_64.tar.xz
			-> ${P}-amd64.tar.xz
	)
	arm64? (
		https://github.com/zen-browser/desktop/releases/download/${PV}/zen.linux-aarch64.tar.xz
			-> ${P}-arm64.tar.xz
	)
"

S="${WORKDIR}/zen"

LICENSE="MPL-2.0"
SLOT="0"
KEYWORDS="-* ~amd64 ~arm64"
IUSE="alsa pulseaudio"
REQUIRED_USE="^^ ( alsa pulseaudio )"
RESTRICT="mirror strip"

# Upstream prebuilt binary distribution.
QA_PREBUILT="*"

RDEPEND="
	app-accessibility/at-spi2-core:2
	dev-libs/expat
	dev-libs/glib:2
	dev-libs/nspr
	dev-libs/nss

	alsa? (
		media-libs/alsa-lib
	)

	pulseaudio? (
		media-libs/libpulse
	)

	media-libs/alsa-lib
	media-libs/fontconfig
	media-libs/freetype
	media-libs/mesa
	media-video/ffmpeg
	net-print/cups
	sys-apps/dbus
	sys-libs/glibc
	x11-libs/cairo
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3[X]
	x11-libs/libX11
	x11-libs/libxcb
	x11-libs/libXcomposite
	x11-libs/libXcursor
	x11-libs/libXdamage
	x11-libs/libXext
	x11-libs/libXfixes
	x11-libs/libXi
	x11-libs/libXrandr
	x11-libs/libXrender
	x11-libs/libXtst
	x11-libs/pango
"

src_install() {
	local destdir="/opt/zen"
	local size

	# Preserve upstream file modes and symlinks.
	dodir "${destdir}"
	cp -pPR "${S}/." "${ED}${destdir}/" || die "Failed to install Zen files"

	# Ensure the main executable remains executable.
	fperms 0755 "${destdir}/zen-bin"

	# Expose the browser on PATH.
	dosym -r "${destdir}/zen-bin" "/usr/bin/zen"

	# Install application icons.
	for size in 16 32 48 64 128; do
		newicon -s "${size}" \
			"browser/chrome/icons/default/default${size}.png" zen.png
	done

	# Register URL handling and the browser window class.
	make_desktop_entry \
		"/usr/bin/zen %u" \
		"Zen" \
		"zen" \
		"Network;WebBrowser" \
		"StartupWMClass=zen"

	# Disable automatic updates; use Portage to update Zen.
	cat > "${T}/policies.json" <<-EOF || die "Failed to create Zen policies"
	{
	  "policies": {
	    "DisableAppUpdate": true
	  }
	}
	EOF

	insinto "${destdir}/distribution"
	doins "${T}/policies.json"
}

pkg_postinst() {
	xdg_desktop_database_update
	xdg_icon_cache_update

	elog "Zen's bundled update mechanism is disabled; update it through Portage."
	elog "H.264/AAC decoding uses the system FFmpeg libraries when supported."
}

pkg_postrm() {
	xdg_desktop_database_update
	xdg_icon_cache_update
}
