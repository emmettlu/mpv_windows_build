@echo off
setlocal
set "PATH=%GITHUB_WORKSPACE%\.venv\Scripts;%ProgramFiles%\LLVM\bin;%GITHUB_WORKSPACE%\nasm-3.01;%PATH%;%ProgramFiles%\Git\usr\bin"
set "CC=clang"
set "CXX=clang++"
set "CC_LD=lld-link"
set "CXX_LD=lld-link"
set "WINDRES=llvm-rc"
if not "%UCRTVersion%"=="10.0.19041.0" exit /b 1
clang --version || exit /b 1
where cl || exit /b 1
nasm -v || exit /b 1
cd source || exit /b 1
xcopy /e /i /y "..\subprojects" subprojects >nul || exit /b 1
git -C subprojects/shaderc_cmake apply "%GITHUB_WORKSPACE%/patches/shaderc-install.patch" || exit /b 1
meson wrap update-db || exit /b 1
for %%W in (expat harfbuzz libpng zlib) do meson wrap install %%W || exit /b 1
meson subprojects download luajit || exit /b 1
for /d %%D in (subprojects\LuaJIT-*) do git apply --ignore-space-change --directory=%%D "%GITHUB_WORKSPACE%/patches/luajit-host-isa.patch" || exit /b 1
meson setup build --buildtype=release --wrap-mode=forcefallback ^
  -Ddefault_library=static -Db_vscrt=mt -Doptimization=s -Ddebug=false ^
  -Db_lto=true -Db_lto_mode=thin ^
  -Dc_link_args=-Wl,/OPT:REF,/OPT:ICF -Dcpp_link_args=-Wl,/OPT:REF,/OPT:ICF ^
  -Dc_args=-march=%TARGET_CPU% -Dcpp_args=-march=%TARGET_CPU% ^
  -Dlibmpv=false -Dtests=false -Dgpl=true -Dwin32-smtc=disabled -Dwasapi=enabled -Dd3d11=enabled -Dgl=disabled ^
  -Dffmpeg:gpl=enabled -Dffmpeg:tests=disabled -Dffmpeg:programs=disabled ^
  -Dffmpeg:d3d12va=disabled -Dffmpeg:sdl2=disabled -Dffmpeg:vulkan=disabled ^
  -Dlibplacebo:demos=false -Dlibplacebo:tests=false -Dlibplacebo:d3d11=enabled ^
  -Dlibplacebo:opengl=disabled -Dlibplacebo:shaderc=enabled -Dlibplacebo:vulkan=disabled ^
  -Dlibass:fontconfig=disabled -Dlibass:directwrite=enabled -Dharfbuzz:freetype=enabled -Drubberband=disabled -Dsubrandr=disabled -Dvulkan=disabled ^
  -Dlua=luajit -Dluajit:amalgam=true -Dwayland=disabled -Dx11=disabled -Ddrm=disabled || exit /b 1
ninja -C build mpv.exe mpv.com
