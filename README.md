# plastimatch-installer

One-command installer for the portable [Plastimatch](http://plastimatch.org)
binary bundle on Linux x86_64.

Plastimatch has no official Linux binary and is not packaged for Fedora or
conda-forge, so this repo provides a self-contained release you can install
without root or a package manager.

## Quick install

```bash
curl -fsSL https://raw.githubusercontent.com/lippisch2/plastimatch-installer/main/install.sh | bash
```

Then:

```bash
export PATH="$HOME/.local/bin:$PATH"
plastimatch --version
plastimatch --help
```

## What gets installed

- `~/.local/opt/plastimatch/` — the full portable bundle
  (`bin/plastimatch` + all bundled shared libraries)
- `~/.local/bin/plastimatch` — symlink to the binary

## Requirements

- x86_64 Linux with **glibc >= 2.38** (Fedora 39+, Ubuntu 24.04+, Debian 13+)
- `curl` or `wget`, and `tar`

## Known issue

This is built from Plastimatch commit `69e57cfb` (a development snapshot).
The `register` command segfaults due to an upstream bug in that snapshot; it
is not caused by the installer or bundling. Use `convert`, `resample`,
`gamma`, `stats`, `header`, `synth`, `threshold`, `warp`, `xf-convert`, etc.
instead.

## License

Plastimatch itself is distributed under a BSD-style license and is **intended
for research use only — not FDA-approved or reviewed for clinical use**.
Third-party components (ITK, DCMTK, GDCM, HDF5, …) carry their own licenses;
see the `share/licenses/` folder inside the installed bundle.

## Releasing a new version

1. Build the bundle (see `packaging/build.sh` in the Plastimatch source repo)
   to produce `plastimatch-1.10.0-linux-x86_64.tar.gz`.
2. Create a GitHub release tagged `v<version>` (e.g. `v1.0.0`).
3. Upload `plastimatch-1.10.0-linux-x86_64.tar.gz` as a release asset.
4. Users can then install with `INSTALL_VERSION=<version> bash install.sh`.
