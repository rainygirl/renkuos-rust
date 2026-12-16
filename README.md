# Rust for Haiku / RENKU

**English** | [한국어](README.ko.md)

Unofficial Rust packages for Haiku/RENKU, and the ARM64 port and build
scripts. The one package this project publishes itself is `rust_bin` 1.90.0-3
for ARM64, with `rustc`, Cargo, `rustdoc` and the standard library.

## Unofficial distribution

**This package is not an official Rust release.** It is not made, endorsed or
supported by the Rust Project or the Rust Foundation. Do not contact the Rust
Foundation about it.

## License

Rust itself is distributed under the terms of **MIT or Apache License 2.0**,
at your option. The Rust components in this package follow those licenses and
keep the original authors' rights and notices. The original license and
copyright texts are in [LICENSE-MIT](LICENSE-MIT),
[LICENSE-APACHE](LICENSE-APACHE) and [COPYRIGHT](COPYRIGHT).

The porting and packaging scripts written in this repository are also
`MIT OR Apache-2.0` unless marked otherwise. Copyright notices in original
files are kept as they are. Third-party components -- LLVM, Cargo's
dependencies, OpenSSL, zlib and others -- carry their own licenses and
notices; Rust's license does not replace those of its dependencies. For each
component see the
[Rust 1.90.0 copyright notice](https://github.com/rust-lang/rust/blob/1.90.0/COPYRIGHT)
and the
[license metadata](https://github.com/rust-lang/rust/blob/1.90.0/license-metadata.json).

## Installing, by architecture

As of 2026-10-07. Haiku's architecture names and Rust's target names differ;
do not mix them up. This does not mean this repository publishes a `rust_bin`
HPKG for the other architectures.

| Haiku architecture | Rust target | Package and source | Status |
| --- | --- | --- | --- |
| `arm64` | `aarch64-unknown-haiku` | this project's `rust_bin`, pkgman.rainygirl.com | installed, native builds and runs verified; experimental port |
| `x86_64` | `x86_64-unknown-haiku` | HaikuPorts' `rust_bin` | upstream recipe checked; not run by this project |
| `x86_gcc2` + secondary `x86` ABI | `i686-unknown-haiku` | HaikuPorts' `rust_bin_x86` | secondary-architecture recipe checked; not run by this project |
| pure `x86` | `i686-unknown-haiku` | `rust_bin`, if the HaikuPorts repository has it | `?x86` upstream; not verified that it installs |
| 32-bit ARM, RISC-V, PowerPC, ... | per target | no package from this project | not supported |

### First: the clock and CA certificates

Set the system date and time first. HTTPS verification needs the default CA
certificates. If HTTPS package downloads already work, install them with:

```sh
pkgman install ca_root_certificates
```

If a fresh ARM64 image has no CA certificates and that command fails too,
download this file on another computer you trust, **keeping HTTPS certificate
verification on**, and move it to Haiku by USB or an already verified SSH
connection:

```sh
curl -fLO https://pkgman.rainygirl.com/arm64-webpositive/packages/ca_root_certificates-2025_12_02-1-any.hpkg
```

With the file in `/boot/home`, on Haiku:

```sh
sha256sum /boot/home/ca_root_certificates-2025_12_02-1-any.hpkg
pkgman install /boot/home/ca_root_certificates-2025_12_02-1-any.hpkg
```

Expected SHA-256:

```text
af715a80786abc133d1313f94da4a1a1ffde7242a722c2c29f3eb22241a69efc
```

Do not install it if the checksum differs.

### ARM64 (`arm64`)

Run on Haiku ARM64/RENKU ARM64. Of the repositories below, `arm64-system`
provides the system and development tools, and `arm64-webpositive` the
dependencies such as OpenSSL and the CA certificates. Adding the system
repository makes RENKU's system packages candidates in later package
operations too, so check compatibility first on any other system image.
Verified on RENKU ARM64 `hrev60071+15` with GCC 13.3.0.

```sh
pkgman add-repo https://pkgman.rainygirl.com/arm64
pkgman add-repo https://pkgman.rainygirl.com/arm64-system
pkgman add-repo https://pkgman.rainygirl.com/arm64-webpositive
pkgman refresh
pkgman install rust_bin
```

If the same repository is already registered over HTTP, agree when asked to
overwrite it with the HTTPS address. Review the list of changes before going
ahead. GCC, binutils, the development headers, OpenSSL, the CA certificates
and the other packages it needs are declared as dependencies.

The package name is **`rust_bin`**. An earlier `rust-1.90.0-2` install is
replaced automatically; `rust` remains only as a compatibility name for
existing dependencies. An early `rust_bin-1.90.0-1` install is updated to the
new revision of the same name.

```sh
rustc -vV
cargo -V
rustdoc -V
```

Check that `host` in `rustc -vV` is `aarch64-unknown-haiku`. This ARM64
package does not include rustup, rustfmt, Clippy or the standard library of
any other target, and this port cannot be installed with `rustup target add`.

Current HPKG: [rust_bin-1.90.0-3-arm64.hpkg](https://pkgman.rainygirl.com/arm64/packages/rust_bin-1.90.0-3-arm64.hpkg)

```text
SHA-256: ae809424af17b6358a4fc230c8f8a1f4d288b6a82dd011031cc850f7a75c4fa3
```

### x86_64 (64-bit Intel/AMD)

This uses the default HaikuPorts repository. Do not add the ARM64 RENKU
system repository on x86_64.

```sh
pkgman refresh
pkgman install rust_bin
rustc -vV
cargo -V
```

The expected target is `x86_64-unknown-haiku`. The package name is the same
`rust_bin` as on ARM64, but the x86_64 package comes from HaikuPorts; its
version and availability depend on the HaikuPorts repository you use.

### x86_gcc2 / the secondary x86 ABI on 32-bit Haiku

There is no Rust for the GCC2 ABI. On a 32-bit hybrid system, install the
package for the secondary `x86` architecture, built with modern GCC:

```sh
pkgman refresh
pkgman install rust_bin_x86
setarch x86
rustc -vV
cargo -V
```

Use Rust from the secondary-architecture shell that `setarch x86` opens. The
expected target is `i686-unknown-haiku`; leave the shell with `exit` when
done. Builds that link also need GCC, binutils and the development headers
for that ABI.

### Pure x86 and other architectures

On a pure modern-GCC `x86` system, check first with `pkgman search rust`
whether the repository really has it. Use `pkgman install rust_bin` only if a
`rust_bin` for that architecture shows up. Do not follow the hybrid
instructions as they are, and do not install the ARM64 HPKG. This project has
not verified a pure x86 install.

This project publishes no package for 32-bit ARM, RISC-V, PowerPC and other
architectures.

Source for the x86 instructions:
[the HaikuPorts rust_bin recipe](https://github.com/haikuports/haikuports/blob/f2acc6a8e632856af2d6ba9e8bd41e5b8701e3d7/dev-lang/rust_bin/rust_bin-1.94.1.recipe).
A recipe marking an architecture as supported does not guarantee that every
Haiku release repository carries the binary.

## What was verified on ARM64

On an installed RENKU ARM64 guest in QEMU:

- `pkgman install rust_bin` from the HTTPS repository, replacing the old `rust`
  automatically
- native Rust compiling and running; threads, atomics, panic unwinding
- file I/O, TCP, spawning child processes
- compiling and dynamically loading procedural macros
- `cargo run`, unit tests, rustdoc doc tests
- searching and downloading from crates.io over HTTPS with the default CA
  certificates, and building the downloaded crates

To run this repository's tests, with the installed toolchain on PATH:

```sh
bash test-native.sh
```

## Build scripts

This repository holds the ARM64 target definition, build configuration,
package metadata and tests -- not the full Rust source or binaries. The build
scripts are for the build environment used for verification, not a finished
one-step installer. Prepare first a Linux ARM64 build host, Haiku's ARM64
cross GCC 13.3.0, a sysroot exported from a real guest, the original Rust
1.90.0 source and the OpenSSL source. Do not put Linux system headers into
the Haiku sysroot in their place.

The main fixed paths are `/work/rustc-1.90.0-src`, `/exchange/rust-port`
(this repository) and `/opt/haiku/cross-tools-arm64`; adjust the
configuration and the scripts together if needed. The Rust source is checked
against upstream's SHA-256 file before use. `build-openssl.sh` assumes
`/work/openssl-3.5.4` and its source archive and checksum are already in
place.

```sh
bash build-openssl.sh
bash build-zlib.sh
bash build.sh
```

`stage-package.py --help` lists the package assembly arguments. It picks the
Haiku executables and standard library, and checks that no Linux binary has
slipped in. The transfer tar uses `--hard-dereference` because of BFS's
hardlink limits, and the HPKG is made with Haiku's `package create`.

### haiku_devel

rustc links programs with `cc`, which needs Haiku's start-up objects
(`crti.o`, `start_dyn.o`, `init_term_dyn.o`) and link libraries from
`haiku_devel`; the RENKU ARM64 image ships no `haiku_devel`, so `rust_bin`
(and `gcc`) depend on the one in the same repository.
`package-haiku-devel.sh <haiku_devel hpkg>` repackages a `haiku_devel` from
the RENKU ARM64 system build: the build system pins it to exactly its own
`haiku` (`haiku == <version>`), which stops installing as soon as a new
image is out, so the repackaged one requires `haiku >= <version>`. The files
are unchanged; the shared libraries in `develop/lib` are symlinks to the
running system's own.
