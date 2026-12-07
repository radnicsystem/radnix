# Radnix

**Radnix** is an atomic, immutable desktop Linux distribution based on [Fedora CoreOS](https://fedoraproject.org/coreos/), built around **fully modular, user-based applications**.

Instead of installing software into `/usr` or sharing mutable libraries across apps, every application lives inside its own self-contained directory in `/var/home/<username>/apps/<app>/`—with its own binaries, shared libraries, icons, `.desktop` files, configs, and caches.

## Key Features

- **Immutable Atomic Base:** Layered on `quay.io/fedora/fedora-coreos:stable` with GNOME (Wayland), PipeWire, Mesa, `bubblewrap`, SELinux (enforcing), and `firewalld`.
- **Self-Contained App Bundles:** Every app resides completely inside `~/apps/<app>/`:
  ```text
  ~/apps/ffmpeg/
  ├── binary/    # App executables
  ├── library/   # App-specific .so dependencies
  ├── icons/     # App icons
  ├── desktop/   # Portable .desktop launchers
  ├── config/    # Isolated XDG_CONFIG_HOME / XDG_DATA_HOME
  ├── cache/     # Isolated XDG_CACHE_HOME
  └── home/      # Isolated $HOME sandbox
  ```
- **Zero-Trace Uninstall & Portability:** Removing an app deletes its folder completely. Moving an app to another user is as simple as copying its folder to their `~/apps/` directory.
- **Sandboxed Execution (`radnix-run`):** Launches apps inside `bubblewrap` with isolated `PATH`, `LD_LIBRARY_PATH`, and `XDG_*` paths so nothing leaks outside `~/apps/<app>/`.
- **Installer Dropbox (`~/binary-source/`):** Download `.rpm`, `.AppImage`, `.deb`, `.tar.xz`, `.tar.bz`/`.tar.bz2`, or `.tar.gz` packages from official vendor websites into `~/binary-source/` and install them via CLI or the GTK4 GUI. If a package doesn't include a `.desktop` or icon file, `radnix` prompts you to provide one and copies it into `desktop/` or `icons/`.

## Managing Apps

### CLI (`radnix app`)

```bash
# Install an app from ~/binary-source/ (omit file extension)
radnix app install ffmpeg

# Optional: pass missing .desktop or icon files non-interactively
radnix app install blender --desktop ~/Downloads/blender.desktop --icon ~/Downloads/blender.png

# Upgrade one app or all installed apps (preserves config/ and home/)
radnix app upgrade ffmpeg
radnix app upgrade

# List installed apps and disk usage
radnix app list

# Launch an app inside its sandbox
radnix app run ffmpeg -- -version

# Uninstall an app completely
radnix app remove ffmpeg
```

### Graphical Manager (`radnix-gui`)

Open **Radnix Apps** from the GNOME application menu (or run `radnix app gui`) to install packages from `~/binary-source/`, launch apps, upgrade them, or delete them with one click. If an installer lacks a `.desktop` or icon file, a file picker opens automatically.

## Building & Installing Radnix

### 1. Build the OS Container Image

GitHub Actions automatically builds and publishes `ghcr.io/radnicsystem/radnix:latest` on every push to `main`. To build locally with Podman:

```bash
podman build --file Containerfile --tag localhost/radnix:latest .
```

### 2. Create Your First-Boot Config

Edit `radnix.bu` with your password hash (`mkpasswd --method=yescrypt`) and SSH public key, then transpile it to Ignition:

```bash
butane --pretty --strict radnix.bu > radnix.ign
```

### 3. Generate a VM Image or Live ISO

Export the container image and convert it using [`coreos/custom-coreos-disk-images`](https://github.com/coreos/custom-coreos-disk-images):

```bash
podman save --format oci-archive -o radnix.ociarchive ghcr.io/radnicsystem/radnix:latest

# For a QEMU/KVM VM (.qcow2):
sudo ./custom-coreos-disk-images.sh \
  --ociarchive radnix.ociarchive \
  --platforms qemu \
  --osname fedora-coreos

# Or for a bare-metal Live ISO (.iso):
sudo ./custom-coreos-disk-images.sh \
  --ociarchive radnix.ociarchive \
  --platforms live \
  --osname fedora-coreos
```

### 4. Update an Existing Installation

Radnix nodes update atomically from the OCI registry:

```bash
sudo bootc upgrade
```

## Repository Layout

```text
radnix/
├── .github/workflows/build.yml                        # CI/CD image build & push to ghcr.io
├── .gitignore                                         # Ignores .ign, .ociarchive, .qcow2, .iso
├── Containerfile                                      # Radnix OS definition (FCOS + GNOME + tools)
├── radnix.bu                                          # First-boot Butane configuration
└── rootfs/
    ├── etc/environment.d/90-radnix.conf               # Adds runtime XDG index to XDG_DATA_DIRS
    └── usr/
        ├── bin/
        │   ├── radnix                                 # CLI app manager (install/upgrade/remove/list/run)
        │   ├── radnix-gui                             # GTK4 + Libadwaita graphical app manager
        │   └── radnix-run                             # Bubblewrap + XDG isolation launcher
        ├── lib/systemd/user/radnix-app-index.service  # User service for desktop/icon discovery
        ├── libexec/radnix-app-index                   # Indexes ~/apps/*/desktop into $XDG_RUNTIME_DIR
        └── share/applications/org.radnix.Apps.desktop # Desktop entry for Radnix Apps GUI
```
