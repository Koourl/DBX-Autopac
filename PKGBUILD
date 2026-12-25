# Maintainer: Koourl <469661756@qq.com>

pkgname=dbx-autopac
pkgver=0.6.84
pkgrel=1
pkgdesc='Open-source, lightweight, cross-platform database client (prebuilt binary)'
arch=('x86_64')
url='https://github.com/t8y2/dbx'
license=('Apache-2.0')
provides=('dbx')
conflicts=('dbx' 'dbx-bin')
options=('!strip' '!debug')
depends=(
    'cairo'
    'dbus'
    'fontconfig'
    'gcc-libs'
    'gdk-pixbuf2'
    'glib2'
    'glibc'
    'gtk3'
    'hicolor-icon-theme'
    'libappindicator'
    'libsoup3'
    'wayland'
    'webkit2gtk-4.1'
)
source=('LICENSE' 'NOTICE')
source_x86_64=("DBX_${pkgver}_amd64.deb::https://github.com/t8y2/dbx/releases/download/v${pkgver}/DBX_${pkgver}_amd64.deb")
sha256sums=(
    'c71d239df91726fc519c6eb72d318ec65820627232b2f796219e87dcf35d0ab4'
    '1a882ffdfc04378d9e76b1d153aa093b5dc0be65055477f0ba10b7df52323fee'
)
sha256sums_x86_64=('cd56a6e3bce7034d3d2684e535c964ee5e3faad382026d129b1d8fde4e63a877')

package() {
    local _deb="${srcdir}/DBX_${pkgver}_amd64.deb"
    local _extract="${srcdir}/deb-extract"
    local _data

    rm -rf "$_extract"
    mkdir -p "$_extract"
    bsdtar -xf "$_deb" -C "$_extract"

    _data=$(find "$_extract" -maxdepth 1 -type f -name 'data.tar.*' -print -quit)
    if [[ -z "$_data" ]]; then
        echo "错误: .deb 中缺少 data.tar.*" >&2
        return 1
    fi

    bsdtar -xf "$_data" -C "${pkgdir}"
    if [[ ! -x "${pkgdir}/usr/bin/dbx" ]]; then
        echo "错误: .deb 中缺少可执行文件 /usr/bin/dbx" >&2
        return 1
    fi
    chmod -R u=rwX,go=rX "${pkgdir}"

    install -Dm644 "${srcdir}/LICENSE" "${pkgdir}/usr/share/licenses/${pkgname}/LICENSE"
    install -Dm644 "${srcdir}/NOTICE" "${pkgdir}/usr/share/licenses/${pkgname}/NOTICE"
}
