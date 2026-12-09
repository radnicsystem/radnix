FROM quay.io/fedora/fedora-coreos:stable

# Install GNOME Wayland desktop, audio, GPU drivers, firewalld, bubblewrap, and GTK4/Libadwaita
RUN dnf install -y \
    bubblewrap \
    firewalld \
    gdm \
    gnome-shell \
    gnome-session-wayland-session \
    gnome-control-center \
    nautilus \
    ptyxis \
    xdg-desktop-portal-gnome \
    pipewire \
    pipewire-pulseaudio \
    wireplumber \
    mesa-dri-drivers \
    mesa-vulkan-drivers \
    NetworkManager-wifi \
    inotify-tools \
    python3-gobject \
    gtk4 \
    libadwaita \
    && dnf clean all

# Copy Radnix shims, CLI, GUI, systemd user unit, and XDG environment config
COPY rootfs/ /

RUN chmod +x \
    /usr/bin/radnix \
    /usr/bin/radnix-gui \
    /usr/bin/radnix-run \
    /usr/libexec/radnix-app-index

# Switch FCOS default target to graphical.target and enable services
RUN systemctl set-default graphical.target && \
    ln -sf /usr/lib/systemd/system/graphical.target /etc/systemd/system/default.target && \
    ln -sf /usr/lib/systemd/system/graphical.target /usr/lib/systemd/system/default.target && \
    systemctl enable gdm.service && \
    systemctl enable firewalld.service && \
    systemctl --global enable radnix-app-index.service

# Brand the OS as Radnix
RUN sed -i 's/^NAME=.*/NAME="Radnix"/' /usr/lib/os-release && \
    sed -i 's/^PRETTY_NAME=.*/PRETTY_NAME="Radnix (Fedora CoreOS Atomic Desktop)"/' /usr/lib/os-release && \
    sed -i 's/^VARIANT=.*/VARIANT="Radnix"/' /usr/lib/os-release

# Validate filesystem and bootc/ostree layout
RUN bootc container lint
