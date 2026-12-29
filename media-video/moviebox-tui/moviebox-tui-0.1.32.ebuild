# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES=""

RUST_MIN_VER="1.90.0"

inherit cargo

DESCRIPTION="Terminal interface to find, download, and stream movies, TV shows, and live TV using local media players."
HOMEPAGE="https://github.com/mesamirh/MovieBox-Tui"

SRC_URI="
	https://github.com/mesamirh/MovieBox-Tui/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
	https://github.com/Err0rXG/err0rx-overlay-distfiles/releases/download/${P}/${P}-crates.tar.xz -> ${P}-crates.tar.xz
"

S="${WORKDIR}/MovieBox-Tui-${PV}"

LICENSE="|| ( Apache-2.0 MIT )"
# Transitive dependency licenses.
# Audit against the v0.1.31 vendored crate metadata before submission.
LICENSE+="
	Apache-2.0
	BSD
	CDLA-Permissive-2.0
	ISC
	MIT
	MPL-2.0
	Unicode-3.0
	Unicode-DFS-2016
	WTFPL-2
	ZLIB
"

SLOT="0"
KEYWORDS="~amd64"

IUSE="docs +mpv vlc dash"

REQUIRED_USE="|| ( mpv vlc )"

RDEPEND="
	mpv? ( media-video/mpv )
	vlc? ( media-video/vlc )
	dash? (
		net-misc/yt-dlp
		media-video/ffmpeg
	)
"

DOCS=(
	README.md
	LICENSE
	LICENSE-MIT
	LICENSE-APACHE
	SECURITY.md
	docs/
)

src_prepare() {
	# Upstream enables release stripping.
	# Portage handles binary stripping instead.
	sed -i -r 's/^[[:space:]]*strip[[:space:]]*=[[:space:]]*true/strip = false/' \
		Cargo.toml || die

	eapply_user
}

src_install() {
	cargo_src_install

	if use docs; then
		einstalldocs
	fi
}
